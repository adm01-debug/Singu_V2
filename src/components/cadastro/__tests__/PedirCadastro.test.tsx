import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const mocks = vi.hoisted(() => ({ rpc: vi.fn(), ok: vi.fn(), erro: vi.fn(), resposta: { status: 'success' } as Record<string, string>, pedidos: [] as unknown[] }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/hooks/useActionToast', () => ({ useActionToast: () => ({ success: mocks.ok, error: mocks.erro }) }));

import { PedirCadastro } from '../PedirCadastro';

function montar(inicial?: Parameters<typeof PedirCadastro>[0]['inicial']) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  render(<QueryClientProvider client={client}><PedirCadastro inicial={inicial} /></QueryClientProvider>);
}

beforeEach(() => {
  vi.clearAllMocks();
  mocks.resposta = { status: 'success' };
  mocks.pedidos = [];
  mocks.rpc.mockImplementation((nome: string) => Promise.resolve({ data: nome === 'cadastro_pedir' ? mocks.resposta : mocks.pedidos, error: null }));
});

describe('Pedir cadastro de empresa', () => {
  it('manda o que veio do link com o que a pessoa completou, e avisa que o pedido foi enviado', async () => {
    montar({ nome: 'Gráfica Nova', cnpj: '12345678000195', papel: 'fornecedor' });
    expect(screen.getByLabelText('Nome da empresa')).toHaveValue('Gráfica Nova');
    await userEvent.type(screen.getByLabelText('Para que precisa (opcional)'), 'pagar a nota 10');
    await userEvent.click(screen.getByRole('button', { name: 'Pedir cadastro' }));
    await waitFor(() => expect(mocks.ok).toHaveBeenCalled());
    expect(mocks.rpc).toHaveBeenCalledWith('cadastro_pedir', {
      p_nome: 'Gráfica Nova', p_papel: 'fornecedor', p_cnpj: '12345678000195', p_email: undefined, p_motivo: 'pagar a nota 10',
    });
    expect(screen.getByLabelText('Nome da empresa')).toHaveValue('');
  });

  it('sem dizer o que a empresa é para nós, não envia', () => {
    montar({ nome: 'Loja' });
    expect(screen.getByRole('button', { name: 'Pedir cadastro' })).toBeDisabled();
  });

  it('CNPJ que já existe: mostra o aviso do banco e não limpa o formulário', async () => {
    mocks.resposta = { status: 'error', message: 'Já existe empresa com este CNPJ.' };
    montar({ nome: 'Loja', papel: 'cliente' });
    await userEvent.click(screen.getByRole('button', { name: 'Pedir cadastro' }));
    await waitFor(() => expect(mocks.erro).toHaveBeenCalledWith('O pedido não foi enviado', 'Já existe empresa com este CNPJ.'));
    expect(screen.getByLabelText('Nome da empresa')).toHaveValue('Loja');
  });

  it('acompanha os próprios pedidos, com o motivo da recusa', async () => {
    mocks.pedidos = [{ id: 'p1', nome: 'Loja', status: 'recusada', motivo: 'Já existe a matriz', pedido_em: '2026-12-27T12:00:00Z' }];
    montar();
    expect(await screen.findByText('Recusada')).toBeInTheDocument();
    expect(screen.getByText('Motivo: Já existe a matriz')).toBeInTheDocument();
  });
});
