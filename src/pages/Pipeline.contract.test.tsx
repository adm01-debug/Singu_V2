import { describe, it, expect, vi, beforeEach, afterEach } from 'vitest';
import { render, screen, fireEvent, waitFor, cleanup } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { TooltipProvider } from '@/components/ui/tooltip';
import { callExternalRpc, updateExternalData } from '@/lib/externalData';
import type { PipelineDeal } from '@/hooks/usePipeline';
import Pipeline from './Pipeline';

const aberto: PipelineDeal = {
  id: '00000000-0000-0000-0000-0000000000a1', titulo: 'Negócio em negociação',
  valor: 1500, probabilidade: 70, pipeline_stage: 'negociacao', status: 'aberto',
  company_id: '00000000-0000-0000-0000-0000000000c1',
  created_at: '2026-01-01T12:00:00Z', closed_at: null,
};
const jaGanho: PipelineDeal = {
  ...aberto, id: '00000000-0000-0000-0000-0000000000a2', titulo: 'Negócio já ganho',
  pipeline_stage: 'fechamento', status: 'ganho', probabilidade: 100,
};

const deals: PipelineDeal[] = [aberto, jaGanho];

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'dono-pipeline' } }) }));
vi.mock('@/lib/externalData', () => ({
  callExternalRpc: vi.fn(), updateExternalData: vi.fn(), queryExternalData: vi.fn(),
}));
vi.mock('@/components/layout/AppLayout', () => ({
  AppLayout: ({ children }: { children: React.ReactNode }) => <div>{children}</div>,
}));
vi.mock('@/components/seo/SEOHead', () => ({ SEOHead: () => null }));
vi.mock('@/hooks/useDealSlipRisk', () => ({ useDealSlipRisk: () => ({ data: undefined }) }));
vi.mock('@/hooks/useDealForecastConfidence', () => ({ useDealForecastConfidence: () => ({ data: undefined }) }));
vi.mock('@/components/pipeline/ForecastConfidencePanel', () => ({ ForecastConfidencePanel: () => null }));
vi.mock('@/components/pipeline/DealDialog', () => ({ DealDialog: () => null }));
vi.mock('@/components/pipeline/DealRiskDrawer', () => ({ DealRiskDrawer: () => null }));
vi.mock('@/components/pipeline/DealDetailDrawer', () => ({ DealDetailDrawer: () => null }));
vi.mock('@/components/pipeline/DealRiskBadge', () => ({ DealRiskBadge: () => null }));
vi.mock('@/components/pipeline/DealConfidenceBadge', () => ({ DealConfidenceBadge: () => null }));
vi.mock('@/components/pipeline/NLPProbabilityBadge', () => ({ NLPProbabilityBadge: () => null }));
vi.mock('@/components/pipeline/PipelineFilterBar', () => ({ PipelineFilterBar: () => null }));
vi.mock('@/hooks/useWinLoss', () => ({
  useWinLossReasons: () => ({ data: [] }),
  useCompetitors: () => ({ data: [] }),
  useWinLossRecordByDeal: () => ({ data: null }),
  useUpsertWinLossRecord: () => ({ mutateAsync: vi.fn(), isPending: false }),
  useSeedReasons: () => ({ mutate: vi.fn(), isPending: false }),
}));
vi.mock('@/hooks/usePipeline', async () => {
  const real = await vi.importActual<typeof import('@/hooks/usePipeline')>('@/hooks/usePipeline');
  return {
    ...real,
    useDealsPipeline: () => ({ data: deals, isLoading: false, error: null }),
    useWeightedForecast: () => ({ data: undefined }),
    useStageVelocity: () => ({ data: undefined }),
    useStalledDeals: () => ({ data: undefined }),
    useVelocityMetrics: () => ({ data: undefined }),
  };
});

function renderPipeline() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  render(
    <QueryClientProvider client={client}>
      <TooltipProvider><Pipeline /></TooltipProvider>
    </QueryClientProvider>,
  );
  return client;
}

/** Solta o negócio na coluna cujo título é `coluna`. */
function arrastarPara(coluna: string, dealId: string) {
  const titulo = screen.getByRole('heading', { name: coluna });
  const alvo = titulo.closest('div.snap-center');
  if (!alvo) throw new Error(`coluna ${coluna} não encontrada`);
  fireEvent.drop(alvo, { dataTransfer: { getData: () => dealId } });
}

describe('Fechamento de negócio pelo Kanban do Pipeline', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    vi.mocked(updateExternalData).mockResolvedValue({ data: null, error: null });
    vi.mocked(callExternalRpc).mockResolvedValue({ data: null, error: null });
  });
  afterEach(cleanup);

  it('soltar em Ganho grava o fechamento e só então pede o motivo', async () => {
    renderPipeline();
    arrastarPara('Ganho', aberto.id);
    await waitFor(() => expect(updateExternalData).toHaveBeenCalled());
    const [tabela, id, payload] = vi.mocked(updateExternalData).mock.calls[0];
    expect(tabela).toBe('deals');
    expect(id).toBe(aberto.id);
    expect(payload).toMatchObject({ status: 'ganho', pipeline_stage: 'fechamento', probabilidade: 100 });
    expect(await screen.findByText('Registrar Win/Loss')).toBeTruthy();
  });

  it('soltar em Perdido grava a perda preservando o estágio e abre a captura', async () => {
    renderPipeline();
    arrastarPara('Perdido', aberto.id);
    await waitFor(() => expect(updateExternalData).toHaveBeenCalled());
    const payload = vi.mocked(updateExternalData).mock.calls[0][2];
    expect(payload).toMatchObject({ status: 'perdido', probabilidade: 0, pipeline_stage: 'negociacao' });
    expect(await screen.findByText('Registrar Win/Loss')).toBeTruthy();
  });

  it('não pede o motivo quando a gravação do fechamento falha', async () => {
    vi.mocked(updateExternalData).mockResolvedValue({ data: null, error: new Error('sem permissão') });
    renderPipeline();
    arrastarPara('Ganho', aberto.id);
    await waitFor(() => expect(updateExternalData).toHaveBeenCalled());
    await new Promise((r) => setTimeout(r, 0));
    expect(screen.queryByText('Registrar Win/Loss')).toBeNull();
  });

  it('arrastar entre colunas abertas continua usando o RPC de mover, sem fechar', async () => {
    renderPipeline();
    arrastarPara('Proposta', aberto.id);
    await waitFor(() => expect(callExternalRpc).toHaveBeenCalled());
    expect(vi.mocked(callExternalRpc).mock.calls[0][0]).toBe('move_deal_atomic');
    expect(updateExternalData).not.toHaveBeenCalled();
  });

  it('negócio já ganho aparece na coluna Ganho, não em Fechamento', () => {
    renderPipeline();
    const ganho = screen.getByRole('heading', { name: 'Ganho' }).closest('div.snap-center');
    expect(ganho?.textContent).toContain('Negócio já ganho');
    const fechamento = screen.getByRole('heading', { name: 'Fechamento' }).closest('div.snap-center');
    expect(fechamento?.textContent).not.toContain('Negócio já ganho');
  });

  it('arrastar um negócio já fechado para uma coluna aberta não grava nada', async () => {
    renderPipeline();
    arrastarPara('Proposta', jaGanho.id);
    await new Promise((r) => setTimeout(r, 0));
    expect(callExternalRpc).not.toHaveBeenCalled();
    expect(updateExternalData).not.toHaveBeenCalled();
  });
});
