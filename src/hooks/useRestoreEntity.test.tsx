import type { PropsWithChildren } from 'react';
import { act, cleanup, renderHook } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { insertExternalData } from '@/lib/externalData';
import { toast } from 'sonner';
import { useRestoreEntity } from './useRestoreEntity';

vi.mock('@/lib/externalData', () => ({ insertExternalData: vi.fn() }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: vi.fn() } }));
let cache: QueryClient;
const wrapper = ({ children }: PropsWithChildren) => <QueryClientProvider client={cache}>{children}</QueryClientProvider>;
beforeEach(() => {
  vi.clearAllMocks();
  cache = new QueryClient();
  vi.mocked(insertExternalData).mockImplementation(async (_table, payload) => ({ data: payload, error: null }));
});
afterEach(() => { cleanup(); cache.clear(); });

describe('restauração do snapshot de uma tarefa', () => {
  it('reenvia o snapshot íntegro e não altera o objeto original', async () => {
    const snapshot = { id: 'tarefa-1', user_id: 'usuario-1', title: 'Ligar', status: 'pendente', version: 3 };
    const { result } = renderHook(() => useRestoreEntity(), { wrapper });
    await act(async () => { expect(await result.current.restore('tasks', snapshot)).toBe(true); });
    expect(insertExternalData).toHaveBeenCalledWith('tasks', snapshot);
    expect(snapshot.title).toBe('Ligar');
    expect(toast.success).toHaveBeenCalledTimes(1);
    expect(toast.error).not.toHaveBeenCalled();
  });
});
