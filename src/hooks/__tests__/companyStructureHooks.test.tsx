import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { roteador } from './stubSupabase';

const mocks = vi.hoisted(() => ({ from: vi.fn(), rpc: vi.fn(), toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'user-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from, rpc: mocks.rpc } }));
vi.mock('sonner', () => ({ toast: mocks.toast }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

import { useAcoesEstrutura, useEstruturaEmpresa, useGruposEconomicos } from '../useCompanyStructure';
import { validarGrupo, validarMatriz } from '../useCompanyStructure';

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('estrutura da empresa (comportamento)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.from.mockImplementation(roteador({}));
    mocks.rpc.mockResolvedValue({ data: { status: 'ok' }, error: null });
  });

  it('lê grupo econômico e matriz', async () => {
    mocks.from.mockImplementation(roteador({
      companies: { data: { grupo_economico_id: 'g1', matriz_id: 'm1' }, error: null },
    }));
    const { result } = renderHook(() => useEstruturaEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({ grupoId: 'g1', matrizId: 'm1' });
  });

  it('empresa sem estrutura devolve nulos', async () => {
    mocks.from.mockImplementation(roteador({ companies: { data: null, error: null } }));
    const { result } = renderHook(() => useEstruturaEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({ grupoId: null, matrizId: null });
  });

  it('lista grupos econômicos quando habilitado', async () => {
    mocks.from.mockImplementation(roteador({ grupos_economicos: { data: [{ id: 'g1', nome: 'Grupo A' }], error: null } }));
    const { result } = renderHook(() => useGruposEconomicos(true), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([{ id: 'g1', nome: 'Grupo A' }]);
  });

  it('vincula ao grupo e define filial', async () => {
    const { result } = renderHook(() => useAcoesEstrutura('c1'), { wrapper });
    await result.current.vincularGrupo.mutateAsync('g1');
    await result.current.definirFilial.mutateAsync('m1');
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(['vincular_empresa_grupo', 'definir_como_filial']);
  });

  it('banco recusando a operação vira erro', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: { status: 'error', message: 'Grupo inexistente.' }, error: null });
    const { result } = renderHook(() => useAcoesEstrutura('c1'), { wrapper });
    await expect(result.current.vincularGrupo.mutateAsync('g9')).rejects.toThrow('Grupo inexistente.');
  });

  it('validações de matriz e grupo', () => {
    expect(validarMatriz('c1', '')).toMatch(/Escolha a empresa matriz/);
    expect(validarMatriz('c1', 'c1')).toMatch(/filial de si mesma/);
    expect(validarMatriz('c1', 'm1')).toBeNull();
    expect(validarGrupo('', null)).toMatch(/Escolha o grupo/);
    expect(validarGrupo('g1', 'g1')).toMatch(/já pertence/);
    expect(validarGrupo('g1', 'g2')).toBeNull();
  });
});
