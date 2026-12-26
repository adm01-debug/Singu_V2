import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { PropsWithChildren } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useAuditAnalytics } from './useAuditAnalytics';
import { useForecastNarrative } from './useForecasting';
import { useRecommendPlaybooks } from './usePlaybooks';

const mocks = vi.hoisted(() => ({ invoke: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { functions: { invoke: mocks.invoke } } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'dono' } }) }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn() } }));

const wrapper = ({ children }: PropsWithChildren) => (
  <QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}>{children}</QueryClientProvider>
);

/** Formatos copiados do `jsonOk` de cada function: o caminho feliz não pode ser recusado. */
describe('respostas reais das edges passam pela validação', () => {
  beforeEach(() => vi.clearAllMocks());

  it('audit-analytics entrega o resumo', async () => {
    const resumo = {
      total_logs: 2,
      top_entities: [{ entity: 'contact', count: 2 }],
      operations_by_type: [{ action: 'update', count: 2 }],
      activity_by_hour: Array.from({ length: 24 }, (_, hour) => ({ hour, count: 0 })),
      period: '30d',
    };
    mocks.invoke.mockResolvedValue({ data: { ...resumo, traceId: 'abc' }, error: null });
    const { result } = renderHook(() => useAuditAnalytics(), { wrapper });
    await waitFor(() => expect(result.current.data).toEqual(resumo));
  });

  it('forecast-narrative entrega o texto e os números', async () => {
    const narrativa = { narrative: 'Quota em risco.', commit: 1000, best_case: 500, quota: 3000, at_risk_count: 1 };
    mocks.invoke.mockResolvedValue({ data: narrativa, error: null });
    const { result } = renderHook(() => useForecastNarrative(), { wrapper });
    await act(async () => { expect(await result.current.mutateAsync('periodo-1')).toEqual(narrativa); });
    expect(mocks.invoke).toHaveBeenCalledWith('forecast-narrative', { body: { period_id: 'periodo-1' } });
  });

  it('playbook-recommender sem concorrente devolve battle_card nulo e preserva a linha inteira', async () => {
    const resposta = {
      recommendations: [{
        playbook: { id: 'p1', name: 'Preço', scenario: 'objection', description: null, usage_count: 0 },
        score: 0, reasons: [],
      }],
      battle_card: null,
    };
    mocks.invoke.mockResolvedValue({ data: { ...resposta, context: {} }, error: null });
    const { result } = renderHook(() => useRecommendPlaybooks(), { wrapper });
    await act(async () => { expect(await result.current.mutateAsync({})).toEqual(resposta); });
  });
});
