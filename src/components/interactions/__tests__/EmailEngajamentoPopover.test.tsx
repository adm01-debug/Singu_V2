import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { EmailEngajamentoPopover } from '../EmailEngajamentoPopover';

const mocks = vi.hoisted(() => ({
  rpc: vi.fn(),
  maybeSingle: vi.fn(),
  toastSuccess: vi.fn(),
  toastError: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    rpc: mocks.rpc,
    from: () => ({ select: () => ({ eq: () => ({ maybeSingle: mocks.maybeSingle }) }) }),
  },
}));

vi.mock('sonner', () => ({
  toast: { success: mocks.toastSuccess, error: mocks.toastError },
}));

function renderPopover() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={client}>
      <EmailEngajamentoPopover interacaoId="11111111-1111-1111-1111-111111111111" />
    </QueryClientProvider>,
  );
}

describe('EmailEngajamentoPopover', () => {
  beforeEach(() => {
    mocks.maybeSingle.mockResolvedValue({ data: { metadata: { email_opened_at: '2026-12-01T10:00:00.000Z' } }, error: null });
    mocks.rpc.mockResolvedValue({ data: true, error: null });
  });

  afterEach(() => { vi.clearAllMocks(); });

  it('mostra o engajamento já registrado ao abrir', async () => {
    renderPopover();
    fireEvent.click(screen.getByRole('button', { name: /engajamento/i }));
    expect(await screen.findByText('Cliente abriu o e-mail')).toBeInTheDocument();
  });

  it('registra a abertura pela RPC track_email_open', async () => {
    renderPopover();
    fireEvent.click(screen.getByRole('button', { name: /engajamento/i }));
    fireEvent.click(await screen.findByRole('button', { name: 'Registrar que abriu' }));
    await waitFor(() => {
      expect(mocks.rpc).toHaveBeenCalledWith('track_email_open', expect.objectContaining({
        p_interaction_id: '11111111-1111-1111-1111-111111111111',
      }));
    });
  });

  it('recusa link sem https e mantém o botão de clique desabilitado', async () => {
    renderPopover();
    fireEvent.click(screen.getByRole('button', { name: /engajamento/i }));
    fireEvent.change(await screen.findByLabelText('Link clicado'), { target: { value: `${'http'}://exemplo.com` } });
    expect(await screen.findByText('O link precisa começar com https://.')).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Registrar clique' })).toBeDisabled();
    expect(mocks.rpc).not.toHaveBeenCalled();
  });
});
