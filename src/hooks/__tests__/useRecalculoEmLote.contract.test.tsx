import type { ReactNode } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useRecalcularHealthScores, useRecalcularRfmEmpresas } from '@/hooks/useRecalculoEmLote';

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: vi.fn() },
}));
vi.mock('sonner', () => ({
  toast: { success: vi.fn(), error: vi.fn(), info: vi.fn() },
}));

const rpc = vi.mocked(supabase.rpc);

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const invalidadas: unknown[][] = [];
  const original = client.invalidateQueries.bind(client);
  client.invalidateQueries = (filtros?: { queryKey?: unknown[] }) => {
    if (filtros?.queryKey) invalidadas.push(filtros.queryKey);
    return original(filtros as never);
  };
  const wrapper = ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
  return { wrapper, invalidadas };
}

afterEach(() => vi.clearAllMocks());

describe('useRecalcularHealthScores', () => {
  it('chama batch_calculate_customer_health com o limite e anuncia quantos clientes foram processados', async () => {
    rpc.mockResolvedValue({ data: { success: true, customers_processed: 37 }, error: null } as never);
    const { wrapper, invalidadas } = envolver();

    const { result } = renderHook(() => useRecalcularHealthScores(), { wrapper });
    result.current.mutate();

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('batch_calculate_customer_health', { p_limit: 500 });
    expect(toast.success).toHaveBeenCalledWith('Health score recalculado para 37 cliente(s)');
    expect(invalidadas).toEqual([['cs-accounts'], ['cs-account'], ['companies-map-data']]);
  });

  it('propaga erro do banco como toast de erro', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } } as never);
    const { wrapper } = envolver();

    const { result } = renderHook(() => useRecalcularHealthScores(), { wrapper });
    result.current.mutate();

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(toast.error).toHaveBeenCalled();
    expect(toast.success).not.toHaveBeenCalled();
  });
});

describe('useRecalcularRfmEmpresas', () => {
  it('avisa quando nenhuma empresa estava pendente', async () => {
    rpc.mockResolvedValue({ data: 0, error: null } as never);
    const { wrapper } = envolver();

    const { result } = renderHook(() => useRecalcularRfmEmpresas(), { wrapper });
    result.current.mutate();

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('calculate_all_rfm');
    expect(toast.info).toHaveBeenCalledWith('Nenhuma empresa pendente: todas foram recalculadas nos últimos 7 dias');
    expect(toast.success).not.toHaveBeenCalled();
  });

  it('anuncia quantas empresas foram recalculadas', async () => {
    rpc.mockResolvedValue({ data: 412, error: null } as never);
    const { wrapper, invalidadas } = envolver();

    const { result } = renderHook(() => useRecalcularRfmEmpresas(), { wrapper });
    result.current.mutate();

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(toast.success).toHaveBeenCalledWith('RFM recalculado para 412 empresa(s)');
    expect(invalidadas).toEqual([['company_rfm_scores']]);
  });
});
