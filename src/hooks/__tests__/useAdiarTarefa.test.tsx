import { describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { useAdiarTarefa } from '../useTasks';

const db = vi.hoisted(() => ({ from: vi.fn() }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: (...a: unknown[]) => db.from(...a),
    auth: { onAuthStateChange: () => ({ data: { subscription: { unsubscribe: () => {} } } }) },
  },
}));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { warn: vi.fn(), error: vi.fn() } }));

function wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

describe('useAdiarTarefa', () => {
  it('soma os dias na data de vencimento existente e grava em tasks', async () => {
    // Data no futuro para o calculo nao depender do dia em que o teste roda.
    vi.useFakeTimers({ toFake: ['Date'] });
    vi.setSystemTime(new Date(2026, 11, 1, 9, 0, 0));
    const update = vi.fn().mockResolvedValue({ error: null });
    db.from.mockImplementation(() => ({
      select: () => ({ eq: () => ({ maybeSingle: async () => ({ data: { id: 't1', due_date: '2026-12-20' }, error: null }) }) }),
      update: (...a: unknown[]) => { update(...a); return { eq: async () => ({ error: null }) }; },
    }));

    const { result } = renderHook(() => useAdiarTarefa(), { wrapper });
    result.current.mutate({ taskId: 't1', dias: 3 });

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(update).toHaveBeenCalledWith({ due_date: '2026-12-23' });
    vi.useRealTimers();
  });

  it('propaga a falha de leitura sem gravar data', async () => {
    const update = vi.fn();
    db.from.mockImplementation(() => ({
      select: () => ({ eq: () => ({ maybeSingle: async () => ({ data: null, error: { message: 'sem permissao' } }) }) }),
      update,
    }));

    const { result } = renderHook(() => useAdiarTarefa(), { wrapper });
    result.current.mutate({ taskId: 't1', dias: 1 });

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(update).not.toHaveBeenCalled();
  });
});
