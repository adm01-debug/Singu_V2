import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { CompanyInteractionsTab } from './CompanyInteractionsTab';
import type { Tables } from '@/integrations/supabase/types';

vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'user-1', email: 'teste@singu.app' } }),
}));

vi.mock('@/components/forms/InteractionForm', () => ({
  InteractionForm: () => <div data-testid="form-interacao" />,
}));

vi.mock('@/pages/tarefas/CreateTaskDialog', () => ({
  CreateTaskDialog: ({ triggerLabel }: { triggerLabel?: string }) => (
    <button type="button">{triggerLabel}</button>
  ),
}));

const contato = {
  id: 'contato-1',
  first_name: 'Ana',
  last_name: 'Souza',
  company_id: 'empresa-1',
  role: 'contact',
} as unknown as Tables<'contacts'>;

function renderTab(props: Partial<React.ComponentProps<typeof CompanyInteractionsTab>> = {}) {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={queryClient}>
      <MemoryRouter>
        <CompanyInteractionsTab interactions={[]} contacts={[contato]} companyId="empresa-1" companyName="ACME" {...props} />
      </MemoryRouter>
    </QueryClientProvider>,
  );
}

describe('CompanyInteractionsTab — CTAs da aba de interações', () => {
  it('abre o formulário de interação já vinculado à empresa', async () => {
    renderTab();
    expect(screen.queryByTestId('form-interacao')).not.toBeInTheDocument();

    await userEvent.click(screen.getAllByRole('button', { name: /Registrar Interação/i })[0]);

    expect(await screen.findByTestId('form-interacao')).toBeInTheDocument();
  });

  it('oferece o CTA Criar tarefa e desabilita registrar quando a empresa não tem contato', () => {
    renderTab({ contacts: [] });

    expect(screen.getAllByRole('button', { name: 'Criar tarefa' }).length).toBeGreaterThan(0);
    screen.getAllByRole('button', { name: /Registrar Interação/i }).forEach((botao) => {
      expect(botao).toBeDisabled();
    });
  });
});
