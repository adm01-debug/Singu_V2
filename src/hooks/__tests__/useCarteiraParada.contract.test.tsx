import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { useEmpresasInativas, useEmpresasMaisEngajadas, useEmpresasParadas } from '../useCarteiraParada';

const rpc = mocks.rpc;

const INATIVA = {
  company_id: 'eaca07b8-8f95-40fd-9e68-a85534eed4d3',
  company_name: 'Lar - Medianeira /pr Vi',
  last_interaction_date: '2026-02-04',
  days_inactive: 305,
  is_customer: true,
  total_revenue: 10000,
  priority: 'ALTA',
};

const PARADA = {
  company_id: '3b10f6d4-82f6-4bc5-9131-63f9edfe674c',
  company_name: '3b Prime',
  user_name: 'Sem responsável',
  days_stale: 305,
  last_activity: '2026-02-04T00:00:00+00:00',
};

const ENGAJADA = {
  ranking: 1,
  company_id: '972956ab-42ae-443d-ba97-bdfc9f17bce7',
  nome_crm: 'Central Sicredi Centro Norte',
  total_interacoes: 91,
  ultima_interacao: '2026-02-04T12:20:47.083917+00:00',
};

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('useCarteiraParada', () => {
  beforeEach(() => {
    rpc.mockReset();
  });

  it('chama get_inactive_companies com dias e limite', async () => {
    rpc.mockResolvedValue({ data: [INATIVA], error: null });
    const { result } = renderHook(() => useEmpresasInativas(180, 20), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_inactive_companies', { p_days: 180, p_limit: 20 });
    expect(result.current.data?.[0].total_revenue).toBe(10000);
    expect(result.current.data?.[0].priority).toBe('ALTA');
  });

  it('aceita empresa inativa sem receita, sem data e sem prioridade', async () => {
    rpc.mockResolvedValue({
      data: [{ ...INATIVA, total_revenue: null, last_interaction_date: null, priority: null, is_customer: null }],
      error: null,
    });
    const { result } = renderHook(() => useEmpresasInativas(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].total_revenue).toBeNull();
    expect(result.current.data?.[0].last_interaction_date).toBeNull();
  });

  it('chama get_stale_companies com dias e limite', async () => {
    rpc.mockResolvedValue({ data: [PARADA], error: null });
    const { result } = renderHook(() => useEmpresasParadas(90, 20), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_stale_companies', { p_days: 90, p_limit: 20 });
    expect(result.current.data?.[0].user_name).toBe('Sem responsável');
  });

  it('chama get_top_companies_by_interactions com limite e janela', async () => {
    rpc.mockResolvedValue({ data: [ENGAJADA], error: null });
    const { result } = renderHook(() => useEmpresasMaisEngajadas(10, 365), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_top_companies_by_interactions', { p_limit: 10, p_days: 365 });
    expect(result.current.data?.[0].ranking).toBe(1);
  });

  it('aceita empresa engajada com nome vazio', async () => {
    rpc.mockResolvedValue({ data: [{ ...ENGAJADA, nome_crm: '' }], error: null });
    const { result } = renderHook(() => useEmpresasMaisEngajadas(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].nome_crm).toBe('');
  });

  it('devolve lista vazia quando o RPC responde null', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useEmpresasInativas(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([]);
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } });
    const { result } = renderHook(() => useEmpresasParadas(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('falha quando o contrato muda e company_id desaparece', async () => {
    const incompleto: Record<string, unknown> = { ...INATIVA };
    delete incompleto.company_id;
    rpc.mockResolvedValue({ data: [incompleto], error: null });
    const { result } = renderHook(() => useEmpresasInativas(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
