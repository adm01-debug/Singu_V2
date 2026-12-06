import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { useSupportTickets } from '../useSupportTickets';

const mocks = vi.hoisted(() => ({ from: vi.fn(), success: vi.fn(), error: vi.fn() }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'usuario-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));
vi.mock('sonner', () => ({ toast: { success: mocks.success, error: mocks.error } }));

const insert = vi.fn();

function queryResult() {
  const response = Promise.resolve({ data: [], error: null });
  const query = {
    select: vi.fn(), eq: vi.fn(), order: vi.fn(), limit: vi.fn(),
    insert, then: response.then.bind(response),
  };
  for (const m of [query.select, query.eq, query.order, query.limit]) m.mockReturnValue(query);
  insert.mockResolvedValue({ error: null });
  return query;
}

let queryClient: QueryClient;
const wrapper = ({ children }: { children: React.ReactNode }) => (
  <QueryClientProvider client={queryClient}>{children}</QueryClientProvider>
);

beforeEach(() => {
  vi.resetAllMocks();
  queryClient = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  mocks.from.mockImplementation(() => queryResult());
});
afterEach(() => queryClient.clear());

async function criar(input: Record<string, unknown>) {
  const hook = renderHook(() => useSupportTickets(), { wrapper });
  await waitFor(() => expect(hook.result.current.isLoading).toBe(false));
  return new Promise<void>((resolve, reject) => {
    hook.result.current.create.mutate(input, { onSuccess: () => resolve(), onError: reject });
  });
}

describe('criacao de ticket de suporte', () => {
  // support_tickets.subject e NOT NULL sem default e sem trigger em producao;
  // a tela so preenche title, entao sem o espelho o INSERT falha com 23502.
  it('envia subject espelhando o title', async () => {
    await criar({ title: 'Problema no login', description: 'Nao consigo entrar', priority: 'high' });
    expect(insert).toHaveBeenCalledTimes(1);
    const payload = insert.mock.calls[0][0] as Record<string, unknown>;
    expect(payload.subject).toBe('Problema no login');
    expect(payload.title).toBe('Problema no login');
    expect(payload.user_id).toBe('usuario-1');
  });

  it('usa o title sem espaços nas duas colunas', async () => {
    await criar({ title: '  Fatura errada  ' });
    const payload = insert.mock.calls[0][0] as Record<string, unknown>;
    expect(payload.title).toBe('Fatura errada');
    expect(payload.subject).toBe('Fatura errada');
  });

  it('recusa ticket sem título em vez de gravar subject vazio', async () => {
    await expect(criar({ title: '   ', description: 'x' })).rejects.toThrow('Informe um título');
    expect(insert).not.toHaveBeenCalled();
  });
});
