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

function contatoCom(whatsapp: string) {
  return normalizeExternalContact({
    id: 'contato-1', user_id: 'usuario-1', version: 1,
    first_name: 'Ana', last_name: 'Silva', relationship_stage: 'unknown', whatsapp,
  });
}

function Header({ whatsapp }: { whatsapp: string }) {
  return (
    <TooltipProvider>
      <ContactDetailHeader contact={contatoCom(whatsapp)} company={null} interactionCount={0} />
    </TooltipProvider>
  );
}

afterEach(cleanup);

describe('WhatsApp da ficha abre o Zapp, nao o WhatsApp pessoal de quem clicou', () => {
  it('aponta para a caixa de entrada do Zapp com a origem e o contato', () => {
    render(<Header whatsapp="(11) 98888-7777" />);
    const link = screen.getByText('(11) 98888-7777').closest('a');
    expect(link).not.toBeNull();
    expect(link).toHaveAttribute(
      'href',
      'https://app.zappweb.app.br/?view=inbox&telefone=5511988887777&origem=singu&ref=contato-1',
    );
    expect(link).toHaveAttribute('target', '_blank');
  });

  it('nao oferece link quando o WhatsApp cadastrado esta incompleto', () => {
    const { container } = render(<Header whatsapp="1234" />);
    // O numero segue visivel na ficha, mas sem link: cair no wa.me abriria o
    // WhatsApp pessoal de quem clicou, que e justamente o que saiu.
    expect(container).toHaveTextContent('1234');
    expect(container.querySelector('a[href*="zappweb"]')).toBeNull();
    expect(container.querySelector('a[href*="wa.me"]')).toBeNull();
  });
});
