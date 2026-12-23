import { describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { useProfitabilityByContact } from '../useBIAdvanced';

const from = vi.hoisted(() => vi.fn());
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: (...a: unknown[]) => from(...a) } }));

function wrapper({ children }: { children: ReactNode }) {
  return <QueryClientProvider client={new QueryClient()}>{children}</QueryClientProvider>;
}

// Tabelas falsas no formato do PostgREST: `.select()` devolve `{ data, error }` e
// `.eq()/.not()/.limit()` seguem a mesma cadeia.
function fakeTable(rows: unknown[]) {
  return {
    select: () => fakeTable(rows),
    eq: () => fakeTable(rows),
    not: () => fakeTable(rows),
    limit: async () => ({ data: rows, error: null }),
  };
}

describe('useProfitabilityByContact', () => {
  it('preenche negócios e valor do contato a partir de public.deals', async () => {
    from.mockImplementation((table: string) => {
      if (table === 'contacts') return fakeTable([{ id: 'c1', first_name: 'Ana', last_name: 'Lima', relationship_score: 80, sentiment: null }]);
      if (table === 'interactions') return fakeTable([{ contact_id: 'c1', type: 'email', sentiment: 'positive' }]);
      if (table === 'deals') return fakeTable([
        { contact_id: 'c1', valor: 1500.5, status: 'ganho' },
        { contact_id: 'c1', valor: 500, status: 'proposta' },
        { contact_id: null, valor: 999, status: 'aberto' },
      ]);
      throw new Error(`tabela inesperada: ${table}`);
    });

    const { result } = renderHook(() => useProfitabilityByContact(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));

    const item = result.current.data?.find(i => i.id === 'c1');
    expect(item?.deals_count).toBe(2);
    expect(item?.total_value).toBe(2000.5);
  });
});
