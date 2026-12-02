import { describe, it, expect, vi, afterEach } from 'vitest';
import { render, screen, cleanup, act } from '@testing-library/react';
import { TooltipProvider } from '@/components/ui/tooltip';
import { QuickAddButton } from '../QuickAddButton';

vi.mock('@/hooks/useContacts', () => ({ useContacts: () => ({ createContact: vi.fn() }) }));
vi.mock('@/hooks/useCompanies', () => ({ useCompanies: () => ({ createCompany: vi.fn() }) }));
vi.mock('@/hooks/useInteractions', () => ({ useInteractions: () => ({ createInteraction: vi.fn() }) }));
vi.mock('@/hooks/use-mobile', () => ({ useIsMobile: () => false }));
vi.mock('@/components/forms/ContactForm', () => ({ ContactForm: () => <div data-testid="form-contato" /> }));
vi.mock('@/components/forms/CompanyForm', () => ({ CompanyForm: () => <div data-testid="form-empresa" /> }));
vi.mock('@/components/forms/InteractionForm', () => ({ InteractionForm: () => <div data-testid="form-interacao" /> }));

const disparar = (evento: string) => act(() => {
  window.dispatchEvent(new CustomEvent(evento));
});

describe('Atalhos de criação rápida', () => {
  afterEach(cleanup);

  it.each([
    ['quick-add-contact', 'form-contato'],
    ['quick-add-company', 'form-empresa'],
    ['quick-add-interaction', 'form-interacao'],
  ])('%s abre o formulário correspondente', async (evento, testid) => {
    render(<TooltipProvider><QuickAddButton /></TooltipProvider>);
    expect(screen.queryByTestId(testid)).toBeNull();
    disparar(evento);
    expect(await screen.findByTestId(testid)).toBeTruthy();
  });

  it('não deixa ouvinte para trás ao desmontar', () => {
    const { unmount } = render(<TooltipProvider><QuickAddButton /></TooltipProvider>);
    const remover = vi.spyOn(window, 'removeEventListener');
    unmount();
    for (const evento of ['quick-add-contact', 'quick-add-company', 'quick-add-interaction']) {
      expect(remover).toHaveBeenCalledWith(evento, expect.any(Function));
    }
    remover.mockRestore();
  });
});
