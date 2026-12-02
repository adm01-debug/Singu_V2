import { describe, expect, it, vi } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { montarFontes, useRapportSources } from './useRapportSources';

const limit = vi.hoisted(() => vi.fn());
const eq = vi.hoisted(() => vi.fn());
const select = vi.hoisted(() => vi.fn());
const from = vi.hoisted(() => vi.fn());

vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'dono' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from } }));

function montarCadeia() {
  const cadeia = { select, eq, limit };
  from.mockReturnValue(cadeia);
  select.mockReturnValue(cadeia);
  eq.mockReturnValue(cadeia);
  return cadeia;
}

const envolver = (client: QueryClient) => ({ children }: { children: ReactNode }) => (
  <QueryClientProvider client={client}>{children}</QueryClientProvider>
);

describe('Fontes das sugestões aprovadas de rapport', () => {
  it('agrupa valor -> fonte por tipo de sugestão', () => {
    const fontes = montarFontes([
      { type: 'hobby', value: 'Corrida', source: 'whatsapp' },
      { type: 'interest', value: 'Vinhos', source: 'linkedin' },
      { type: 'hobby', value: 'Xadrez', source: 'call' },
    ]);
    expect(fontes).toEqual({
      hobby: { Corrida: 'whatsapp', Xadrez: 'call' },
      interest: { Vinhos: 'linkedin' },
    });
  });

  it('ignora linha sem tipo, sem valor ou sem fonte em vez de criar chave vazia', () => {
    expect(montarFontes([
      { type: null, value: 'Corrida', source: 'whatsapp' },
      { type: 'hobby', value: null, source: 'whatsapp' },
      { type: 'hobby', value: 'Xadrez', source: null },
    ])).toEqual({});
  });

  it('lê só as sugestões aprovadas do contato e do dono', async () => {
    montarCadeia();
    limit.mockResolvedValue({ data: [{ type: 'hobby', value: 'Corrida', source: 'instagram' }], error: null });
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const { result } = renderHook(() => useRapportSources('contato-1'), { wrapper: envolver(client) });
    await waitFor(() => expect(result.current.data).toEqual({ hobby: { Corrida: 'instagram' } }));
    expect(from).toHaveBeenCalledWith('suggested_rapport_intel');
    expect(select).toHaveBeenCalledWith('type, value, source');
    expect(eq).toHaveBeenCalledWith('contact_id', 'contato-1');
    expect(eq).toHaveBeenCalledWith('user_id', 'dono');
    expect(eq).toHaveBeenCalledWith('status', 'approved');
    client.clear();
  });

  it('não consulta sem contato', () => {
    from.mockClear();
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    renderHook(() => useRapportSources(undefined), { wrapper: envolver(client) });
    expect(from).not.toHaveBeenCalled();
    client.clear();
  });

  it('propaga erro da consulta em vez de devolver fontes vazias', async () => {
    montarCadeia();
    const error = new Error('banco indisponível');
    limit.mockResolvedValue({ data: null, error });
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const { result } = renderHook(() => useRapportSources('contato-2'), { wrapper: envolver(client) });
    await waitFor(() => expect(result.current.error).toBe(error));
    expect(result.current.data).toBeUndefined();
    client.clear();
  });
});
