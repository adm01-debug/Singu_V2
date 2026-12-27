import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const m = vi.hoisted(() => ({ rpc: vi.fn(), juncoes: [] as unknown[], saida: [] as unknown[], gestor: true, toast: { success: vi.fn(), warning: vi.fn(), error: vi.fn() } }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    rpc: m.rpc,
    from: (tabela: string) => {
      const data = () => (tabela === 'contato_nao_contatar' ? m.saida : m.juncoes);
      const q = { select: () => q, is: () => q, eq: () => q, in: () => q, order: () => q, limit: () => Promise.resolve({ data: data(), error: null }) };
      return q;
    },
  },
}));
vi.mock('sonner', () => ({ toast: m.toast }));
vi.mock('@/hooks/useFilaDeLeads', () => ({ useGestorDeLeads: () => ({ gestor: m.gestor, faltaSegundoFator: false }) }));
vi.mock('@/components/cadastro/EntityPicker', () => ({
  EntityPicker: ({ onChange }: { onChange: (v: { id: string; label: string }) => void }) => (
    <button onClick={() => onChange({ id: 'outra', label: 'Outra' })}>escolher outra</button>
  ),
}));

import { JuncoesRecentes, JuntarPendente } from '../JuntarPendente';

const ANA = { contact_id: 'certo', nome: 'Ana Lima', empresa: 'Cliente X', vendedor: 'Vendedora', por: ['nome', 'telefone'] };
const abre = (tela: React.ReactElement) =>
  render(<QueryClientProvider client={new QueryClient({ defaultOptions: { queries: { retry: false } } })}><MemoryRouter>{tela}</MemoryRouter></QueryClientProvider>);

describe('juntar cadastro pendente', () => {
  beforeEach(() => {
    m.gestor = true; m.juncoes = []; m.saida = [];
    m.rpc.mockReset(); Object.values(m.toast).forEach((f) => f.mockReset());
    m.rpc.mockImplementation((nome: string) => Promise.resolve(nome === 'contato_pendente_parecidos' ? { data: [ANA], error: null }
      : { data: { fusao_id: 'f1', leads_entregues: 1, vendedor: 'Vendedora', nao_devolvidos: [] }, error: null }));
  });

  it('só procura quando o gestor pede, junta com o parecido e oferece desfazer', async () => {
    abre(<JuntarPendente contactId="pend" nome="Ana" />);
    expect(m.rpc).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'Já tem cadastro? Juntar' }));
    expect(await screen.findByText('mesmo nome e telefone')).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Juntar a Ana Lima' }));
    await waitFor(() => expect(m.toast.success).toHaveBeenCalled());
    expect(m.rpc).toHaveBeenCalledWith('contato_juntar_pendente', { p_pendente: 'pend', p_certo: 'certo' });
    const [, opcoes] = m.toast.success.mock.calls[0];
    expect(opcoes.description).toContain('Vendedora');
    opcoes.action.onClick();
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('contato_fusao_desfazer', { p_fusao_id: 'f1' }));
  });

  it('pedido de saída: vale por padrão, e dizer que não é da pessoa exige o motivo', async () => {
    m.saida = [{ id: 'n1' }];
    abre(<JuntarPendente contactId="pend" nome="Ana" />);
    fireEvent.click(screen.getByRole('button', { name: 'Já tem cadastro? Juntar' }));
    const caixa = await screen.findByRole('checkbox', { name: /Pediu para não receber contato/ });
    expect(caixa).toBeChecked();
    const botao = await screen.findByRole('button', { name: 'Juntar a Ana Lima' });
    fireEvent.click(caixa);
    expect(botao).toBeDisabled();
    fireEvent.change(screen.getByLabelText('Por que o pedido não é desta pessoa?'), { target: { value: 'o filho digitou' } });
    fireEvent.click(botao);
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('contato_juntar_pendente', { p_pendente: 'pend', p_certo: 'certo', p_saida_vale: false, p_saida_motivo: 'o filho digitou' }));
  });

  it('sem parecido, deixa buscar outra pessoa', async () => {
    m.rpc.mockResolvedValueOnce({ data: [], error: null });
    abre(<JuntarPendente contactId="pend" nome="Ana" />);
    fireEvent.click(screen.getByRole('button', { name: 'Já tem cadastro? Juntar' }));
    expect(await screen.findByText(/Ninguém com o mesmo/)).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Juntar' })).toBeDisabled();
    fireEvent.click(screen.getByText('escolher outra'));
    fireEvent.click(screen.getByRole('button', { name: 'Juntar' }));
    await waitFor(() => expect(m.rpc).toHaveBeenCalledWith('contato_juntar_pendente', { p_pendente: 'pend', p_certo: 'outra' }));
  });

  it('erro na busca não vira "ninguém encontrado"', async () => {
    m.rpc.mockResolvedValue({ data: null, error: { message: 'sem permissão', code: '42501' } });
    abre(<JuntarPendente contactId="pend" nome="Ana" />);
    fireEvent.click(screen.getByRole('button', { name: 'Já tem cadastro? Juntar' }));
    expect(await screen.findByRole('alert')).toHaveTextContent('Não foi possível procurar');
    expect(screen.queryByText(/Ninguém com o mesmo/)).toBeNull();
  });

  it('as últimas junções têm volta, e a ressalva aparece', async () => {
    m.juncoes = [{ id: 'f9', nome_arquivado: 'Ana', nome_fica: 'Ana Lima', contato_fica_id: 'certo', feita_em: '2026-12-27T12:00:00Z' }];
    m.rpc.mockResolvedValue({ data: { fusao_id: 'f9', nao_devolvidos: [{ tabela: 'interactions', quantos: 1 }] }, error: null });
    abre(<JuncoesRecentes />);
    fireEvent.click(await screen.findByRole('button', { name: 'Desfazer a junção de Ana' }));
    await waitFor(() => expect(m.toast.warning).toHaveBeenCalled());
    expect(m.rpc).toHaveBeenCalledWith('contato_fusao_desfazer', { p_fusao_id: 'f9' });
  });

  it('quem não é gestor não vê as junções', async () => {
    m.gestor = false;
    m.juncoes = [{ id: 'f9', nome_arquivado: 'Ana', nome_fica: 'Ana Lima', contato_fica_id: 'certo', feita_em: '2026-12-27T12:00:00Z' }];
    abre(<JuncoesRecentes />);
    await new Promise((r) => setTimeout(r, 20));
    expect(screen.queryByText('Juntados por último')).toBeNull();
  });
});
