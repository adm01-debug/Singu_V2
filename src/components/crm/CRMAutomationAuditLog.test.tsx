import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { CRMAutomationAuditLog } from './CRMAutomationAuditLog';

const insert = vi.fn().mockResolvedValue({ error: null });
let logs: unknown[] = [];

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (table: string) =>
      table === 'crm_automation_reprocess_queue'
        ? { insert }
        : { select: () => ({ order: () => ({ limit: async () => ({ data: logs, error: null }) }) }) },
  },
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));

const falha = {
  id: 'log-1',
  automation_name: 'score_recalculation_failed',
  status: 'failed',
  created_at: '2026-12-26T00:00:00Z',
  contact_id: 'c-1',
  contact: { first_name: 'Ana', last_name: 'Lima' },
  reprocessos: [],
};

function abrir() {
  render(
    <QueryClientProvider client={new QueryClient()}>
      <CRMAutomationAuditLog />
    </QueryClientProvider>,
  );
}

describe('CRMAutomationAuditLog', () => {
  beforeEach(() => insert.mockClear());

  it('enfileira só o id da execução que falhou', async () => {
    logs = [falha];
    abrir();
    fireEvent.click(await screen.findByLabelText('Visualizar'));
    fireEvent.click(await screen.findByRole('button', { name: /Reprocessar Evento/ }));
    await waitFor(() => expect(insert).toHaveBeenCalledWith([{ log_id: 'log-1' }]));
  });

  it('mostra o item na fila e não oferece enfileirar de novo', async () => {
    logs = [{ ...falha, reprocessos: [{ status: 'pending', last_error: null, created_at: '2026-12-26T00:01:00Z' }] }];
    abrir();
    expect(await screen.findByText('Na fila')).toBeInTheDocument();
    fireEvent.click(screen.getByLabelText('Visualizar'));
    expect(screen.queryByRole('button', { name: /Reprocessar Evento/ })).not.toBeInTheDocument();
  });
});
