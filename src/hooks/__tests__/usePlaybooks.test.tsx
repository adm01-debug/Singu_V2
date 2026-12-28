import { act, renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  SCENARIO_LABELS,
  SECTION_LABELS,
  useDeletePlaybook,
  useGeneratePlaybook,
  useLogPlaybookUsage,
  usePlaybook,
  usePlaybookUsageLog,
  usePlaybooks,
  useRecommendPlaybooks,
  useUpsertPlaybook,
} from '@/hooks/usePlaybooks';

interface Resultado { data?: unknown; error?: unknown }

interface Construtor extends PromiseLike<Resultado> {
  select: () => Construtor;
  eq: (coluna?: string, valor?: unknown) => Construtor;
  order: () => Construtor;
  limit: () => Construtor;
  ilike: (coluna?: string, valor?: unknown) => Construtor;
  or: (valor?: unknown) => Construtor;
  gte: (coluna?: string, valor?: unknown) => Construtor;
  insert: (values?: unknown) => Construtor;
  update: (values?: unknown) => Construtor;
  delete: () => Construtor;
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
  logError: vi.fn(),
}));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: state.user }) }));
vi.mock('sonner', () => ({ toast: { success: state.sucesso, error: state.erro } }));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (e: Error, padrao?: string) => e?.message ?? padrao ?? 'erro' }));
vi.mock('@/lib/logger', () => ({ logger: { error: state.logError, warn: vi.fn() } }));
vi.mock('@tanstack/react-query', async () => {
  const real = await vi.importActual<typeof import('@tanstack/react-query')>('@tanstack/react-query');
  return {
    ...real,
    useQueryClient: () => ({ invalidateQueries: state.invalidar, setQueryData: vi.fn(), getQueryData: vi.fn() }),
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
    ilike: (coluna, valor) => { state.chamadas.push({ tabela, operacao: 'ilike', coluna, valor }); return corrente; },
    or: (valor) => { state.chamadas.push({ tabela, operacao: 'or', valor }); return corrente; },
    gte: (coluna, valor) => { state.chamadas.push({ tabela, operacao: 'gte', coluna, valor }); return corrente; },
    insert: (values) => { state.chamadas.push({ tabela, operacao: 'insert', valor: values }); return corrente; },
    update: (values) => { state.chamadas.push({ tabela, operacao: 'update', valor: values }); return corrente; },
    delete: () => { state.chamadas.push({ tabela, operacao: 'delete' }); return corrente; },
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
  return ({ children }: { children: ReactNode }) => <QueryClientProvider client={qc}>{children}</QueryClientProvider>;
}

const playbookUuid = '99999999-9999-4999-8999-999999999999';
const contatoUuid = '44444444-4444-4444-8444-444444444444';

const playbook = (extra: Record<string, unknown> = {}) => ({
  id: playbookUuid, user_id: 'usuario-A', name: 'Objeção de preço', scenario: 'objection_handling',
  usage_count: 3, active: true, ...extra,
});

beforeEach(() => {
  vi.clearAllMocks();
  state.user = { id: 'usuario-A' };
  state.filas = {};
  state.chamadas = [];
});

describe('usePlaybooks', () => {
  it('lista os playbooks ativos por padrão', async () => {
    state.filas.sales_playbooks = [{ data: [playbook()], error: null }];
    const { result } = renderHook(() => usePlaybooks(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ tabela: 'sales_playbooks', coluna: 'active', valor: true }));
  });

  it('aplica cenário, indústria e busca', async () => {
    state.filas.sales_playbooks = [{ data: [], error: null }];
    const { result } = renderHook(
      () => usePlaybooks({ scenario: 'discovery', industry: 'Saúde', search: 'preço', activeOnly: false }),
      { wrapper: envolver() },
    );
    await waitFor(() => expect(result.current.isLoading || result.current.isPending).toBe(false));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ coluna: 'scenario', valor: 'discovery' }));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ operacao: 'ilike', coluna: 'industry_target', valor: '%Saúde%' }));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ operacao: 'or', valor: 'name.ilike.%preço%,description.ilike.%preço%' }));
    expect(state.chamadas.some(c => c.coluna === 'active')).toBe(false);
  });

  it('expõe erro de leitura', async () => {
    state.filas.sales_playbooks = [{ data: null, error: new Error('negado') }];
    const { result } = renderHook(() => usePlaybooks(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('usePlaybook', () => {
  it('lê um playbook específico', async () => {
    state.filas.sales_playbooks = [{ data: playbook(), error: null }];
    const { result } = renderHook(() => usePlaybook(playbookUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toEqual(expect.objectContaining({ name: 'Objeção de preço' })));
  });

  it('não consulta sem identificador', async () => {
    const { result } = renderHook(() => usePlaybook(undefined), { wrapper: envolver() });
    await waitFor(() => expect(result.current.isLoading || result.current.isPending).toBe(true));
    expect(state.chamadas).toHaveLength(0);
  });

  it('expõe erro de leitura específica', async () => {
    state.filas.sales_playbooks = [{ data: null, error: new Error('sumiu') }];
    const { result } = renderHook(() => usePlaybook(playbookUuid), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('useUpsertPlaybook', () => {
  it('atualiza preenchendo padrões de conteúdo e tags', async () => {
    state.filas.sales_playbooks = [{ data: playbook(), error: null }];
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync({ id: playbookUuid, name: 'Objeção de preço' }); });
    expect(state.chamadas).toContainEqual({
      tabela: 'sales_playbooks', operacao: 'update',
      valor: expect.objectContaining({ content: { sections: [] }, tags: [], active: true, user_id: 'usuario-A' }),
    });
    expect(state.sucesso).toHaveBeenCalledWith('Playbook salvo com sucesso');
  });

  it('avisa quando o playbook a atualizar não existe', async () => {
    state.filas.sales_playbooks = [{ data: null, error: null }];
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ id: playbookUuid, name: 'X' })).rejects.toThrow('Playbook não encontrado');
    expect(state.erro).toHaveBeenCalled();
  });

  it('cria novo playbook', async () => {
    state.filas.sales_playbooks = [{ data: playbook(), error: null }];
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync({ name: 'Novo', scenario: 'discovery' }); });
    expect(state.chamadas).toContainEqual({
      tabela: 'sales_playbooks', operacao: 'insert',
      valor: expect.objectContaining({ name: 'Novo', scenario: 'discovery', user_id: 'usuario-A' }),
    });
  });

  it('exige nome e cenário na criação', async () => {
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ scenario: 'discovery' })).rejects.toThrow('Nome do playbook é obrigatório');
    await expect(result.current.mutateAsync({ name: 'Sem cenário' })).rejects.toThrow('Cenário do playbook é obrigatório');
  });

  it('avisa quando a criação não devolve registro', async () => {
    state.filas.sales_playbooks = [{ data: null, error: null }];
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ name: 'Novo', scenario: 'discovery' })).rejects.toThrow('Falha ao criar playbook');
  });

  it('recusa salvar sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ name: 'X', scenario: 'discovery' })).rejects.toThrow('Usuário não autenticado');
  });

  it('registra erro do banco', async () => {
    state.filas.sales_playbooks = [{ data: null, error: new Error('violação de unicidade') }];
    const { result } = renderHook(() => useUpsertPlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ name: 'X', scenario: 'discovery' })).rejects.toThrow('violação de unicidade');
    expect(state.logError).toHaveBeenCalled();
  });
});

