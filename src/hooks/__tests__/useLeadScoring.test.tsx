import { act, renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  useLeadScore,
  useLeadScoreDistribution,
  useLeadScoreHistory,
  useRecomputeAllLeads,
  useRecomputeLead,
  useScoreRules,
  useScoreThresholds,
  useTopLeads,
  useUpdateRule,
  useUpdateThreshold,
} from '@/hooks/useLeadScoring';

interface Resultado { data?: unknown; error?: unknown }

interface Construtor extends PromiseLike<Resultado> {
  select: () => Construtor;
  eq: (coluna?: string, valor?: unknown) => Construtor;
  order: () => Construtor;
  limit: () => Construtor;
  update: (values?: unknown) => Construtor;
  maybeSingle: () => Promise<Resultado>;
}

interface Chamada { tabela: string; operacao: string; coluna?: string; valor?: unknown }

const state = vi.hoisted(() => ({
  user: { id: 'usuario-A' } as { id: string } | null,
  filas: {} as Record<string, Resultado[]>,
  chamadas: [] as Chamada[],
  invocar: vi.fn(),
  invalidar: vi.fn(),
  sucesso: vi.fn(),
  erro: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: state.user }) }));
vi.mock('sonner', () => ({ toast: { success: state.sucesso, error: state.erro } }));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (e: Error) => e?.message ?? 'erro' }));
vi.mock('@tanstack/react-query', async () => {
  const real = await vi.importActual<typeof import('@tanstack/react-query')>('@tanstack/react-query');
  return {
    ...real,
    useQueryClient: () => ({
      invalidateQueries: state.invalidar,
      setQueryData: vi.fn(),
      getQueryData: vi.fn(),
    }),
  };
});

function proxima(tabela: string): Resultado {
  const fila = state.filas[tabela] ?? [];
  return fila.shift() ?? { data: [], error: null };
}

function construtor(tabela: string): Construtor {
  const corrente: Construtor = {
    select: () => { state.chamadas.push({ tabela, operacao: 'select' }); return corrente; },
    eq: (coluna, valor) => { state.chamadas.push({ tabela, operacao: 'eq', coluna, valor }); return corrente; },
    order: () => corrente,
    limit: () => corrente,
    update: (values) => { state.chamadas.push({ tabela, operacao: 'update', valor: values }); return corrente; },
    maybeSingle: () => Promise.resolve(proxima(tabela)),
    then: (ok, erro) => Promise.resolve(proxima(tabela)).then(ok, erro),
  };
  return corrente;
}

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (tabela: string) => construtor(tabela),
    functions: { invoke: (...args: unknown[]) => state.invocar(...args) },
  },
}));

function envolver() {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: 0 }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={qc}>{children}</QueryClientProvider>
  );
}

const contatoUuid = '44444444-4444-4444-8444-444444444444';
const scoreUuid = '66666666-6666-4666-8666-666666666666';
const regraUuid = '77777777-7777-4777-8777-777777777777';
const limiarUuid = '88888888-8888-4888-8888-888888888888';

const linhaScore = (extra: Record<string, unknown> = {}) => ({
  id: scoreUuid, user_id: 'usuario-A', contact_id: contatoUuid,
  fit_score: 20, engagement_score: 20, intent_score: 30, relationship_score: 20,
  total_score: 90, grade: 'on_fire', score_change: 5, previous_score: 85,
  computed_at: '2026-12-10T10:00:00.000Z', last_calculated_at: '2026-12-10T10:00:00.000Z', ...extra,
});

beforeEach(() => {
  vi.clearAllMocks();
  state.user = { id: 'usuario-A' };
  state.filas = {};
  state.chamadas = [];
});

