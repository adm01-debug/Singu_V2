import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { ClosingScoreCard } from './ClosingScoreCard';

const mocks = vi.hoisted(() => ({
  rpc: vi.fn(),
  queryExternalData: vi.fn(),
  success: vi.fn(),
  error: vi.fn(),
}));

vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc } }));
vi.mock('@/lib/externalData', () => ({ queryExternalData: mocks.queryExternalData }));
vi.mock('sonner', () => ({ toast: { success: mocks.success, error: mocks.error } }));

let queryClient: QueryClient;
const wrapper = ({ children }: { children: React.ReactNode }) => (
  <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
);

beforeEach(() => {
  vi.resetAllMocks();
  queryClient = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  mocks.queryExternalData.mockResolvedValue({ data: [], error: null });
  mocks.rpc.mockResolvedValue({
    data: [{ contact_id: 'contato-1', score: 72, temperature: 'WARM 🌡️', recommended_action: 'Intensificar relacionamento', components: {} }],
    error: null,
  });
});
afterEach(() => queryClient.clear());

describe('ClosingScoreCard', () => {
  // vw_closing_score_ranking le relationship_score_history, e a unica rotina que
  // grava lá é calculate_closing_score. Sem acao do usuario o card fica vazio.
  it('nao chama calculate_closing_score ao renderizar', async () => {
    render(<ClosingScoreCard contactId="contato-1" />, { wrapper });
    await waitFor(() => expect(screen.getByRole('button')).toBeTruthy());
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('oferece calcular quando o contato ainda nao tem score', async () => {
    render(<ClosingScoreCard contactId="contato-1" />, { wrapper });
    await waitFor(() => expect(screen.getByText(/ainda não tem score/i)).toBeTruthy());
    expect(screen.getByRole('button', { name: /calcular score/i })).toBeTruthy();
  });

  it('chama a RPC com o contato e mostra o score retornado', async () => {
    render(<ClosingScoreCard contactId="contato-1" />, { wrapper });
    const botao = await screen.findByRole('button', { name: /calcular score/i });
    await userEvent.click(botao);
    await waitFor(() => expect(mocks.rpc).toHaveBeenCalledWith('calculate_closing_score', { p_contact_id: 'contato-1' }));
    await waitFor(() => expect(mocks.success).toHaveBeenCalled());
    expect(String(mocks.success.mock.calls[0][0])).toContain('72');
  });

  it('mostra Recalcular quando ja existe score na view', async () => {
    mocks.queryExternalData.mockResolvedValue({
      data: [{ contact_id: 'contato-1', contact_name: 'Ana', closing_score: 81, ranking_geral: 2, interactions_30d: 4 }],
      error: null,
    });
    render(<ClosingScoreCard contactId="contato-1" />, { wrapper });
    expect(await screen.findByRole('button', { name: /recalcular score/i })).toBeTruthy();
    expect(screen.getByText('81')).toBeTruthy();
  });

  it('avisa o usuario quando a RPC falha', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: new Error('permission denied') });
    render(<ClosingScoreCard contactId="contato-1" />, { wrapper });
    await userEvent.click(await screen.findByRole('button', { name: /calcular score/i }));
    await waitFor(() => expect(mocks.error).toHaveBeenCalled());
    expect(mocks.success).not.toHaveBeenCalled();
  });
});