describe('useDeletePlaybook', () => {
  it('remove o playbook', async () => {
    state.filas.sales_playbooks = [{ data: null, error: null }];
    const { result } = renderHook(() => useDeletePlaybook(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync(playbookUuid); });
    expect(state.chamadas).toContainEqual(expect.objectContaining({ tabela: 'sales_playbooks', operacao: 'delete' }));
    expect(state.sucesso).toHaveBeenCalledWith('Playbook removido');
  });

  it('recusa remover sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useDeletePlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync(playbookUuid)).rejects.toThrow('Não autenticado');
  });

  it('avisa erro ao remover', async () => {
    state.filas.sales_playbooks = [{ data: null, error: new Error('em uso') }];
    const { result } = renderHook(() => useDeletePlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync(playbookUuid)).rejects.toThrow('em uso');
    expect(state.erro).toHaveBeenCalledWith('em uso');
  });
});

describe('useGeneratePlaybook', () => {
  it('gera playbook por IA', async () => {
    // Formato real da function: a linha salva vem em `playbook`, e é o id dela que abre a tela.
    state.invocar.mockResolvedValue({ data: { playbook: playbook(), generated: {} }, error: null });
    const { result } = renderHook(() => useGeneratePlaybook(), { wrapper: envolver() });
    const gerado = await (async () => {
      let saida: unknown;
      await act(async () => { saida = await result.current.mutateAsync({ scenario: 'discovery', prompt: 'SaaS B2B' }); });
      return saida;
    })();
    expect(gerado).toEqual(expect.objectContaining({ id: playbookUuid, name: 'Objeção de preço' }));
    expect(state.invocar).toHaveBeenCalledWith('playbook-generator', { body: { scenario: 'discovery', prompt: 'SaaS B2B' } });
    expect(state.sucesso).toHaveBeenCalledWith('Playbook gerado por IA');
  });

  it('propaga erro retornado pela função', async () => {
    state.invocar.mockResolvedValue({ data: { error: 'sem cota' }, error: null });
    const { result } = renderHook(() => useGeneratePlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ scenario: 'discovery', prompt: 'x' })).rejects.toThrow('sem cota');
  });

  it('propaga erro de transporte', async () => {
    state.invocar.mockResolvedValue({ data: null, error: new Error('502') });
    const { result } = renderHook(() => useGeneratePlaybook(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ scenario: 'discovery', prompt: 'x' })).rejects.toThrow('502');
    expect(state.erro).toHaveBeenCalledWith('502');
  });
});

