import type { ReactNode } from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { MemoryRouter } from 'react-router-dom';
import Insights from './Insights';

const api = vi.hoisted(() => ({ from: vi.fn(), invoke: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: api.from, functions: { invoke: api.invoke } },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'dono' } }) }));
vi.mock('@/hooks/useAccessibleToast', () => ({
  useAccessibleToast: () => ({ success: vi.fn(), error: vi.fn(), info: vi.fn() }),
}));
vi.mock('@/hooks/usePageTitle', () => ({ usePageTitle: () => undefined }));
vi.mock('@/components/seo/SEOHead', () => ({ SEOHead: () => null }));
vi.mock('@/components/layout/AppLayout', () => ({ AppLayout: ({ children }: { children: ReactNode }) => <>{children}</> }));
vi.mock('@/components/layout/Header', () => ({ Header: () => null }));
vi.mock('@/components/navigation/SmartBreadcrumbs', () => ({ SmartBreadcrumbs: () => null }));
vi.mock('@/components/triggers/PortfolioCompatibilityReport', () => ({ PortfolioCompatibilityReport: () => null }));
vi.mock('@/components/triggers/CompatibilityAlertsList', () => ({ CompatibilityAlertsList: () => null }));
vi.mock('@/components/carnegie', () => ({ CarnegieDashboard: () => <div data-testid="carnegie" />, CarnegieExtendedLibrary: () => null }));
vi.mock('./insights/InsightsContent', () => ({
  InsightsContent: ({ insights }: { insights: Array<{ title: string }> }) => (
    <div data-testid="lista">{insights.map((i) => i.title).join('|')}</div>
  ),
}));

/** Encadeia os métodos do query builder e resolve no fim com { data, error }. */
function tabela(linhas: unknown[]) {
  const resultado = Promise.resolve({ data: linhas, error: null });
  const chain: Record<string, unknown> = {};
  for (const metodo of ['select', 'eq', 'order', 'limit']) {
    chain[metodo] = vi.fn(() => chain);
  }
  chain.then = resultado.then.bind(resultado);
  return chain;
}

function renderizar(url = '/insights') {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <MemoryRouter initialEntries={[url]}>
      <QueryClientProvider client={client}>
        <Insights />
      </QueryClientProvider>
    </MemoryRouter>,
  );
}

describe('Tela de Insights: geração de IA só sob demanda', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    api.from.mockImplementation((tabelaNome: string) => {
      if (tabelaNome === 'insights') return tabela([{ id: 'i1', category: 'pattern', title: 'Insight salvo', description: null, action_suggestion: null, confidence: 80, actionable: true, contact_id: 'c1', source: 'generate-insights', created_at: '2026-12-01T00:00:00Z', expires_at: null, dismissed: false, user_id: 'dono' }]);
      return tabela([]);
    });
    api.invoke.mockResolvedValue({ data: { insights: [], traceId: 't', persisted: 0 }, error: null });
  });

  it('não chama generate-insights ao abrir a tela (antes queimava LLM por pageview)', async () => {
    renderizar();
    await waitFor(() => expect(screen.getByTestId('lista')).toHaveTextContent('Insight salvo'));
    expect(api.invoke).not.toHaveBeenCalled();
  });

  it('mostra os insights já persistidos sem gerar nada', async () => {
    renderizar();
    await waitFor(() => expect(screen.getByTestId('lista')).toHaveTextContent('Insight salvo'));
    expect(api.from).toHaveBeenCalledWith('insights');
  });

  it('chama generate-insights uma vez quando o usuário clica no botão', async () => {
    api.from.mockImplementation((tabelaNome: string) => {
      if (tabelaNome === 'insights') return tabela([]);
      if (tabelaNome === 'contacts') return tabela([{ id: 'c1', first_name: 'Ana', last_name: 'Silva' }]);
      return tabela([]);
    });
    renderizar();
    fireEvent.click(await screen.findByRole('button', { name: /Gerar Novos Insights/ }));
    await waitFor(() => expect(api.invoke).toHaveBeenCalledTimes(1));
    expect(api.invoke.mock.calls[0][0]).toBe('generate-insights');
  });

  it('abre a aba Carnegie pelo link ?tab=carnegie ("Ver Todos" do painel do contato)', async () => {
    renderizar('/insights?tab=carnegie');
    expect(await screen.findByTestId('carnegie')).toBeInTheDocument();
    expect(screen.queryByTestId('lista')).not.toBeInTheDocument();
  });

  it('sem ?tab abre a aba Insights IA', async () => {
    renderizar();
    expect(await screen.findByTestId('lista')).toBeInTheDocument();
    expect(screen.queryByTestId('carnegie')).not.toBeInTheDocument();
  });
});
