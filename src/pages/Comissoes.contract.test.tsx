import { MemoryRouter } from 'react-router-dom';
import { HelmetProvider } from 'react-helmet-async';
import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import Comissoes from './Comissoes';

const mocks = vi.hoisted(() => ({ painel: vi.fn(), lista: vi.fn(), podeGerir: vi.fn() }));
vi.mock('@/hooks/useCommissions', async (importOriginal) => {
  const real = await importOriginal<typeof import('@/hooks/useCommissions')>();
  return { ...real, useCommissionDashboard: mocks.painel, useMyCommissions: mocks.lista };
});
vi.mock('@/hooks/useComissoesGestao', () => ({ usePodeGerirComissoes: mocks.podeGerir }));
vi.mock('@/components/comissoes/ComissoesGestaoTable', () => ({
  ComissoesGestaoTable: () => <div data-testid="tabela-equipe" />,
}));

function renderPagina() {
  return render(
    <HelmetProvider><MemoryRouter><Comissoes /></MemoryRouter></HelmetProvider>,
  );
}

beforeEach(() => {
  mocks.painel.mockReturnValue({
    data: {
      pending: { count: 2, value: 750 },
      approved: { count: 0, value: 0 },
      paid_this_month: { count: 0, value: 0 },
      paid_total: { count: 0, value: 0 },
    },
    isLoading: false, isError: false, refetch: vi.fn(),
  });
  mocks.lista.mockReturnValue({ data: [], isLoading: false, isError: false, refetch: vi.fn() });
  mocks.podeGerir.mockReturnValue(false);
});
afterEach(cleanup);

describe('Tela de comissões', () => {
  it('mostra o valor a receber por situação', () => {
    renderPagina();
    expect(screen.getByText('Aguardando aprovação')).toBeInTheDocument();
    expect(screen.getByText(/R\$\s?750,00/)).toBeInTheDocument();
    expect(screen.getByText('2 comissões')).toBeInTheDocument();
  });

  it('sem comissão nenhuma explica de onde ela vem, em vez de tabela vazia', () => {
    renderPagina();
    expect(screen.getByText('Nenhuma comissão registrada')).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Abrir o pipeline' })).toHaveAttribute('href', '/pipeline');
  });

  it('erro no resumo oferece tentar de novo em vez de mostrar zero', () => {
    const refetch = vi.fn();
    mocks.painel.mockReturnValue({ data: undefined, isLoading: false, isError: true, refetch });
    renderPagina();
    expect(screen.getByText('Não foi possível carregar o resumo das suas comissões.')).toBeInTheDocument();
    expect(screen.queryByText(/R\$/)).toBeNull();
    expect(screen.getByRole('button', { name: /Tentar novamente/ })).toBeInTheDocument();
  });

  it('lista as comissões com situação traduzida', () => {
    mocks.lista.mockReturnValue({
      data: [{
        id: 'c1', deal_id: 'd1', deal_value: 10000, commission_pct: 5, commission_value: 500,
        status: 'approved', approved_at: null, paid_at: null, created_at: '2026-12-01T10:00:00Z',
      }],
      isLoading: false, isError: false, refetch: vi.fn(),
    });
    renderPagina();
    expect(screen.getByText('Minhas comissões')).toBeInTheDocument();
    expect(screen.getByText('Aprovada')).toBeInTheDocument();
    expect(screen.getByText(/R\$\s?500,00/)).toBeInTheDocument();
    expect(screen.getByText('5%')).toBeInTheDocument();
  });

  it('não renderiza AppLayout — o shell vem da rota-pai', () => {
    const { container } = renderPagina();
    expect(container.querySelector('[data-sidebar="sidebar"]')).toBeNull();
  });

  it('vendedor sem manage_team não vê a seção da equipe', () => {
    renderPagina();
    expect(screen.queryByTestId('tabela-equipe')).toBeNull();
  });

  it('gestor com manage_team vê a seção da equipe', () => {
    mocks.podeGerir.mockReturnValue(true);
    renderPagina();
    expect(screen.getByTestId('tabela-equipe')).toBeInTheDocument();
  });
});
