import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => ({ rpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));

import { useConfirmarTriagem, useTriagemCadastros } from '../useTriagemCadastros';

const LINHA = {
  contact_id: '37f70dcb-626c-46a7-aec9-a67c314c9d0b',
  nome: 'Contato de prova',
  telefone: '11900000021',
  origem: 'zapp',
  status: 'sugerido',
  papel: 'fornecedor',
  confianca: 'alta',
  prova: 'segue nossa tabela',
  empresa_citada: null,
  company_id: null,
  empresa_nome: null,
  created_at: '2026-12-21T17:59:33.364007+00:00',
};

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('useTriagemCadastros', () => {
  beforeEach(() => {
    mocks.rpc.mockReset();
  });

  it('busca a fila com o limite informado', async () => {
    mocks.rpc.mockResolvedValue({ data: [LINHA], error: null });
    const { result } = renderHook(() => useTriagemCadastros(20), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(mocks.rpc).toHaveBeenCalledWith('get_triagem_cadastros', { p_limit: 20 });
    expect(result.current.data?.[0].papel).toBe('fornecedor');
  });

  it('recusa papel fora da lista', async () => {
    mocks.rpc.mockResolvedValue({ data: [{ ...LINHA, papel: 'chefe' }], error: null });
    const { result } = renderHook(() => useTriagemCadastros(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('confirma com papel e empresa escolhidos', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: null });
    const { result } = renderHook(() => useConfirmarTriagem(), { wrapper });
    result.current.mutate({ contactId: LINHA.contact_id, papel: 'cliente', companyId: null });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(mocks.rpc).toHaveBeenCalledWith('triagem_confirmar', {
      p_contact_id: LINHA.contact_id,
      p_papel: 'cliente',
      p_company_id: null,
    });
  });

  it('propaga a recusa do banco', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: { message: 'Cadastro já triado ou sem permissão para editar' } });
    const { result } = renderHook(() => useConfirmarTriagem(), { wrapper });
    result.current.mutate({ contactId: LINHA.contact_id, papel: 'outro', companyId: null });
    await waitFor(() => expect(result.current.isError).toBe(true));
  });
});
