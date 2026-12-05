import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { act, renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { useApplyFoundEmail } from '../useApplyFoundEmail';

const mocks = vi.hoisted(() => ({ insert: vi.fn(), query: vi.fn() }));

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('sonner', () => ({ toast: { success: vi.fn(), error: vi.fn(), warning: vi.fn() } }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn(), debug: vi.fn() } }));
vi.mock('@/lib/errorMessages', () => ({ parseApiError: (e: Error) => e.message }));
vi.mock('@/lib/externalData', () => ({
  queryExternalData: (...args: unknown[]) => mocks.query(...args),
  insertExternalData: (...args: unknown[]) => mocks.insert(...args),
}));

function wrapper({ children }: { children: React.ReactNode }) {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return <QueryClientProvider client={qc}>{children}</QueryClientProvider>;
}

describe('useApplyFoundEmail', () => {
  beforeEach(() => vi.clearAllMocks());

  it('grava o email como nao verificado, mesmo com score alto', async () => {
    mocks.query.mockResolvedValue({ data: [], error: null });
    mocks.insert.mockResolvedValue({ data: null, error: null });

    const { result } = renderHook(() => useApplyFoundEmail(), { wrapper });
    await act(async () => {
      await result.current.mutateAsync({ contactId: 'c1', email: 'a@empresa.com', score: 95 });
    });

    const contatoCall = mocks.insert.mock.calls.find((c) => c[0] === 'contact_emails');
    expect(contatoCall).toBeTruthy();
    expect((contatoCall?.[1] as Record<string, unknown>).is_verified).toBe(false);
  });

  it('enfileira a validacao do endereco encontrado', async () => {
    mocks.query.mockResolvedValue({ data: [], error: null });
    mocks.insert.mockResolvedValue({ data: null, error: null });

    const { result } = renderHook(() => useApplyFoundEmail(), { wrapper });
    await act(async () => {
      const res = await result.current.mutateAsync({ contactId: 'c1', email: 'b@empresa.com' });
      expect(res.queued).toBe(true);
    });

    const filaCall = mocks.insert.mock.calls.find((c) => c[0] === 'validation_queue');
    expect(filaCall?.[1]).toMatchObject({
      user_id: 'usuario-1', contact_id: 'c1', kind: 'email', value: 'b@empresa.com', status: 'pending',
    });
  });

  it('mantem o email aplicado quando a fila falha', async () => {
    mocks.query.mockResolvedValue({ data: [], error: null });
    mocks.insert.mockImplementation(async (table: string) =>
      table === 'validation_queue'
        ? { data: null, error: new Error('fila fora do ar') }
        : { data: null, error: null });

    const { result } = renderHook(() => useApplyFoundEmail(), { wrapper });
    await act(async () => {
      const res = await result.current.mutateAsync({ contactId: 'c1', email: 'c@empresa.com' });
      expect(res.queued).toBe(false);
      expect(res.email).toBe('c@empresa.com');
    });
  });
});
