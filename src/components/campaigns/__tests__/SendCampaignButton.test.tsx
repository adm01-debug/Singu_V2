import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { FunctionsHttpError } from '@supabase/supabase-js';
import { SendCampaignButton } from '../SendCampaignButton';

const mocks = vi.hoisted(() => ({ invoke: vi.fn(), success: vi.fn(), error: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { functions: { invoke: mocks.invoke } } }));
vi.mock('sonner', () => ({ toast: { success: mocks.success, error: mocks.error } }));

function renderButton(status: 'draft' | 'sending' | 'sent', total = 3) {
  render(
    <QueryClientProvider client={new QueryClient()}>
      <SendCampaignButton campaign={{ id: 'c1', status, total_recipients: total }} />
    </QueryClientProvider>,
  );
}

beforeEach(() => vi.clearAllMocks());

describe('SendCampaignButton', () => {
  it('rascunho sem destinatários ou campanha enviada não oferece envio', () => {
    renderButton('draft', 0);
    renderButton('sent');
    expect(screen.queryByRole('button')).toBeNull();
  });

  it('rascunho só envia depois da confirmação', async () => {
    mocks.invoke.mockResolvedValue({ data: { sent: 2, failed: 0, suppressed: 1, pending: 0 }, error: null });
    const user = userEvent.setup();
    renderButton('draft');
    await user.click(screen.getByRole('button', { name: /Enviar agora/ }));
    expect(mocks.invoke).not.toHaveBeenCalled();
    await user.click(screen.getByRole('button', { name: 'Enviar' }));
    await waitFor(() => expect(mocks.success).toHaveBeenCalledWith('2 enviado(s), 1 bloqueado(s) por descadastro ou cadastro.'));
    expect(mocks.invoke).toHaveBeenCalledWith('send-email-campaign', { body: { campaignId: 'c1' } });
  });

  it('mostra o motivo devolvido pela edge quando o envio está desativado', async () => {
    const resposta = new Response(JSON.stringify({ error: 'O envio de campanhas está desativado' }), { status: 503 });
    mocks.invoke.mockResolvedValue({ data: null, error: new FunctionsHttpError(resposta) });
    const user = userEvent.setup();
    renderButton('sending');
    await user.click(screen.getByRole('button', { name: /Continuar envio/ }));
    await waitFor(() => expect(mocks.error).toHaveBeenCalledWith('Falha no envio: O envio de campanhas está desativado'));
    expect(mocks.success).not.toHaveBeenCalled();
  });
});
