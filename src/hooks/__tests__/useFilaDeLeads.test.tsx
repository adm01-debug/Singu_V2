import { beforeEach, describe, expect, it, vi } from 'vitest';
import { act, renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';

const mocks = vi.hoisted(() => ({ rpc: vi.fn(), ok: vi.fn(), erro: vi.fn(), papeis: [] as string[], nivel: 'aal1' }));
vi.mock('@/integrations/supabase/client', () => ({
  supabase: { rpc: mocks.rpc, auth: { mfa: { getAuthenticatorAssuranceLevel: () => Promise.resolve({ data: { currentLevel: mocks.nivel }, error: null }) } } },
}));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'u1' }, session: { access_token: 't' } }) }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));
vi.mock('sonner', () => ({ toast: { success: mocks.ok, error: mocks.erro } }));

import { linkDoPedido, paraEntrada, useAcaoDaFila, useGestorDeLeads } from '../useFilaDeLeads';

const envolver = () => {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  return ({ children }: { children: ReactNode }) => <QueryClientProvider client={client}>{children}</QueryClientProvider>;
};

beforeEach(() => {
  vi.clearAllMocks();
  mocks.papeis = [];
  mocks.rpc.mockImplementation((nome: string, args: { _role?: string }) => Promise.resolve(
    nome === 'has_role' ? { data: mocks.papeis.includes(args._role ?? ''), error: null } : { data: null, error: null },
  ));
});

describe('fila de leads', () => {
  it.each([
    ['manager', 'aal1', { gestor: true, faltaSegundoFator: false }],
    ['admin', 'aal2', { gestor: true, faltaSegundoFator: false }],
    ['admin', 'aal1', { gestor: false, faltaSegundoFator: true }],
    ['salesperson', 'aal2', { gestor: false, faltaSegundoFator: false }],
  ])('papel %s com %s', async (papel, nivel, esperado) => {
    mocks.papeis = [papel];
    mocks.nivel = nivel;
    const { result } = renderHook(() => useGestorDeLeads(), { wrapper: envolver() });
    await waitFor(() => expect(mocks.rpc).toHaveBeenCalled());
    await waitFor(() => expect(result.current).toEqual(esperado));
  });

  it('entrega pela função do banco e avisa quem recebeu', async () => {
    const { result } = renderHook(() => useAcaoDaFila('leads-lista'), { wrapper: envolver() });
    await act(async () => { result.current.mutate({ tipo: 'distribuir', leadId: 'l1', vendedor: { id: 'v1', nome: 'Vendedora Um' } }); });
    await waitFor(() => expect(mocks.ok).toHaveBeenCalledWith('Lead entregue a Vendedora Um.'));
    expect(mocks.rpc).toHaveBeenCalledWith('lead_distribuir', { p_lead_id: 'l1', p_vendedor: 'v1' });
  });

  it('a recusa do banco chega em português', async () => {
    mocks.rpc.mockResolvedValue({ data: null, error: { code: '22023', message: 'Este cliente já é de Fulana. Troca de vendedor é feita na carteira.' } });
    const { result } = renderHook(() => useAcaoDaFila('leads-lista'), { wrapper: envolver() });
    await act(async () => { result.current.mutate({ tipo: 'triar', leadId: 'l1', destino: 'fornecedor' }); });
    await waitFor(() => expect(mocks.erro).toHaveBeenCalledWith('Este cliente já é de Fulana. Troca de vendedor é feita na carteira.'));
    expect(mocks.ok).not.toHaveBeenCalled();
  });

  it('lead do Bitrix não tem entrada; o link do pedido só existe para o site', () => {
    expect(paraEntrada({ owner_id: 'v1' })).toBeNull();
    const site = paraEntrada({ owner_id: null, origem_sistema: 'site', lead_captado_id: 'a b' });
    const zapp = paraEntrada({ owner_id: null, origem_sistema: 'zapp', lead_captado_id: 'c1' });
    expect(site && linkDoPedido(site)).toMatch(/pedido=a%20b$/);
    expect(zapp && linkDoPedido(zapp)).toBeNull();
  });
});
