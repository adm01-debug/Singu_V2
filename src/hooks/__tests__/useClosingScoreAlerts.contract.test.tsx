import type { ReactNode } from 'react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { useClosingScoreAlerts } from '@/hooks/useClosingScoreAlerts';

const mocks = vi.hoisted(() => ({ from: vi.fn() }));

vi.mock('@/integrations/supabase/client', () => ({
  supabase: { from: mocks.from },
}));
vi.mock('@/hooks/useAuth', () => ({
  useAuth: () => ({ user: { id: 'usuario-1' } }),
}));

function responder(rows: unknown[], error: unknown = null) {
  const fim = Promise.resolve({ data: rows, error });
  const limit = vi.fn(() => fim);
  const order = vi.fn(() => ({ limit }));
  const not = vi.fn(() => ({ order }));
  const select = vi.fn(() => ({ not }));
  mocks.from.mockReturnValue({ select });
  return { select, not, order, limit };
}

function envolver() {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return ({ children }: { children: ReactNode }) => (
    <QueryClientProvider client={client}>{children}</QueryClientProvider>
  );
}

const saudavel = {
  contact_id: 'contato-saudavel',
  contact_name: 'Contato Saudavel',
  closing_score: 72,
  previous_score: 70,
  score_change: 2,
  measured_at: '2026-12-10T10:00:00Z',
  priority: 3,
  action_alert: 'ACOMPANHAR: Manter relacionamento',
};

const emQueda = {
  contact_id: 'contato-em-queda',
  contact_name: 'Contato em Queda',
  closing_score: 18,
  previous_score: 28,
  score_change: -10,
  measured_at: '2026-12-12T10:00:00Z',
  priority: 4,
  action_alert: 'NUTRIR: Precisa engajamento',
};

beforeEach(() => {
  localStorage.clear();
  vi.clearAllMocks();
});

describe('useClosingScoreAlerts', () => {
  it('lê a view viva do histórico de score, não a tabela alerts', async () => {
    const consulta = responder([emQueda]);
    const { result } = renderHook(() => useClosingScoreAlerts(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.alerts).toHaveLength(1));

    expect(mocks.from).toHaveBeenCalledWith('vw_closing_score_alerts');
    expect(mocks.from).not.toHaveBeenCalledWith('alerts');
    expect(consulta.select).toHaveBeenCalled();
  });

  it('mostra apenas o contato que pede ação e ignora quem está saudável', async () => {
    responder([emQueda, saudavel]);
    const { result } = renderHook(() => useClosingScoreAlerts(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.alerts).toHaveLength(1));
    const [alerta] = result.current.alerts;
    expect(alerta.contact_id).toBe('contato-em-queda');
    expect(alerta.current_score).toBe(18);
    expect(alerta.previous_score).toBe(28);
    expect(alerta.change_type).toBe('dropped_to_very_low');
  });

  it('dispensar remove o alerta da lista e sobrevive ao recarregar', async () => {
    responder([emQueda]);
    const { result } = renderHook(() => useClosingScoreAlerts(), { wrapper: envolver() });

    await waitFor(() => expect(result.current.alerts).toHaveLength(1));

    act(() => result.current.dismissAlert('contato-em-queda'));
    await waitFor(() => expect(result.current.alerts).toHaveLength(0));
    expect(JSON.parse(localStorage.getItem('closing-score-alerts:dismissed:usuario-1') || '[]')).toEqual([
      'contato-em-queda',
    ]);
  });
});
