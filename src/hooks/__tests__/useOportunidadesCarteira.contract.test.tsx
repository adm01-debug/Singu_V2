import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { useCandidatosUpsell, useClientesEsfriando } from '../useOportunidadesCarteira';

const rpc = mocks.rpc;

const UPSELL = [
  {
    company_id: 'eaca07b8-8f95-40fd-9e68-a85534eed4d3',
    name: 'Lar - Medianeira /pr Vi',
    last_deal_value: 10000,
    suggested_value: 13000,
  },
  {
    company_id: '61f361bf-ec76-42e8-a583-0cee734d9ac1',
    name: 'Sicoob Pa - Cláudia',
    last_deal_value: null,
    suggested_value: null,
  },
];

const ESFRIANDO = [
  {
    company_id: 'eaca07b8-8f95-40fd-9e68-a85534eed4d3',
    name: 'Lar - Medianeira /pr Vi',
    days_since_touch: 305,
    touchpoints_total: 34,
    revenue: 10000,
  },
  {
    company_id: '19b04f2c-dc17-422d-8d4e-f023592b34a8',
    name: 'Tech Lead It Solutions',
    days_since_touch: null,
    touchpoints_total: 0,
    revenue: 0,
  },
];

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('useCandidatosUpsell', () => {
  beforeEach(() => {
    rpc.mockReset();
  });

  it('chama get_upsell_candidates com o periodo em dias', async () => {
    rpc.mockResolvedValue({ data: UPSELL, error: null });
    const { result } = renderHook(() => useCandidatosUpsell(90), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_upsell_candidates', { p_days: 90 });
    expect(result.current.data).toHaveLength(2);
  });

  it('aceita cliente sem negocio fechado com valores nulos', async () => {
    rpc.mockResolvedValue({ data: UPSELL, error: null });
    const { result } = renderHook(() => useCandidatosUpsell(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[1].last_deal_value).toBeNull();
  });

  it('devolve lista vazia quando a RPC retorna null', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useCandidatosUpsell(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([]);
  });

  it('propaga erro da RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } });
    const { result } = renderHook(() => useCandidatosUpsell(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('falha quando o contrato perde company_id', async () => {
    const incompleto: Record<string, unknown> = { ...UPSELL[0] };
    delete incompleto.company_id;
    rpc.mockResolvedValue({ data: [incompleto], error: null });
    const { result } = renderHook(() => useCandidatosUpsell(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});

describe('useClientesEsfriando', () => {
  beforeEach(() => {
    rpc.mockReset();
  });

  it('chama get_low_touch_customers com o minimo de dias', async () => {
    rpc.mockResolvedValue({ data: ESFRIANDO, error: null });
    const { result } = renderHook(() => useClientesEsfriando(14), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_low_touch_customers', { p_min_days: 14 });
    expect(result.current.data?.[0].touchpoints_total).toBe(34);
  });

  it('aceita cliente nunca contatado com days_since_touch nulo', async () => {
    rpc.mockResolvedValue({ data: ESFRIANDO, error: null });
    const { result } = renderHook(() => useClientesEsfriando(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[1].days_since_touch).toBeNull();
  });

  it('propaga erro da RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'statement timeout' } });
    const { result } = renderHook(() => useClientesEsfriando(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
