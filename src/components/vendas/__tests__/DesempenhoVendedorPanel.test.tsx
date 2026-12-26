import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { DesempenhoVendedorPanel } from '@/components/vendas/DesempenhoVendedorPanel';
import type { PainelDesempenho } from '@/lib/vendas/xp';

/**
 * As 8 tabelas do SalesPro ficaram em `_dormant` sem tela. Estes testes travam
 * o contrato do painel que passou a lê-las (migration 20261209174600).
 */
const fx = vi.hoisted(() => {
  const painel: PainelDesempenho = {
    salespersonId: '11111111-1111-1111-1111-111111111111',
    nome: 'Vendedora Um',
    totalXp: 168,
    nivel: 2,
    xpProximoNivel: 132,
    metas: { calls: 30, emails: 20, meetings: 3, linkedin: 10, whatsapp: 15 },
    realizado: { calls: 1, emails: 20, meetings: 1, linkedin: 10, whatsapp: 15 },
    somAtivo: true,
    volume: 0.7,
    somCelebracao: 'default',
    somNotificacao: 'default',
    conquistas: 1,
    vendasGanhas: 1,
    vendasPerdidas: 0,
  };
  return {
    painel,
    estado: { data: painel as PainelDesempenho | null, isLoading: false, isError: false, error: null as unknown, refetch: vi.fn() },
    extrato: {
      data: [{ id: 'x1', xp: 123, origem: 'venda', descricao: 'Venda concluida: Cliente Teste', em: '2026-12-09T15:00:00Z' }],
      isLoading: false,
    },
    definirMetas: { mutate: vi.fn(), isPending: false },
    definirPreferencias: { mutate: vi.fn(), isPending: false },
  };
});

vi.mock('@/hooks/useDesempenhoVendas', () => ({
  usePainelDesempenho: () => fx.estado,
  useExtratoXp: () => fx.extrato,
  useDesempenhoActions: () => ({
    definirMetas: fx.definirMetas,
    definirPreferencias: fx.definirPreferencias,
  }),
}));

describe('DesempenhoVendedorPanel', () => {
  it('mostra XP, nível e placar do vendedor', () => {
    render(<DesempenhoVendedorPanel />);
    expect(screen.getByTestId('desempenho-xp')).toHaveTextContent('168 XP');
    expect(screen.getByText(/nível 2/i)).toBeInTheDocument();
    expect(screen.getByTestId('desempenho-ganhas')).toHaveTextContent('1 ganhas');
  });

  it('mostra meta × realizado de cada canal', () => {
    render(<DesempenhoVendedorPanel />);
    expect(screen.getByTestId('realizado-calls')).toHaveTextContent('1 de 30 hoje');
    expect(screen.getByTestId('realizado-emails')).toHaveTextContent('20 de 20 hoje');
  });

  it('lista só os canais que ainda faltam, do maior buraco para o menor', () => {
    render(<DesempenhoVendedorPanel />);
    const texto = screen.getByTestId('desempenho-em-falta').textContent ?? '';
    expect(texto).toContain('Ligações (29)');
    expect(texto).toContain('Reuniões (2)');
    expect(texto).not.toContain('E-mails');
  });

  it('mostra o XP que ainda cabe no dia pelos pesos do banco', () => {
    render(<DesempenhoVendedorPanel />);
    // 29 ligações x 5 + 2 reuniões x 15 = 175
    expect(screen.getByTestId('desempenho-potencial')).toHaveTextContent('+175 XP');
  });

  it('recusa meta acima de 500 sem chamar a RPC', async () => {
    render(<DesempenhoVendedorPanel />);
    const campo = screen.getByTestId('meta-calls');
    await userEvent.clear(campo);
    await userEvent.type(campo, '600');
    expect(screen.getByTestId('erro-metas')).toHaveTextContent('500');
    expect(screen.getByTestId('salvar-metas')).toBeDisabled();
    expect(fx.definirMetas.mutate).not.toHaveBeenCalled();
  });

  it('salva as metas válidas pela RPC', async () => {
    render(<DesempenhoVendedorPanel />);
    const campo = screen.getByTestId('meta-meetings');
    await userEvent.clear(campo);
    await userEvent.type(campo, '5');
    await userEvent.click(screen.getByTestId('salvar-metas'));
    expect(fx.definirMetas.mutate).toHaveBeenCalledWith(expect.objectContaining({ meetings: 5, calls: 30 }));
  });

  it('recusa volume fora de 0–1', async () => {
    render(<DesempenhoVendedorPanel />);
    const campo = screen.getByTestId('volume');
    await userEvent.clear(campo);
    await userEvent.type(campo, '2');
    expect(screen.getByTestId('erro-preferencias')).toHaveTextContent('volume');
    expect(screen.getByTestId('salvar-preferencias')).toBeDisabled();
  });

  it('mostra o extrato de XP', () => {
    render(<DesempenhoVendedorPanel />);
    expect(screen.getAllByTestId('extrato-linha')).toHaveLength(1);
    expect(screen.getByText('+123')).toBeInTheDocument();
  });

  it('explica quando o usuário não tem cadastro de vendedor', () => {
    fx.estado.data = null;
    render(<DesempenhoVendedorPanel />);
    expect(screen.getByTestId('desempenho-sem-vendedor')).toHaveTextContent(/cadastro de vendedor/i);
    fx.estado.data = fx.painel;
  });

  it('avisa que o módulo não foi ativado quando o banco ainda não o tem', () => {
    fx.estado.isError = true;
    fx.estado.error = { code: 'PGRST202', message: 'not found' };
    render(<DesempenhoVendedorPanel />);
    expect(screen.getByTestId('desempenho-erro')).toHaveTextContent(/não foi ativado/);
    expect(screen.getByTestId('desempenho-erro')).not.toHaveTextContent(/migration|20261209174600/);
    fx.estado.isError = false;
    fx.estado.error = null;
  });
});
