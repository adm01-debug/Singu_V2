import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

// O mock fica fora de vi.mocked(supabase.rpc) de proposito: a sobrecarga tipada de
// supabase.rpc cobre centenas de RPCs e estoura o verificador (TS2589) no typecheck.
const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { useContatosSemEmpresa, useEmpresasSemCnpj } from '../usePendenciasCadastro';

const rpc = mocks.rpc;

const ORFAOS = [
  {
    contact_id: '37f70dcb-626c-46a7-aec9-a67c314c9d0b',
    nome: 'Promo Brindes',
    created_at: '2026-03-06T13:55:18.785046+00:00',
  },
];

const SEM_CNPJ = [
  {
    company_id: 'b330b356-8f9a-4156-a851-1bccc8c799e0',
    nome: 'PAC UBIRATA',
    status: 'ativo',
    created_at: '2026-10-22T17:59:33.364007+00:00',
  },
];

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('usePendenciasCadastro', () => {
  beforeEach(() => {
    rpc.mockReset();
  });

  it('busca contatos sem empresa com o limite informado', async () => {
    rpc.mockResolvedValue({ data: ORFAOS, error: null });
    const { result } = renderHook(() => useContatosSemEmpresa(20), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_orphan_contacts', { p_limit: 20 });
    expect(result.current.data?.[0].nome).toBe('Promo Brindes');
  });

  it('busca empresas sem CNPJ com o limite informado', async () => {
    rpc.mockResolvedValue({ data: SEM_CNPJ, error: null });
    const { result } = renderHook(() => useEmpresasSemCnpj(20), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(rpc).toHaveBeenCalledWith('get_companies_without_cnpj', { p_limit: 20 });
    expect(result.current.data?.[0].status).toBe('ativo');
  });

  it('trata retorno nulo como lista vazia', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useContatosSemEmpresa(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([]);
  });

  it('aceita nome nulo', async () => {
    rpc.mockResolvedValue({ data: [{ ...ORFAOS[0], nome: null }], error: null });
    const { result } = renderHook(() => useContatosSemEmpresa(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.[0].nome).toBeNull();
  });

  it('propaga erro do RPC', async () => {
    rpc.mockResolvedValue({ data: null, error: { message: 'permission denied' } });
    const { result } = renderHook(() => useEmpresasSemCnpj(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('falha quando o payload perde um campo obrigatorio', async () => {
    const incompleto: Record<string, unknown> = { ...SEM_CNPJ[0] };
    delete incompleto.company_id;
    rpc.mockResolvedValue({ data: [incompleto], error: null });
    const { result } = renderHook(() => useEmpresasSemCnpj(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
