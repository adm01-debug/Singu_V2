import { describe, it, expect, vi, afterEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { PropsWithChildren } from 'react';
import { useActiveAlerts } from '@/hooks/useActiveAlerts';
import { usePendingFollowups } from '@/hooks/usePendingFollowups';
import { useDataHealthView } from '@/hooks/useDataHealthView';
import { queryExternalData } from '@/lib/externalData';

const session = vi.hoisted(() => ({ user: null as { id: string } | null }));
const tabelaConsultada = vi.hoisted(() => vi.fn());

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => session }));
vi.mock('@/lib/externalData', () => ({
  queryExternalData: vi.fn().mockResolvedValue({ data: [], error: null }),
}));
vi.mock('@/integrations/supabase/client', () => {
  const cadeia = () => {
    const elo: Record<string, (...args: unknown[]) => unknown> = {};
    for (const metodo of ['select', 'eq', 'or', 'order']) elo[metodo] = () => elo;
    elo.range = () => Promise.resolve({ data: [], error: null });
    return elo;
  };
  return {
    supabase: {
      from: (tabela: string) => {
        tabelaConsultada(tabela);
        return cadeia();
      },
    },
  };
});

afterEach(() => {
  session.user = null;
  vi.clearAllMocks();
});

function montarCache() {
  const cache = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  const wrapper = ({ children }: PropsWithChildren) => (
    <QueryClientProvider client={cache}>{children}</QueryClientProvider>
  );
  return { cache, wrapper };
}

function conferirIsolamento(cache: QueryClient) {
  expect(cache.getQueryCache().findAll().filter(query => query.queryKey.includes('conta-A'))).toHaveLength(1);
  expect(cache.getQueryCache().findAll().filter(query => query.queryKey.includes('conta-B'))).toHaveLength(1);
  cache.clear();
}

describe.each([
  ['pendências', usePendingFollowups],
  ['saúde dos dados', useDataHealthView],
])('cache de %s', (_label, useDashboardQuery) => {
  it('não consulta sem login e separa as consultas após troca de conta', async () => {
    const { cache, wrapper } = montarCache();
    const { rerender } = renderHook(() => useDashboardQuery(), { wrapper });

    expect(queryExternalData).not.toHaveBeenCalled();
    session.user = { id: 'conta-A' };
    rerender();
    await waitFor(() => expect(queryExternalData).toHaveBeenCalledTimes(1));

    session.user = { id: 'conta-B' };
    rerender();
    await waitFor(() => expect(queryExternalData).toHaveBeenCalledTimes(2));

    session.user = null;
    rerender();
    expect(queryExternalData).toHaveBeenCalledTimes(2);
    conferirIsolamento(cache);
  });
});

describe('cache de alertas', () => {
  it('não consulta sem login e separa as consultas após troca de conta', async () => {
    const { cache, wrapper } = montarCache();
    const { rerender } = renderHook(() => useActiveAlerts(), { wrapper });

    expect(tabelaConsultada).not.toHaveBeenCalled();
    session.user = { id: 'conta-A' };
    rerender();
    await waitFor(() => expect(tabelaConsultada).toHaveBeenCalledTimes(1));
    expect(tabelaConsultada).toHaveBeenCalledWith('alerts');

    session.user = { id: 'conta-B' };
    rerender();
    await waitFor(() => expect(tabelaConsultada).toHaveBeenCalledTimes(2));

    session.user = null;
    rerender();
    expect(tabelaConsultada).toHaveBeenCalledTimes(2);
    conferirIsolamento(cache);
  });
});
