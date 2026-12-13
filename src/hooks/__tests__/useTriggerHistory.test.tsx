import { act, renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useTriggerHistory, type TriggerUsageEntry } from '@/hooks/useTriggerHistory';

interface Resultado { data?: unknown; error?: unknown }

interface Construtor extends PromiseLike<Resultado> {
  select: () => Construtor;
  eq: () => Construtor;
  order: () => Construtor;
  limit: () => Construtor;
  insert: () => Construtor;
  update: () => Construtor;
  delete: () => Construtor;
  maybeSingle: () => Promise<Resultado>;
}

const state = vi.hoisted(() => ({
  user: { id: 'usuario-A' } as { id: string } | null,
  respostas: [] as Resultado[],
  chamadas: [] as string[],
  logError: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: state.user }) }));
vi.mock('@/lib/logger', () => ({ logger: { error: state.logError, warn: vi.fn() } }));

function proxima(): Resultado {
  return state.respostas.shift() ?? { data: [], error: null };
}

function construtor(): Construtor {
  const corrente: Construtor = {
    select: () => { state.chamadas.push('select'); return corrente; },
    eq: () => { state.chamadas.push('eq'); return corrente; },
    order: () => { state.chamadas.push('order'); return corrente; },
    limit: () => { state.chamadas.push('limit'); return corrente; },
    insert: () => { state.chamadas.push('insert'); return corrente; },
    update: () => { state.chamadas.push('update'); return corrente; },
    delete: () => { state.chamadas.push('delete'); return corrente; },
    maybeSingle: () => Promise.resolve(proxima()),
    then: (ok, erro) => Promise.resolve(proxima()).then(ok, erro),
  };
  return corrente;
}

vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: () => construtor() } }));

const entrada = (dados: Partial<TriggerUsageEntry>): TriggerUsageEntry => ({
  id: 'u1', user_id: 'usuario-A', contact_id: 'c1', trigger_type: 'concession',
  template_id: null, template_title: null, scenario: null, channel: null, context: null,
  result: 'success', notes: null, effectiveness_rating: null,
  used_at: '2026-12-01T10:00:00.000Z', created_at: '2026-12-01T10:00:00.000Z', ...dados,
});

beforeEach(() => {
  vi.clearAllMocks();
  state.user = { id: 'usuario-A' };
  state.respostas = [];
  state.chamadas = [];
});

describe('useTriggerHistory', () => {
  it('carrega o historico do usuario e resume as estatisticas', async () => {
    state.respostas.push({ data: [
      entrada({ id: 'u1', result: 'success', effectiveness_rating: 9 }),
      entrada({ id: 'u2', result: 'failure', effectiveness_rating: 3 }),
      entrada({ id: 'u3', result: 'pending', trigger_type: 'scarcity' }),
    ], error: null });
    const { result } = renderHook(() => useTriggerHistory('c1'), { wrapper: undefined });
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(result.current.history).toHaveLength(3);
    expect(result.current.stats).toMatchObject({
      totalUsages: 3,
      byResult: { success: 1, neutral: 0, failure: 1, pending: 1 },
      mostUsedTrigger: { type: 'concession', count: 2 },
      mostEffectiveTrigger: { type: 'concession', avgRating: 6 },
    });
    expect(result.current.stats?.successRate).toBe(50);
    expect(state.chamadas).toContain('order');
    expect(state.chamadas).toContain('limit');
  });

  it('nao quebra quando o historico vem vazio', async () => {
    state.respostas.push({ data: [], error: null });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(result.current.stats).toBeNull();
  });

  it('registra o erro de leitura e termina o carregamento', async () => {
    state.respostas.push({ data: null, error: new Error('offline') });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(state.logError).toHaveBeenCalled();
  });

  it('sem usuario devolve historico vazio sem consultar', async () => {
    state.user = null;
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.loading).toBe(false));
    expect(state.chamadas).toHaveLength(0);
    expect(result.current.history).toEqual([]);
    expect(await result.current.createUsage({ contact_id: 'c1', trigger_type: 'concession' })).toBeNull();
    expect(await result.current.updateUsage('u1', { notes: 'x' })).toBe(false);
    expect(await result.current.deleteUsage('u1')).toBe(false);
  });

  it('cria o uso com os valores padrao e recarrega o historico', async () => {
    state.respostas.push({ data: [], error: null });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.loading).toBe(false));
    state.respostas.push({ data: entrada({ id: 'novo', result: 'pending' }), error: null });
    let criado: TriggerUsageEntry | null = null;
    await act(async () => {
      criado = await result.current.createUsage({ contact_id: 'c2', trigger_type: 'scarcity' });
    });
    expect(criado).toMatchObject({ id: 'novo' });
    expect(state.chamadas).toContain('insert');
  });

  it('devolve null quando a criacao falha', async () => {
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.loading).toBe(false));
    state.respostas.push({ data: null, error: new Error('insert recusado') });
    await act(async () => {
      expect(await result.current.createUsage({ contact_id: 'c2', trigger_type: 'scarcity' })).toBeNull();
    });
    expect(state.logError).toHaveBeenCalled();
  });

  it('atualiza de forma otimista e reverte quando o banco recusa', async () => {
    state.respostas.push({ data: [entrada({ id: 'u1', notes: 'antigo' })], error: null });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.history).toHaveLength(1));

    state.respostas.push({ error: null });
    await act(async () => { expect(await result.current.updateUsage('u1', { notes: 'novo' })).toBe(true); });
    expect(result.current.history[0].notes).toBe('novo');

    state.respostas.push({ error: new Error('update recusado') });
    await act(async () => { expect(await result.current.updateUsage('u1', { notes: 'perdido' })).toBe(false); });
    expect(result.current.history[0].notes).toBe('novo');
  });

  it('exclui de forma otimista e restaura quando o banco recusa', async () => {
    state.respostas.push({ data: [entrada({ id: 'u1' }), entrada({ id: 'u2' })], error: null });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.history).toHaveLength(2));

    state.respostas.push({ error: null });
    await act(async () => { expect(await result.current.deleteUsage('u1')).toBe(true); });
    expect(result.current.history.map(e => e.id)).toEqual(['u2']);

    state.respostas.push({ error: new Error('delete recusado') });
    await act(async () => { expect(await result.current.deleteUsage('u2')).toBe(false); });
    expect(result.current.history.map(e => e.id)).toEqual(['u2']);
  });

  it('refetch recarrega a lista', async () => {
    state.respostas.push({ data: [entrada({ id: 'u1' })], error: null });
    const { result } = renderHook(() => useTriggerHistory());
    await waitFor(() => expect(result.current.history).toHaveLength(1));
    state.respostas.push({ data: [entrada({ id: 'u9' })], error: null });
    await act(async () => { await result.current.refetch(); });
    expect(result.current.history.map(e => e.id)).toEqual(['u9']);
  });
});
