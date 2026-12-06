import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));
const rpc = mocks.rpc;

import { useCandidatosReativacao, useVazamentosFunil } from '../useVazamentosFunil';

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const VAZAMENTOS = {
  periodo_dias: 90,
  ativados_sem_compra: 538,
  empresas_sem_contato: 376,
  contatos_sem_ativacao: 0,
  empresas_inativas_30d: 56979,
};

describe('useVazamentosFunil', () => {
  beforeEach(() => rpc.mockReset());

  it('chama get_funnel_leakage_analysis com o periodo e valida o payload', async () => {
    rpc.mockResolvedValue({ data: VAZAMENTOS, error: null });
    const { result } = renderHook(() => useVazamentosFunil(90), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_funnel_leakage_analysis', { p_days: 90 });
    expect(result.current.data?.empresas_inativas_30d).toBe(56979);
  });

  it('falha quando o payload perde um indicador', async () => {
    const incompleto: Record<string, number> = { ...VAZAMENTOS };
    delete incompleto.empresas_sem_contato;
    rpc.mockResolvedValue({ data: incompleto, error: null });
    const { result } = renderHook(() => useVazamentosFunil(90), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: new Error('permission denied') });
    const { result } = renderHook(() => useVazamentosFunil(90), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});

describe('useCandidatosReativacao', () => {
  beforeEach(() => rpc.mockReset());

  it('passa dias e limite e aceita lista vazia', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useCandidatosReativacao(60, 20), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_reactivation_candidates', { p_days: 60, p_limit: 20 });
    expect(result.current.data).toEqual([]);
  });

  it('valida as linhas de candidatas', async () => {
    rpc.mockResolvedValue({
      data: [{ company_id: 'abc', name: 'Lar', days_inactive: 120, revenue: 5000 }],
      error: null,
    });
    const { result } = renderHook(() => useCandidatosReativacao(60, 20), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].days_inactive).toBe(120);
  });
});
