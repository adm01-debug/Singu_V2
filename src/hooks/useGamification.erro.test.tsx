import { createElement, type PropsWithChildren } from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';
import {
  useUserGoals,
  useGoalsDashboard,
  useQuotaStatus,
  useLeaderboard,
  useUserBadges,
} from './useGamification';

/**
 * REV-006: os cinco hooks de metas devolviam `[]`/`null` quando a RPC falhava.
 * A tela então dizia "nenhuma meta ativa" para o que era erro de consulta — o
 * usuário não tinha como saber que o número estava errado em vez de vazio.
 */
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u-1' } }) }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: vi.fn() }));

const render = <T,>(hook: () => T) => {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return renderHook(hook, {
    wrapper: ({ children }: PropsWithChildren) => createElement(QueryClientProvider, { client }, children),
  });
};

describe('useGamification — falha de consulta não vira lista vazia', () => {
  beforeEach(() => { vi.clearAllMocks(); });

  it.each([
    ['useUserGoals', useUserGoals],
    ['useGoalsDashboard', useGoalsDashboard],
    ['useQuotaStatus', useQuotaStatus],
    ['useLeaderboard', useLeaderboard],
    ['useUserBadges', useUserBadges],
  ])('%s expõe isError quando a RPC falha', async (_nome, hook) => {
    vi.mocked(callExternalRpc).mockResolvedValue({ data: null, error: new Error('permission denied') });

    const { result } = render(() => (hook as () => { isError: boolean })());

    await waitFor(() => expect(result.current.isError).toBe(true));
  });

  it('segue entregando os dados quando a RPC responde', async () => {
    vi.mocked(callExternalRpc).mockResolvedValue({
      data: [{ id: 'g-1', title: 'Meta do mês', progress_pct: 40, status: 'active' }],
      error: null,
    });

    const { result } = render(() => useUserGoals());

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toHaveLength(1);
    expect(result.current.isError).toBe(false);
  });
});
