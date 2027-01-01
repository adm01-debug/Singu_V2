import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const m = vi.hoisted(() => ({ rpc: vi.fn(), linhas: [] as unknown[], achados: [] as unknown[] }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: m.rpc } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

import { SeloReceita } from '../SeloReceita';
import { SituacaoReceitaCard } from '../SituacaoReceitaCard';

const LINHA = { customer_id: 'c1', company_id: 'e1', nome: 'Acme', cnpj: '1', situacao: 'Baixada', situacao_data: '2026-05-10', vendedor: 'Vendedora', acao: null, acao_motivo: null, nova_empresa_id: null, nova_empresa: null, total: 1 };
const abre = (gestor: boolean) =>
  render(<QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}><MemoryRouter><SituacaoReceitaCard visaoGestor={gestor} /></MemoryRouter></QueryClientProvider>);

describe('clientes que não estão ativos na Receita', () => {
  beforeEach(() => {
    m.linhas = [LINHA]; m.achados = [{ company_id: 'e2', nome: 'Acme Nova', cnpj: '2', cidade: 'Cidade/SP', vendedor: null, por: ['e-mail'] }]; m.rpc.mockReset();
    m.rpc.mockImplementation((n: string) => Promise.resolve({ error: null, data: n === 'carteira_receita_listar' ? m.linhas : n === 'carteira_receita_cnpj_novo' ? m.achados : { status: 'success' } }));
  });

  it('o vendedor procura o CNPJ novo e não tem o botão de tirar', async () => {
    abre(false);
    expect(await screen.findByText('Baixada na Receita em 10/05/2026')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Resolver Acme' }));
    expect(screen.queryByRole('button', { name: 'Tirar da carteira' })).toBeNull();
    fireEvent.click(await screen.findByRole('button', { name: 'Acme agora é Acme Nova' }));
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('carteira_receita_decidir', { p_customer_id: 'c1', p_acao: 'novo_cnpj', p_motivo: 'mesma empresa com CNPJ novo', p_nova_empresa_id: 'e2' }));
  });

  it('o gestor só tira com motivo', async () => {
    abre(true);
    fireEvent.click(await screen.findByRole('button', { name: 'Resolver Acme' }));
    const tirar = screen.getByRole('button', { name: 'Tirar da carteira' });
    expect(tirar).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Motivo para Acme'), { target: { value: 'fechou de vez' } });
    fireEvent.click(tirar);
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('carteira_receita_decidir', { p_customer_id: 'c1', p_acao: 'sair', p_motivo: 'fechou de vez', p_nova_empresa_id: undefined }));
  });

  it('quem já saiu só pode ser devolvido', async () => {
    m.linhas = [{ ...LINHA, vendedor: null, acao: 'sair', acao_motivo: 'fechou' }];
    abre(true);
    fireEvent.click(await screen.findByRole('button', { name: 'Resolver Acme' }));
    expect(screen.getByRole('button', { name: 'Devolver ao vendedor' })).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Manter na carteira' })).toBeNull();
  });

  it('sem nada a resolver, não ocupa a tela; erro aparece', async () => {
    m.linhas = [];
    const { container, unmount } = abre(false);
    await waitFor(() => expect(m.rpc).toHaveBeenCalled());
    expect(container.querySelector('#receita')).toBeNull();
    unmount();
    m.rpc.mockResolvedValue({ data: null, error: { message: 'x' } });
    abre(false);
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível carregar');
  });

  it('selo: problema na Receita, falta do CNPJ ou nada', () => {
    const { rerender, container } = render(<SeloReceita cnpj={null} situacao={null} />);
    expect(screen.getByText('Falta o CNPJ')).toBeInTheDocument();
    rerender(<SeloReceita cnpj="1" situacao="INAPTA" />);
    expect(screen.getByText('Inapta na Receita')).toBeInTheDocument();
    rerender(<SeloReceita cnpj="1" situacao="ATIVA" />);
    expect(container).toBeEmptyDOMElement();
  });
});
