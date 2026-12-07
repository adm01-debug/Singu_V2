import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen } from '@testing-library/react';
import { ManagementPanel } from '@/components/performance/ManagementPanel';

const hook = vi.hoisted(() => ({ valor: {} as Record<string, unknown> }));

vi.mock('@/hooks/useManagementPanel', async (orig) => {
  const real = await orig<typeof import('@/hooks/useManagementPanel')>();
  return { ...real, useManagementPanel: () => hook.valor };
});

const ok = <T,>(data: T) => ({ data, isLoading: false, isError: false, refetch: vi.fn() });

function cenario(over: Record<string, unknown> = {}) {
  hook.valor = {
    isAdmin: true,
    carregandoPapel: false,
    kpis: ok({
      revenueMtd: 0, revenueYtd: 15000, pipelineValue: 25000, dealsWonMtd: 0, totalDealsOpen: 1,
      winRate: null, avgDealCycleDays: null, totalCompanies: 1, totalContacts: 1, activeUsers: 23, interactionsMtd: 0,
    }),
    fechamento: ok({ mesAtual: 'December 2026', diasPassados: 7, diasRestantes: 24, valorRealizado: 0, taxaDiaria: 0, projecaoFinal: 0, clientesNoMes: 0, empresasNoMes: 0 }),
    previsao: ok({ metodologia: 'Media móvel 6 meses', mediaMensalHistorica: null, totalProjetado: null, meses: [{ mes: '2027-01-01T00:00:00+00:00', valorProjetado: null }] }),
    metas: ok([{ user_name: 'Vendedor 1', quota: 100000, achieved: 0, pct_achieved: 0, status: 'Atenção' }]),
    gargalos: ok([{ stage: 'proposta', stuck_deals: 1, avg_days_stuck: 238.4, total_value: 25000 }]),
    ...over,
  };
}

describe('ManagementPanel', () => {
  beforeEach(() => cenario());

  it('admin vê os blocos com os valores', () => {
    render(<ManagementPanel />);
    expect(screen.getByText('Visão da gestão')).toBeInTheDocument();
    expect(screen.getByText('R$ 15.000')).toBeInTheDocument();
    expect(screen.getAllByText('R$ 25.000').length).toBeGreaterThan(0);
    expect(screen.getByText('Vendedor 1')).toBeInTheDocument();
    expect(screen.getByText('proposta')).toBeInTheDocument();
  });

  it('não-admin não vê nada', () => {
    cenario({ isAdmin: false });
    const { container } = render(<ManagementPanel />);
    expect(container).toBeEmptyDOMElement();
  });

  it('enquanto confere o papel, não renderiza', () => {
    cenario({ carregandoPapel: true, isAdmin: false });
    const { container } = render(<ManagementPanel />);
    expect(container).toBeEmptyDOMElement();
  });

  it('previsão sem histórico mostra explicação, não zeros', () => {
    render(<ManagementPanel />);
    expect(screen.getByText(/Ainda não há histórico de receita suficiente/)).toBeInTheDocument();
  });

  it('erro em um bloco mostra alerta com retentativa e não derruba os outros', () => {
    cenario({ gargalos: { data: undefined, isLoading: false, isError: true, refetch: vi.fn() } });
    render(<ManagementPanel />);
    expect(screen.getByRole('alert')).toHaveTextContent('Não foi possível carregar este bloco.');
    expect(screen.getByRole('button', { name: 'Tentar de novo' })).toBeInTheDocument();
    expect(screen.getByText('Vendedor 1')).toBeInTheDocument();
  });

  it('metas vazias mostram texto de vazio', () => {
    cenario({ metas: ok([]) });
    render(<ManagementPanel />);
    expect(screen.getByText('Nenhuma cota cadastrada para a equipe.')).toBeInTheDocument();
  });
});
