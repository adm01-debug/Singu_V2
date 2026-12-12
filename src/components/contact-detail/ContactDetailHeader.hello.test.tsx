import { cleanup, render, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { normalizeExternalContact } from '@/hooks/useContacts';
import { TooltipProvider } from '@/components/ui/tooltip';
import { ContactDetailHeader } from './ContactDetailHeader';

vi.mock('@/hooks/useContacts', async importOriginal => ({
  ...await importOriginal<typeof import('@/hooks/useContacts')>(),
  useContacts: () => ({ updateContact: vi.fn() }),
}));
vi.mock('@/hooks/useContactRelationalData', () => ({ useContactRelationalData: () => ({ data: null }) }));
vi.mock('@/hooks/useContactView360', () => ({ useContactView360: () => ({ data: null }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('./DuplicateManagementPanel', () => ({ DuplicateManagementPanel: () => null }));
vi.mock('./SoftDeletePanel', () => ({ SoftDeletePanel: () => null }));
vi.mock('./NextBestActionCard', () => ({ NextBestActionCard: () => null }));
vi.mock('@/components/carteira/CarteiraSeloBadges', () => ({ CarteiraSeloBadges: () => null }));
vi.mock('@/components/ui/relationship-stage', () => ({
  RelationshipStageBadge: () => null,
  RelationshipFunnel: () => null,
}));

function contatoCom(phone: string) {
  return normalizeExternalContact({
    id: 'contato-1', user_id: 'usuario-1', version: 1,
    first_name: 'Ana', last_name: 'Silva', relationship_stage: 'unknown', phone,
  });
}

function Header({ phone }: { phone: string }) {
  return (
    <TooltipProvider>
      <ContactDetailHeader contact={contatoCom(phone)} company={null} interactionCount={0} />
    </TooltipProvider>
  );
}

afterEach(cleanup);

describe('telefone da ficha abre a central (Hello), nao o discador do aparelho', () => {
  it('aponta para o softphone do Hello com a origem, o contato e o nome', () => {
    render(<Header phone="(11) 98888-7777" />);
    const link = screen.getByText('(11) 98888-7777').closest('a');
    expect(link).not.toBeNull();
    expect(link).toHaveAttribute(
      'href',
      'https://hello-v3.vercel.app/calls?tel=5511988887777&origem=singu&ref=contato-1&nome=Ana+Silva',
    );
    expect(link).toHaveAttribute('target', '_blank');
  });

  it('nao oferece link quando o telefone cadastrado esta incompleto', () => {
    const { container } = render(<Header phone="1234" />);
    // O numero segue visivel na ficha, mas sem link: nao da para ligar pela
    // central, e cair no discador do aparelho e justamente o que saiu.
    expect(container).toHaveTextContent('1234');
    expect(container.querySelector('a[href*="hello-v3"]')).toBeNull();
    expect(container.querySelector('a[href^="tel:"]')).toBeNull();
  });
});
