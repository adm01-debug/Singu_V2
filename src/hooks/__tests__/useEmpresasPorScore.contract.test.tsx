import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));
const rpc = mocks.rpc;

import { useDistribuicaoGradeEmpresas, useEmpresasPorScore } from '../useEmpresasPorScore';

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const DISTRIBUICAO = {
  total: 56606,
  avg_score: 46.7,
  grade_a: 0,
  grade_b: 3210,
  grade_c: 44582,
  grade_d: 7965,
  grade_f: 849,
};

describe('useDistribuicaoGradeEmpresas', () => {
  beforeEach(() => rpc.mockReset());

  it('chama get_lead_grade_distribution e valida o payload', async () => {
    rpc.mockResolvedValue({ data: DISTRIBUICAO, error: null });
    const { result } = renderHook(() => useDistribuicaoGradeEmpresas(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_lead_grade_distribution');
    expect(result.current.data?.total).toBe(56606);
    expect(result.current.data?.grade_c).toBe(44582);
  });

  it('falha quando o payload perde uma grade', async () => {
    const incompleto: Record<string, number> = { ...DISTRIBUICAO };
    delete incompleto.grade_c;
    rpc.mockResolvedValue({ data: incompleto, error: null });
    const { result } = renderHook(() => useDistribuicaoGradeEmpresas(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});

describe('useEmpresasPorScore', () => {
  beforeEach(() => rpc.mockReset());

  it('omite p_grade quando o filtro e "todas"', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useEmpresasPorScore('todas', 50), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_leads_by_score', { p_min_score: 0, p_limit: 50 });
  });

  it('envia p_grade quando uma grade e escolhida', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useEmpresasPorScore('B', 50), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_leads_by_score', { p_min_score: 0, p_limit: 50, p_grade: 'B' });
  });

  it('valida as linhas de empresa', async () => {
    rpc.mockResolvedValue({
      data: [
        {
          company_id: 'abc',
          nome_crm: 'Agua Mineral Elan',
          lead_score: 70,
          grade: 'B',
          status: 'ativo',
          is_customer: false,
          last_interaction: '2026-04-12T00:00:00Z',
        },
      ],
      error: null,
    });
    const { result } = renderHook(() => useEmpresasPorScore('B', 50), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].nome_crm).toBe('Agua Mineral Elan');
    expect(result.current.data?.[0].lead_score).toBe(70);
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: new Error('permission denied') });
    const { result } = renderHook(() => useEmpresasPorScore('todas', 50), { wrapper: envolver() });

    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
