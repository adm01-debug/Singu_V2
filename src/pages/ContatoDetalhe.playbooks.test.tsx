import type { ReactNode } from 'react';
import { cleanup, render, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router-dom';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { Contact } from '@/hooks/useContactDetail';
import { normalizeExternalContact } from '@/hooks/useContacts';
import ContatoDetalhe from './ContatoDetalhe';

const state = vi.hoisted(() => ({
  contact: null as Contact | null,
  company: null,
  interactions: [], insights: [], alerts: [],
  loading: false,
  error: null as string | null,
  refetch: vi.fn(), trackView: vi.fn(),
}));

vi.mock('@/hooks/useContactDetail', () => ({ useContactDetail: () => state }));
vi.mock('@/hooks/useRecentlyViewed', () => ({ useRecentlyViewed: () => ({ trackView: state.trackView }) }));
vi.mock('@/hooks/useLuxIntelligence', () => ({ useLuxIntelligence: () => ({ records: [], latestRecord: null }) }));
vi.mock('@/hooks/useProactiveIntelligence', () => ({ useProactiveIntelligence: () => ({}) }));
vi.mock('@/components/layout/AppLayout', () => ({ AppLayout: ({ children }: { children: ReactNode }) => children }));
vi.mock('@/components/seo/SEOHead', () => ({ SEOHead: () => null }));
vi.mock('@/components/navigation/PageHeader', () => ({
  PageHeader: ({ actions }: { actions?: ReactNode }) => <div>{actions}</div>,
}));
vi.mock('@/components/playbooks/PlaybookSuggestionDrawer', () => ({
  PlaybookSuggestionDrawer: ({ context }: { context: { contact_id?: string } }) => (
    <div data-testid="drawer-playbooks">{context.contact_id}</div>
  ),
}));
vi.mock('@/components/contact-detail', () => ({
  ContactDetailHeader: ({ contact }: { contact: Contact }) => <h1>{contact.first_name} {contact.last_name}</h1>,
  ContactOverviewTab: () => <p>Resumo preservado</p>,
  ContactInteractionsTab: () => null, ContactBehavioralTab: () => null,
  ContactIntelligenceTab: () => null, ContactCommercialTab: () => null,
  ContactDataTab: () => <p>Dados preservados</p>, LifeEventsTab: () => null,
  ContactTasksPanel: () => null, ContactNotesPanel: () => null, NeuroPnlSessionsPanel: () => null, InteractionSummariesPanel: () => null,
}));
vi.mock('@/components/ai/AIEmailComposerTrigger', () => ({ AIEmailComposerTrigger: () => null }));
vi.mock('@/components/enrichment/ValidateAllButton', () => ({ ValidateAllButton: () => null }));
vi.mock('@/components/lux/LuxButton', () => ({ LuxButton: () => null }));
vi.mock('@/components/lux/LuxIntelligencePanel', () => ({ LuxIntelligencePanel: () => null }));
vi.mock('@/components/proactive-intelligence/ProactiveIntelligencePanel', () => ({ ProactiveIntelligencePanel: () => null }));
vi.mock('@/components/crm/NextBestAction', () => ({ NextBestAction: () => null }));
vi.mock('@/components/crm/EscalationAutomation', () => ({ EscalationAutomation: () => null }));
vi.mock('@/components/contact-detail/SocialMediaIntelligenceCard', () => ({ SocialMediaIntelligenceCard: () => null }));
vi.mock('@/components/contact-detail/RelationshipTimeline', () => ({ RelationshipTimeline: () => null }));
vi.mock('@/components/contacts/BehavioralInsightsCard', () => ({ BehavioralInsightsCard: () => null }));
vi.mock('@/components/contact-detail/ContactTimelineWidget', () => ({ default: () => null }));
vi.mock('@/components/contact-detail/MeetingMode', () => ({ MeetingMode: () => null }));
vi.mock('@/components/enrichment/PeopleIntelTimeline', () => ({ PeopleIntelTimeline: () => null }));
vi.mock('@/components/custom-fields/CustomFieldsDisplay', () => ({ CustomFieldsDisplay: () => null }));
vi.mock('@/components/documents/DocumentsPanel', () => ({ DocumentsPanel: () => null }));
vi.mock('@/components/atividades/TrilhaAtividadesCard', () => ({ TrilhaAtividadesCard: () => null }));

import userEvent from '@testing-library/user-event';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';

function Page() {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return (
    <QueryClientProvider client={queryClient}>
      <MemoryRouter initialEntries={['/contatos/contato-1']}>
        <Routes>
          <Route path="/contatos/:id" element={<ContatoDetalhe />} />
        </Routes>
      </MemoryRouter>
    </QueryClientProvider>
  );
}

beforeEach(() => {
  state.contact = normalizeExternalContact({ id: 'contato-1', user_id: 'usuario-1', version: 1, first_name: 'Ana', last_name: 'Silva' });
  state.error = null;
  state.loading = false;
  vi.clearAllMocks();
});
afterEach(cleanup);

describe('ContatoDetalhe — playbooks na ficha', () => {
  it('abre as sugestoes de playbook com o contato da ficha', async () => {
    render(<Page />);
    await screen.findByRole('heading', { name: 'Ana Silva' });
    expect(screen.queryByTestId('drawer-playbooks')).not.toBeInTheDocument();

    await userEvent.click(screen.getByRole('button', { name: /Playbooks/i }));

    const gaveta = await screen.findByTestId('drawer-playbooks');
    expect(gaveta).toHaveTextContent('contato-1');
  });
});
