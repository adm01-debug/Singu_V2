import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useCompaniesCompletoView } from './useCompaniesCompletoView';
import { useCompaniesDuplicatasView } from './useCompaniesDuplicatasView';
import { useCompanyDuplicates } from './useCompanyIntelligence';

const externo = vi.hoisted(() => ({ query: vi.fn() }));
vi.mock('@/lib/externalData', () => ({ queryExternalData: externo.query }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: vi.fn(), rpc: vi.fn() } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'dono' } }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

function envolver({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

/** Todas as colunas usadas em filtros de uma chamada. */
function colunasFiltradas(chamada: number) {
  const args = externo.query.mock.calls[chamada][0] as { filters?: Array<{ column: string }> };
  return (args.filters ?? []).map((f) => f.column);
}

describe('Views de empresa: filtros só com colunas que a view tem', () => {
  beforeEach(() => vi.clearAllMocks());

  it('vw_companies_completo é filtrada só por id (não tem user_id)', async () => {
    externo.query.mockResolvedValue({ data: [{ id: 'emp-1', total_contacts: 3 }], error: null });
    const { result } = renderHook(() => useCompaniesCompletoView('emp-1'), { wrapper: envolver });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(colunasFiltradas(0)).toEqual(['id']);
  });

  it('vw_companies_duplicatas é lida sem filtro de user_id', async () => {
    externo.query.mockResolvedValue({ data: [], error: null });
    const { result } = renderHook(() => useCompaniesDuplicatasView(10), { wrapper: envolver });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(colunasFiltradas(0)).toEqual([]);
  });
});

describe('Duplicatas da empresa pelo grupo de razão social', () => {
  beforeEach(() => vi.clearAllMocks());

  it('busca a razão social por id e lista o grupo, sem a própria empresa', async () => {
    externo.query
      .mockResolvedValueOnce({ data: [{ id: 'emp-1', razao_social: 'ACME LTDA' }], error: null })
      .mockResolvedValueOnce({
        data: [
          { id: 'emp-1', title: 'Acme', razao_social: 'ACME LTDA', cnpj: '1', duplicatas_count: 2, is_master: true },
          { id: 'emp-2', title: 'Acme Filial', razao_social: 'ACME LTDA', cnpj: '2', duplicatas_count: 2, is_master: false },
        ],
        error: null,
      });

    const { result } = renderHook(() => useCompanyDuplicates('emp-1'), { wrapper: envolver });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    expect(colunasFiltradas(0)).toEqual(['id']);
    expect(colunasFiltradas(1)).toEqual(['razao_social']);
    expect(result.current.data).toEqual([
      { id: 'emp-2', name: 'Acme Filial', cnpj: '2', duplicatasCount: 2, isMaster: false },
    ]);
  });

  it('empresa fora de qualquer grupo devolve lista vazia sem a segunda consulta', async () => {
    externo.query.mockResolvedValueOnce({ data: [], error: null });
    const { result } = renderHook(() => useCompanyDuplicates('emp-sozinha'), { wrapper: envolver });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([]);
    expect(externo.query).toHaveBeenCalledTimes(1);
  });
});
