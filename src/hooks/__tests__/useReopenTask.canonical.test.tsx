// VEND-023: o Desfazer de tarefa concluida chamava reopen_task pelo proxy externo,
// que nao lista a funcao, e caia num atalho que so trocava o status. Ela vive no
// banco do app, junto de snooze_reminder.
import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useReopenTask } from '../useTasks';

const mocks = vi.hoisted(() => ({ rpc: vi.fn(), externo: vi.fn(), supabaseRpc: vi.fn() }));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn() } }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: mocks.externo, queryExternalData: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.supabaseRpc } }));

const wrapper = ({ children }: { children: React.ReactNode }) => (
  <QueryClientProvider client={new QueryClient({ defaultOptions: { mutations: { retry: false } } })}>{children}</QueryClientProvider>
);

beforeEach(() => {
  vi.clearAllMocks();
  vi.stubGlobal('fetch', vi.fn());
});

describe('useReopenTask', () => {
  it('reabre pela funcao do banco do app, sem passar pelo proxy externo', async () => {
    mocks.supabaseRpc.mockResolvedValue({ data: true, error: null });
    const { result } = renderHook(() => useReopenTask(), { wrapper });

    await result.current.mutateAsync('tarefa-1');

    expect(mocks.supabaseRpc).toHaveBeenCalledWith('reopen_task', { p_task_id: 'tarefa-1' });
    expect(mocks.externo).not.toHaveBeenCalled();
    expect(fetch).not.toHaveBeenCalled();
  });

  it('propaga a recusa do banco em vez de trocar o status por conta propria', async () => {
    mocks.supabaseRpc.mockResolvedValue({ data: null, error: new Error('tarefa de outro usuario') });
    const { result } = renderHook(() => useReopenTask(), { wrapper });

    await expect(result.current.mutateAsync('tarefa-2')).rejects.toThrow('tarefa de outro usuario');
    expect(fetch).not.toHaveBeenCalled();
  });
});