describe('useLeadScore', () => {
  it('devolve a pontuação do contato com a categoria em formato de exibição', async () => {
    state.filas.lead_scores = [{ data: linhaScore(), error: null }];
    const { result } = renderHook(() => useLeadScore(contatoUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toBeTruthy());
    expect(result.current.data).toEqual(expect.objectContaining({ grade: 'A', total_score: 90 }));
  });

  it('devolve nulo quando o contato não tem pontuação', async () => {
    state.filas.lead_scores = [{ data: null, error: null }];
    const { result } = renderHook(() => useLeadScore(contatoUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.isLoading || result.current.isPending).toBe(false));
    expect(result.current.data).toBeNull();
  });

  it('expõe erro de leitura da pontuação', async () => {
    state.filas.lead_scores = [{ data: null, error: new Error('sem acesso') }];
    const { result } = renderHook(() => useLeadScore(contatoUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useTopLeads', () => {
  it('lista todos os leads com categorias traduzidas', async () => {
    state.filas.lead_scores = [{ data: [linhaScore({ grade: 'warm' }), linhaScore({ grade: 'cold' })], error: null }];
    const { result } = renderHook(() => useTopLeads('all'), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(2));
    expect(result.current.data?.map(l => l.grade)).toEqual(['C', 'D']);
  });

  it('filtra pela categoria traduzida para o valor armazenado', async () => {
    state.filas.lead_scores = [{ data: [linhaScore()], error: null }];
    const { result } = renderHook(() => useTopLeads('A'), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ tabela: 'lead_scores', coluna: 'grade', valor: 'on_fire' }));
  });

  it('expõe erro na lista de leads', async () => {
    state.filas.lead_scores = [{ data: null, error: new Error('timeout') }];
    const { result } = renderHook(() => useTopLeads(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useLeadScoreDistribution', () => {
  it('agrega carteira, média e mudanças recentes', async () => {
    const recente = new Date(Date.now() - 3_600_000).toISOString();
    const antigo = new Date(Date.now() - 5 * 86_400_000).toISOString();
    state.filas.lead_scores = [{
      data: [
        { grade: 'on_fire', total_score: 90, computed_at: recente, score_change: 4 },
        { grade: 'hot', total_score: 70, computed_at: antigo, score_change: 9 },
        { grade: 'warm', total_score: 50, computed_at: recente, score_change: 0 },
        { grade: 'cold', total_score: 20, computed_at: recente, score_change: null },
      ], error: null,
    }];
    const { result } = renderHook(() => useLeadScoreDistribution(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data?.total).toBe(4));
    expect(result.current.data).toEqual({ A: 1, B: 1, C: 1, D: 1, avg: 57.5, total: 4, changes24h: 1 });
  });

  it('devolve carteira vazia', async () => {
    state.filas.lead_scores = [{ data: [], error: null }];
    const { result } = renderHook(() => useLeadScoreDistribution(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data?.total).toBe(0));
    expect(result.current.data).toEqual({ A: 0, B: 0, C: 0, D: 0, avg: 0, total: 0, changes24h: 0 });
  });

  it('expõe erro da distribuição', async () => {
    state.filas.lead_scores = [{ data: null, error: new Error('permissão') }];
    const { result } = renderHook(() => useLeadScoreDistribution(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useLeadScoreHistory', () => {
  it('traduz categoria e preserva o detalhamento', async () => {
    state.filas.lead_score_history = [{
      data: [
        { id: 'h1', contact_id: contatoUuid, total_score: 80, grade: 'hot', fit_score: 20, engagement_score: 20, intent_score: 20, relationship_score: 20, breakdown: { dimensions: { fit: 20 } }, recorded_at: '2026-12-01T10:00:00.000Z' },
        { id: 'h2', contact_id: contatoUuid, total_score: 40, grade: null, fit_score: 10, engagement_score: 10, intent_score: 10, relationship_score: 10, breakdown: null, recorded_at: '2026-12-02T10:00:00.000Z' },
      ], error: null,
    }];
    const { result } = renderHook(() => useLeadScoreHistory(contatoUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(2));
    expect(result.current.data?.[0]).toEqual(expect.objectContaining({ grade: 'B', breakdown: { dimensions: { fit: 20 } } }));
    expect(result.current.data?.[1]).toEqual(expect.objectContaining({ grade: null, breakdown: {} }));
  });

  it('expõe erro do histórico', async () => {
    state.filas.lead_score_history = [{ data: null, error: new Error('falha') }];
    const { result } = renderHook(() => useLeadScoreHistory(contatoUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useRecomputeLead', () => {
  it('recalcula um lead e invalida os caches afetados', async () => {
    state.invocar.mockResolvedValue({ data: { ok: true }, error: null });
    const { result } = renderHook(() => useRecomputeLead(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync(contatoUuid); });
    expect(state.invocar).toHaveBeenCalledWith('lead-scorer', { body: { contact_id: contatoUuid } });
    expect(state.sucesso).toHaveBeenCalledWith('Lead score recalculado');
    expect(state.invalidar).toHaveBeenCalledTimes(4);
  });

  it('avisa falha do recálculo individual', async () => {
    state.invocar.mockResolvedValue({ data: null, error: new Error('sem crédito') });
    const { result } = renderHook(() => useRecomputeLead(), { wrapper: envolver() });
    await expect(result.current.mutateAsync(contatoUuid)).rejects.toThrow('sem crédito');
    expect(state.erro).toHaveBeenCalledWith('Erro: sem crédito');
  });
});

describe('useRecomputeAllLeads', () => {
  it('recalcula em lote com o limite padrão', async () => {
    state.invocar.mockResolvedValue({ data: { processed: 42 }, error: null });
    const { result } = renderHook(() => useRecomputeAllLeads(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync(undefined); });
    expect(state.invocar).toHaveBeenCalledWith('lead-scorer', { body: { batch: true, limit: 100 } });
    expect(state.sucesso).toHaveBeenCalledWith('42 leads recalculados');
    expect(state.invalidar).toHaveBeenCalledTimes(2);
  });

  it('respeita limite informado e avisa falha', async () => {
    state.invocar.mockResolvedValue({ data: null, error: new Error('fila cheia') });
    const { result } = renderHook(() => useRecomputeAllLeads(), { wrapper: envolver() });
    await expect(result.current.mutateAsync(10)).rejects.toThrow('fila cheia');
    expect(state.invocar).toHaveBeenCalledWith('lead-scorer', { body: { batch: true, limit: 10 } });
    expect(state.erro).toHaveBeenCalledWith('Erro: fila cheia');
  });
});

describe('useScoreRules', () => {
  it('lista as regras de pontuação', async () => {
    state.filas.lead_score_rules = [{ data: [{ id: regraUuid, dimension: 'fit', signal_key: 'cargo', weight: 10, decay_days: 30, active: true }], error: null }];
    const { result } = renderHook(() => useScoreRules(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(result.current.data?.[0]).toEqual(expect.objectContaining({ signal_key: 'cargo' }));
  });

  it('expõe erro na leitura das regras', async () => {
    state.filas.lead_score_rules = [{ data: null, error: new Error('negado') }];
    const { result } = renderHook(() => useScoreRules(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useUpdateRule', () => {
  it('grava apenas peso, decaimento e ativação', async () => {
    state.filas.lead_score_rules = [{ data: null, error: null }];
    const { result } = renderHook(() => useUpdateRule(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync({ id: regraUuid, weight: 25, decay_days: 7, active: false }); });
    expect(state.chamadas).toContainEqual({
      tabela: 'lead_score_rules', operacao: 'update', valor: { weight: 25, decay_days: 7, active: false },
    });
    expect(state.sucesso).toHaveBeenCalledWith('Regra atualizada');
  });

  it('avisa erro ao gravar regra', async () => {
    state.filas.lead_score_rules = [{ data: null, error: new Error('conflito') }];
    const { result } = renderHook(() => useUpdateRule(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ id: regraUuid, weight: 1 })).rejects.toThrow('conflito');
    expect(state.erro).toHaveBeenCalledWith('conflito');
  });

  it('recusa gravar sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useUpdateRule(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ id: regraUuid, weight: 1 })).rejects.toThrow('Não autenticado');
  });
});

describe('useScoreThresholds', () => {
  it('lista os limiares de categoria', async () => {
    state.filas.lead_score_thresholds = [{ data: [{ id: limiarUuid, grade: 'A', min_score: 80 }], error: null }];
    const { result } = renderHook(() => useScoreThresholds(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(result.current.data?.[0]).toEqual({ id: limiarUuid, grade: 'A', min_score: 80 });
  });

  it('expõe erro na leitura dos limiares', async () => {
    state.filas.lead_score_thresholds = [{ data: null, error: new Error('falhou') }];
    const { result } = renderHook(() => useScoreThresholds(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useUpdateThreshold', () => {
  it('grava o novo mínimo', async () => {
    state.filas.lead_score_thresholds = [{ data: null, error: null }];
    const { result } = renderHook(() => useUpdateThreshold(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync({ id: limiarUuid, min_score: 75 }); });
    expect(state.chamadas).toContainEqual({ tabela: 'lead_score_thresholds', operacao: 'update', valor: { min_score: 75 } });
    expect(state.sucesso).toHaveBeenCalledWith('Threshold atualizado');
  });

  it('avisa erro ao gravar mínimo', async () => {
    state.filas.lead_score_thresholds = [{ data: null, error: new Error('bloqueado') }];
    const { result } = renderHook(() => useUpdateThreshold(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ id: limiarUuid, min_score: 70 })).rejects.toThrow('bloqueado');
    expect(state.erro).toHaveBeenCalledWith('bloqueado');
  });

  it('recusa gravar sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useUpdateThreshold(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ id: limiarUuid, min_score: 70 })).rejects.toThrow('Não autenticado');
  });
});
