import { describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { useBirthdayContacts } from '../useBirthdayContacts';

const rpc = vi.hoisted(() => vi.fn());
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: (...a: unknown[]) => rpc(...a) }));
vi.mock('@/lib/logger', () => ({ logger: { warn: vi.fn(), error: vi.fn() } }));

function wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

describe('useBirthdayContacts', () => {
  it('expõe a data só em `birthday` (vinda do campo data_nascimento do contrato da RPC)', async () => {
    rpc.mockResolvedValue({ data: [{ id: 'c1', nome: 'Ana', data_nascimento: '1980-05-10' }, { id: 'c2', nome: 'Sem data' }], error: null });
    const { result } = renderHook(() => useBirthdayContacts(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    const ana = result.current.data?.find(c => c.id === 'c1');
    expect(ana?.birthday).toBe('1980-05-10');
    expect(typeof ana?.days_until).toBe('number');
    expect(result.current.data?.find(c => c.id === 'c2')?.birthday).toBeUndefined();
    expect(rpc).toHaveBeenCalledWith('get_birthday_contacts', { p_days_ahead: 365 });
  });
});
