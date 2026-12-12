import React, { type PropsWithChildren } from 'react';
import { act, cleanup, renderHook } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { useRestoreEntity } from '@/hooks/useRestoreEntity';

const state = vi.hoisted(() => ({ rpc: vi.fn(), insert: vi.fn(), success: vi.fn(), error: vi.fn() }));
vi.mock('sonner', () => ({ toast: { success: state.success, error: state.error } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn() } }));
vi.mock('@/lib/externalData', () => ({ insertExternalData: state.insert }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: state.rpc, auth: { onAuthStateChange: vi.fn(), getSession: vi.fn() } },
}));

let cache: QueryClient;
const wrapper = ({ children }: PropsWithChildren) => <QueryClientProvider client={cache}>{children}</QueryClientProvider>;
beforeEach(() => {
  vi.clearAllMocks();
  cache = new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: Infinity } } });
});
afterEach(() => { cleanup(); cache.clear(); });

describe('Desfazer de empresa/contato restaura o soft delete em vez de reinserir', () => {
  it('empresa restaurada pela RPC não duplica o registro', async () => {
    state.rpc.mockResolvedValue({ data: { success: true }, error: null });
    const { result } = renderHook(useRestoreEntity, { wrapper });
    await act(async () => {
      expect(await result.current.restore('companies', { id: 'empresa-1' })).toBe(true);
    });
    expect(state.rpc).toHaveBeenCalledWith('restore_company', { p_company_id: 'empresa-1' });
    expect(state.insert).not.toHaveBeenCalled();
    expect(state.success).toHaveBeenCalledOnce();
  });

  it('contato restaurado limpa deleted_at pela RPC e invalida o detalhe', async () => {
    state.rpc.mockResolvedValue({ data: { success: true }, error: null });
    const invalidate = vi.spyOn(cache, 'invalidateQueries');
    const { result } = renderHook(useRestoreEntity, { wrapper });
    await act(async () => {
      expect(await result.current.restore('contacts', { id: 'contato-1', user_id: 'u1' }, [['contacts']])).toBe(true);
    });
    expect(state.rpc).toHaveBeenCalledWith('restore_contact', { p_contact_id: 'contato-1' });
    expect(state.insert).not.toHaveBeenCalled();
    const keys = invalidate.mock.calls.map(c => JSON.stringify((c[0] as { queryKey: unknown }).queryKey));
    expect(keys).toContain(JSON.stringify(['contact', 'u1', 'contato-1']));
  });

  it('RPC sem confirmação mantém o erro visível ao usuário', async () => {
    state.rpc.mockResolvedValue({ data: { success: false }, error: null });
    const { result } = renderHook(useRestoreEntity, { wrapper });
    await act(async () => {
      expect(await result.current.restore('companies', { id: 'empresa-1' })).toBe(false);
    });
    expect(state.success).not.toHaveBeenCalled();
    expect(state.error).toHaveBeenCalledOnce();
  });
});
