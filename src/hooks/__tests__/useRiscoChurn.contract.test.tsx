import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { useRiscoChurn } from '../useRiscoChurn';

const rpc = mocks.rpc;

const ANALISE = {
  data_corte: '2026-09-07T11:50:14.832467+00:00',
  dias_inatividade: 90,
  total_clientes_ativos: 540,
  clientes_inativos: 540,
  taxa_churn_potencial: 100,
  top_10_risco: [
    {
      company_id: 'eaca07b8-8f95-40fd-9e68-a85534eed4d3',
      nome_crm: 'Lar - Medianeira/pr Vi',
      ultima_interacao: '2026-02-04T19:08:38.063173+00:00',
      valor_total_compras: 10000,
    },
  ],
};

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('useRiscoChurn', () => {
  beforeEach(() => {
    rpc.mockReset();
  });

  it('chama get_churn_analysis com o periodo em dias', async () => {
    rpc.mockResolvedValue({ data: ANALISE, error: null });
    const { result } = renderHook(() => useRiscoChurn(90), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_churn_analysis', { p_days_inactive: 90 });
  });

  it('devolve os KPIs e a lista de clientes em risco', async () => {
    rpc.mockResolvedValue({ data: ANALISE, error: null });
    const { result } = renderHook(() => useRiscoChurn(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.clientes_inativos).toBe(540);
    expect(result.current.data?.taxa_churn_potencial).toBe(100);
    expect(result.current.data?.top_10_risco?.[0].nome_crm).toBe('Lar - Medianeira/pr Vi');
  });

  it('aceita ultima_interacao nula e top_10_risco nulo', async () => {
    rpc.mockResolvedValue({
      data: { ...ANALISE, top_10_risco: null },
      error: null,
    });
    const { result } = renderHook(() => useRiscoChurn(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.top_10_risco).toBeNull();
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } });
    const { result } = renderHook(() => useRiscoChurn(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('falha quando o payload perde um campo obrigatorio', async () => {
    const incompleto: Record<string, unknown> = { ...ANALISE };
    delete incompleto.clientes_inativos;
    rpc.mockResolvedValue({ data: incompleto, error: null });
    const { result } = renderHook(() => useRiscoChurn(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
