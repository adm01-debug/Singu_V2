import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));
const rpc = mocks.rpc;

import { useClientesPareto, useConcentracaoCarteira } from '../useConcentracaoCarteira';

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const CONCENTRACAO = {
  timestamp: '2026-12-06T08:00:00+00:00',
  valor_total: 15000,
  top_10_percentual: 100,
  top_20_percentual: 100,
  risco_concentracao: 'alto',
  top_5_clientes: [{ nome_crm: 'Lar', valor_total_compras: 10000, percentual: 66.67 }],
};

describe('useConcentracaoCarteira', () => {
  beforeEach(() => rpc.mockReset());

  it('chama get_customer_concentration e valida o payload', async () => {
    rpc.mockResolvedValue({ data: CONCENTRACAO, error: null });
    const { result } = renderHook(() => useConcentracaoCarteira(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_customer_concentration');
    expect(result.current.data?.risco_concentracao).toBe('alto');
    expect(result.current.data?.top_5_clientes?.[0].nome_crm).toBe('Lar');
  });

  it('rejeita risco fora do dominio esperado', async () => {
    rpc.mockResolvedValue({ data: { ...CONCENTRACAO, risco_concentracao: 'altissimo' }, error: null });
    const { result } = renderHook(() => useConcentracaoCarteira(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: new Error('permission denied') });
    const { result } = renderHook(() => useConcentracaoCarteira(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});

describe('useClientesPareto', () => {
  beforeEach(() => rpc.mockReset());

  it('chama get_pareto_customers e aceita lista vazia', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useClientesPareto(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_pareto_customers');
    expect(result.current.data).toEqual([]);
  });

  it('valida as linhas da curva ABC', async () => {
    rpc.mockResolvedValue({
      data: [
        { company_id: 'a', name: 'Lar', revenue: 10000, cumulative_pct: 66.7, pareto_group: 'Top 20%' },
      ],
      error: null,
    });
    const { result } = renderHook(() => useClientesPareto(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].pareto_group).toBe('Top 20%');
  });
});