describe('useRecommendPlaybooks', () => {
  it('recomenda playbooks para o contato', async () => {
    state.invocar.mockResolvedValue({ data: { recommendations: [{ playbook: playbook(), score: 0.9, reasons: ['estágio'] }] }, error: null });
    const { result } = renderHook(() => useRecommendPlaybooks(), { wrapper: envolver() });
    let saida: { recommendations: unknown[] } | undefined;
    await act(async () => { saida = await result.current.mutateAsync({ contact_id: contatoUuid }) as { recommendations: unknown[] }; });
    expect(saida?.recommendations).toHaveLength(1);
    expect(state.invocar).toHaveBeenCalledWith('playbook-recommender', { body: { contact_id: contatoUuid } });
  });

  it('avisa quando a resposta vem fora do formato', async () => {
    state.invocar.mockResolvedValue({ data: { context: {} }, error: null });
    const { result } = renderHook(() => useRecommendPlaybooks(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({})).rejects.toThrow('resposta inesperada');
  });

  it('avisa erro de recomendação', async () => {
    state.invocar.mockResolvedValue({ data: null, error: new Error('indisponível') });
    const { result } = renderHook(() => useRecommendPlaybooks(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({})).rejects.toThrow('indisponível');
    expect(state.erro).toHaveBeenCalledWith('indisponível');
  });
});

describe('useLogPlaybookUsage', () => {
  it('registra uso com contexto', async () => {
    state.filas.playbook_usage_log = [{ data: null, error: null }];
    const { result } = renderHook(() => useLogPlaybookUsage(), { wrapper: envolver() });
    await act(async () => {
      await result.current.mutateAsync({ playbook_id: playbookUuid, action: 'copied', context: { origem: 'card' } });
    });
    expect(state.chamadas).toContainEqual({
      tabela: 'playbook_usage_log', operacao: 'insert',
      valor: expect.objectContaining({ action: 'copied', playbook_id: playbookUuid, context: { origem: 'card' }, user_id: 'usuario-A' }),
    });
  });

  it('não propaga erro de log, apenas registra', async () => {
    state.filas.playbook_usage_log = [{ data: null, error: new Error('log indisponível') }];
    const { result } = renderHook(() => useLogPlaybookUsage(), { wrapper: envolver() });
    await act(async () => { await result.current.mutateAsync({ action: 'opened' }); });
    expect(state.logError).toHaveBeenCalled();
  });

  it('recusa registrar sem autenticação', async () => {
    state.user = null;
    const { result } = renderHook(() => useLogPlaybookUsage(), { wrapper: envolver() });
    await expect(result.current.mutateAsync({ action: 'opened' })).rejects.toThrow('Not authenticated');
  });
});

describe('usePlaybookUsageLog', () => {
  it('aplica janela padrão de 30 dias', async () => {
    state.filas.playbook_usage_log = [{ data: [{ id: 'l1', action: 'copied' }], error: null }];
    const { result } = renderHook(() => usePlaybookUsageLog(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.data).toHaveLength(1));
    const filtro = state.chamadas.find(c => c.operacao === 'gte');
    const desde = new Date(String(filtro?.valor)).getTime();
    const esperado = Date.now() - 30 * 86_400_000;
    expect(Math.abs(desde - esperado)).toBeLessThan(60_000);
  });

  it('filtra por playbook e janela informada', async () => {
    state.filas.playbook_usage_log = [{ data: [], error: null }];
    const { result } = renderHook(() => usePlaybookUsageLog({ playbookId: playbookUuid, days: 7 }), { wrapper: envolver() });
    await waitFor(() => expect(result.current.isLoading || result.current.isPending).toBe(false));
    expect(state.chamadas).toContainEqual(expect.objectContaining({ coluna: 'playbook_id', valor: playbookUuid }));
    const desde = new Date(String(state.chamadas.find(c => c.operacao === 'gte')?.valor)).getTime();
    expect(Math.abs(desde - (Date.now() - 7 * 86_400_000))).toBeLessThan(60_000);
  });

  it('expõe erro do histórico de uso', async () => {
    state.filas.playbook_usage_log = [{ data: null, error: new Error('timeout') }];
    const { result } = renderHook(() => usePlaybookUsageLog(), { wrapper: envolver() });
    await waitFor(() => expect(result.current.error).toBeTruthy());
  });
});

describe('rótulos', () => {
  it('cobre todos os cenários e seções de playbook', () => {
    expect(Object.keys(SCENARIO_LABELS).length).toBeGreaterThan(0);
    expect(Object.keys(SECTION_LABELS).length).toBeGreaterThan(0);
    expect(Object.values(SCENARIO_LABELS).every(v => typeof v === 'string' && v.length > 0)).toBe(true);
    expect(Object.values(SECTION_LABELS).every(v => typeof v === 'string' && v.length > 0)).toBe(true);
  });
});
