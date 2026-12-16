import type { PropsWithChildren } from 'react';
import { act, cleanup, renderHook } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { updateExternalData } from '@/lib/externalData';
import { toast } from 'sonner';
import { useRestoreEntity } from './useRestoreEntity';

const rpc = vi.fn();
vi.mock('@/lib/externalData', () => ({ insertExternalData: vi.fn(), updateExternalData: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: (...args: unknown[]) => rpc(...args) } }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn() } }));
let cache: QueryClient;
const wrapper = ({ children }: PropsWithChildren) => <QueryClientProvider client={cache}>{children}</QueryClientProvider>;
beforeEach(() => {
  vi.clearAllMocks();
  cache = new QueryClient();
  vi.mocked(updateExternalData).mockImplementation(async (table, id, updates) => ({
    data: { id, user_id: 'usuario-1', ...updates }, error: null,
  }));
  rpc.mockImplementation(async () => ({ data: { success: true }, error: null }));
});
afterEach(() => { cleanup(); cache.clear(); });

describe('restauração do snapshot', () => {
  it('contato excluído volta limpando deleted_at, sem perder o snapshot original', async () => {
    const snapshot = { id: 'contato-1', user_id: 'usuario-1', first_name: 'Ana', last_name: 'Silva', full_name: 'Ana Silva', version: 3 };
    const { result } = renderHook(() => useRestoreEntity(), { wrapper });
    await act(async () => { expect(await result.current.restore('contacts', snapshot)).toBe(true); });
    expect(updateExternalData).toHaveBeenCalledWith('contacts', 'contato-1', { deleted_at: null, deleted_by: null });
    expect(snapshot.full_name).toBe('Ana Silva');
    expect(toast.success).toHaveBeenCalledTimes(1);
    expect(toast.error).not.toHaveBeenCalled();
  });

  it('empresa volta pela RPC que devolve contatos e clientes em cascata', async () => {
    const snapshot = { id: 'empresa-1', user_id: 'usuario-1', name: 'Acme' };
    const { result } = renderHook(() => useRestoreEntity(), { wrapper });
    await act(async () => { expect(await result.current.restore('companies', snapshot)).toBe(true); });
    expect(rpc).toHaveBeenCalledWith('restore_company', { p_company_id: 'empresa-1' });
    expect(updateExternalData).not.toHaveBeenCalled();
  });

  it('empresa sem confirmação da RPC não é anunciada como restaurada', async () => {
    rpc.mockImplementation(async () => ({ data: { success: false }, error: null }));
    const { result } = renderHook(() => useRestoreEntity(), { wrapper });
    await act(async () => { expect(await result.current.restore('companies', { id: 'empresa-1' })).toBe(false); });
    expect(toast.error).toHaveBeenCalledTimes(1);
    expect(toast.success).not.toHaveBeenCalled();
  });
});
