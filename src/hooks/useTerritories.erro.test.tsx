import { createElement, type PropsWithChildren } from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { callExternalRpc } from '@/lib/externalData';
import { useTerritories } from './useTerritories';

/**
 * REV-007: quando `get_territories` falhava, o hook devolvia `[]` e a tela
 * mostrava "Nenhum território encontrado" — indistinguível de não ter nenhum
 * território cadastrado.
 */
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u-1' } }) }));
vi.mock('@/lib/externalData', () => ({ callExternalRpc: vi.fn() }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: {
    from: () => ({
      select: () => ({ eq: () => Promise.resolve({ data: [], error: null }) }),
    }),
  },
}));

const render = () => {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return renderHook(() => useTerritories(), {
    wrapper: ({ children }: PropsWithChildren) => createElement(QueryClientProvider, { client }, children),
  });
};

describe('useTerritories — falha de consulta', () => {
  beforeEach(() => { vi.clearAllMocks(); });

  it('expõe isError quando a RPC falha, em vez de devolver lista vazia', async () => {
    vi.mocked(callExternalRpc).mockResolvedValue({ data: null, error: new Error('permission denied') });

    const { result } = render();

    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.data).toBeUndefined();
  });

  it('entrega os territórios quando a RPC responde', async () => {
    vi.mocked(callExternalRpc).mockResolvedValue({
      data: [{ territory_id: 't-1', territory_name: 'Sudeste', state: 'SP' }],
      error: null,
    });

    const { result } = render();

    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toHaveLength(1);
  });
});
