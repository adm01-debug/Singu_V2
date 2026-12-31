import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { AprovarCadastro } from '../AprovarCadastro';

const mocks = vi.hoisted(() => ({ estado: {} as Record<string, unknown>, refetch: vi.fn() }));
vi.mock('@/hooks/usePedidoDeCadastro', () => ({ useParecidas: () => ({ isLoading: false, isError: false, refetch: mocks.refetch, ...mocks.estado }) }));

const aoAprovar = vi.fn();
const montar = () => render(<MemoryRouter><AprovarCadastro pedidoId="p1" ocupado={false} aoAprovar={aoAprovar} /></MemoryRouter>);

describe('Aprovar pedido de cadastro', () => {
  beforeEach(() => { vi.clearAllMocks(); mocks.estado = {}; });

  it('sem parecida, aprova direto', async () => {
    mocks.estado = { data: [] };
    montar();
    await userEvent.click(screen.getByRole('button', { name: /Aprovar e cadastrar/ }));
    expect(aoAprovar).toHaveBeenCalledWith();
  });

  it('com parecida, mostra qual é e só libera depois de dizer por que é outra', async () => {
    mocks.estado = { data: [{ company_id: 'e1', nome: 'Gráfica Central', cnpj: '11444777000161', papeis: 'fornecedor', arquivada: true, por: ['CNPJ', 'nome'], razao_social: null }] };
    montar();
    expect(screen.getByRole('link', { name: 'Gráfica Central' })).toHaveAttribute('href', '/empresas/e1');
    expect(screen.getByText('parecida por: CNPJ, nome')).toBeInTheDocument();
    expect(screen.getByText('Arquivada')).toBeInTheDocument();
    const botao = screen.getByRole('button', { name: 'É outra: cadastrar' });
    expect(botao).toBeDisabled();
    await userEvent.type(screen.getByLabelText('Por que não é nenhuma das parecidas'), 'É a filial');
    await userEvent.click(botao);
    expect(aoAprovar).toHaveBeenCalledWith('É a filial');
  });

  it('sem conseguir conferir, não deixa aprovar', () => {
    mocks.estado = { isError: true };
    montar();
    expect(screen.queryByRole('button', { name: /cadastrar/i })).not.toBeInTheDocument();
    expect(screen.getByRole('alert')).toHaveTextContent('Não foi possível conferir se a empresa já existe.');
  });
});
