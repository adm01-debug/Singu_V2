import type { ReactNode } from 'react';
import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  useWinLossRecords,
  useWinLossRecordByDeal,
  useWinLossReasons,
  useUpsertReason,
  useSeedReasons,
  useGenerateInsights,
  useWinLossMetrics,
} from '../useWinLoss';

const mocks = vi.hoisted(() => ({
  from: vi.fn(),
  rpc: vi.fn(),
  invoke: vi.fn(),
  toastError: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: mocks.from, rpc: mocks.rpc, functions: { invoke: mocks.invoke } },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('sonner', () => ({ toast: { error: mocks.toastError } }));

/** Query builder encadeável que resolve para a resposta informada. */
function builder(response: { data: unknown; error: unknown }) {
  const self: Record<string, unknown> = {};
  for (const m of ['select', 'eq', 'in', 'gte', 'order', 'limit', 'update', 'delete', 'upsert']) {
    self[m] = vi.fn(() => self);
  }
  self.maybeSingle = vi.fn(() => Promise.resolve(response));
  self.then = (resolve: (v: unknown) => unknown, reject?: (e: unknown) => unknown) =>
    Promise.resolve(response).then(resolve, reject);
  return self;
}

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({
    defaultOptions: { queries: { retry: false }, mutations: { retry: false } },
  });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

beforeEach(() => vi.resetAllMocks());

describe('useWinLossRecords', () => {
  it('aplica os filtros de outcome, concorrente e data sobre a consulta do usuário', async () => {
    const b = builder({ data: [{ id: 'r1' }], error: null });
    mocks.from.mockReturnValue(b);

    const { result } = renderHook(
      () => useWinLossRecords({ outcome: 'lost', competitor_id: 'c1', fromDate: '2026-01-01' }),
      { wrapper },
    );
    await waitFor(() => expect(result.current.isSuccess || result.current.isError).toBe(true));

    expect(mocks.from).toHaveBeenCalledWith('win_loss_records');
    expect(b.eq).toHaveBeenCalledWith('user_id', 'usuario-1');
    expect(b.eq).toHaveBeenCalledWith('outcome', 'lost');
    expect(b.eq).toHaveBeenCalledWith('competitor_id', 'c1');
    expect(b.gte).toHaveBeenCalledWith('recorded_at', '2026-01-01');
    expect(result.current.data).toEqual([{ id: 'r1' }]);
  });

  it('propaga o erro do banco em vez de devolver lista vazia', async () => {
    const failure = new Error('indisponível');
    mocks.from.mockReturnValue(builder({ data: null, error: failure }));

    const { result } = renderHook(() => useWinLossRecords(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess || result.current.isError).toBe(true));

    expect(result.current.isError).toBe(true);
    expect(result.current.data).toBeUndefined();
  });
});

describe('useWinLossRecordByDeal', () => {
  it('não consulta quando não há deal selecionado', () => {
    renderHook(() => useWinLossRecordByDeal(null), { wrapper });
    expect(mocks.from).not.toHaveBeenCalled();
  });

  it('devolve null quando o deal ainda não tem registro', async () => {
    mocks.from.mockReturnValue(builder({ data: null, error: null }));
    const { result } = renderHook(() => useWinLossRecordByDeal('deal-1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess || result.current.isError).toBe(true));
    expect(result.current.data).toBeNull();
  });
});

describe('useWinLossReasons', () => {
  it('inclui motivos do tipo "both" ao filtrar por desfecho', async () => {
    const b = builder({ data: [], error: null });
    mocks.from.mockReturnValue(b);
    const { result } = renderHook(() => useWinLossReasons('won'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess || result.current.isError).toBe(true));
    expect(b.eq).toHaveBeenCalledWith('active', true);
    expect(b.in).toHaveBeenCalledWith('outcome_type', ['won', 'both']);
  });
});

describe('useUpsertReason', () => {
  it('grava sempre com o usuário da sessão', async () => {
    const b = builder({ data: { id: 'm1', label: 'Preço' }, error: null });
    mocks.from.mockReturnValue(b);
    const { result } = renderHook(() => useUpsertReason(), { wrapper });

    await act(async () => {
      await result.current.mutateAsync({ category: 'price', label: 'Preço', outcome_type: 'lost' });
    });

    expect(b.upsert).toHaveBeenCalledWith(
      expect.objectContaining({ category: 'price', label: 'Preço', user_id: 'usuario-1' }),
      { onConflict: 'user_id,category,label' },
    );
  });

  it('falha quando o banco não devolve linha, em vez de fingir sucesso', async () => {
    mocks.from.mockReturnValue(builder({ data: null, error: null }));
    const { result } = renderHook(() => useUpsertReason(), { wrapper });

    await act(async () => {
      await expect(
        result.current.mutateAsync({ category: 'price', label: 'Preço', outcome_type: 'lost' }),
      ).rejects.toThrow('Falha ao salvar motivo');
    });
    expect(mocks.toastError).toHaveBeenCalledWith('Erro ao salvar motivo');
  });
});

describe('useSeedReasons', () => {
  it('propaga erro do RPC de motivos padrão', async () => {
    mocks.rpc.mockResolvedValue({ error: new Error('rpc falhou') });
    const { result } = renderHook(() => useSeedReasons(), { wrapper });
    await act(async () => {
      await expect(result.current.mutateAsync()).rejects.toThrow('rpc falhou');
    });
    expect(mocks.rpc).toHaveBeenCalledWith('seed_win_loss_defaults', { _user_id: 'usuario-1' });
    // A função checa auth.uid() == _user_id no banco (migration 20261212093000): o hook tem que mandar o id da sessão.
    expect(mocks.rpc.mock.calls.at(-1)?.[1]).toEqual({ _user_id: 'usuario-1' });
  });
});

describe('useGenerateInsights', () => {
  it('envia o período padrão e propaga erro da função', async () => {
    mocks.invoke.mockResolvedValue({ data: null, error: new Error('analyzer falhou') });
    const { result } = renderHook(() => useGenerateInsights(), { wrapper });
    await act(async () => {
      await expect(result.current.mutateAsync(30)).rejects.toThrow('analyzer falhou');
    });
    expect(mocks.invoke).toHaveBeenCalledWith('win-loss-analyzer', { body: { period_days: 30 } });
  });
});

describe('useWinLossMetrics', () => {
  it('calcula taxa de vitória apenas sobre os negócios decididos', async () => {
    const records = [
      { id: '1', outcome: 'won', primary_reason_id: null, competitor_id: null, deal_value: 1000, sales_cycle_days: 10 },
      { id: '2', outcome: 'won', primary_reason_id: null, competitor_id: null, deal_value: 3000, sales_cycle_days: 20 },
      { id: '3', outcome: 'lost', primary_reason_id: null, competitor_id: null, deal_value: 500, sales_cycle_days: null },
      { id: '4', outcome: 'pending', primary_reason_id: null, competitor_id: null, deal_value: null, sales_cycle_days: null },
      { id: '5', outcome: 'no_decision', primary_reason_id: null, competitor_id: null, deal_value: null, sales_cycle_days: null },
    ];
    mocks.from.mockImplementation((table: string) => {
      if (table === 'win_loss_records') return builder({ data: records, error: null });
      return builder({ data: [], error: null });
    });

    const { result } = renderHook(() => useWinLossMetrics(30), { wrapper });
    await waitFor(() => expect(result.current.isSuccess || result.current.isError).toBe(true));

    const metrics = result.current.data!;
    expect(metrics.total).toBe(5);
    expect(metrics.won).toBe(2);
    expect(metrics.lost).toBe(1);
    expect(metrics.pending).toBe(1);
    // 2 vencidos de 3 decididos: "no_decision" não entra no denominador.
    expect(metrics.win_rate).toBeCloseTo(66.7, 1);
    expect(metrics.avg_won_value).toBe(2000);
    expect(metrics.avg_lost_value).toBe(500);
    expect(metrics.avg_cycle_won).toBe(15);
    expect(metrics.top_loss_reason).toBeNull();
    expect(metrics.reason_distribution).toEqual([]);
    expect(metrics.competitor_distribution).toEqual([]);
  });
});
