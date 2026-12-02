import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { ReactNode } from 'react';
import {
  STATUS_COMISSAO, formatarReal, useCommissionDashboard, useMyCommissions,
} from '../useCommissions';

/**
 * REV-002. Duas armadilhas reais do banco ficam travadas aqui:
 * 1. `get_commission_dashboard` chama `assert_self_user_id(p_user_id)` — mandar
 *    outro uid (ou nenhum) é 403/erro, então o argumento tem de ser o próprio.
 * 2. O retorno é jsonb: sem validar, uma chave que mudasse de nome viraria
 *    `undefined` somado na tela em vez de erro visível.
 */
const mocks = vi.hoisted(() => ({ rpc: vi.fn(), from: vi.fn() }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'vendedor-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { rpc: mocks.rpc, from: mocks.from } }));

const PAINEL = {
  pending: { count: 2, value: 750 },
  approved: { count: 0, value: 0 },
  paid_this_month: { count: 1, value: 300 },
  paid_total: { count: 3, value: 1050 },
};

let client: QueryClient;
const wrapper = ({ children }: { children: ReactNode }) => (
  <QueryClientProvider client={client}>{children}</QueryClientProvider>
);

beforeEach(() => {
  vi.clearAllMocks();
  client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
});

describe('Contrato do painel de comissões', () => {
  it('pede o painel com o próprio uid — outro uid a RPC recusa', async () => {
    mocks.rpc.mockResolvedValue({ data: PAINEL, error: null });
    const { result } = renderHook(() => useCommissionDashboard(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(mocks.rpc).toHaveBeenCalledWith('get_commission_dashboard', { p_user_id: 'vendedor-1' });
    expect(result.current.data).toEqual(PAINEL);
  });

  it('falha em vez de somar undefined quando o painel vem fora do contrato', async () => {
    mocks.rpc.mockResolvedValue({ data: { pending: { count: 2, value: 750 } }, error: null });
    const { result } = renderHook(() => useCommissionDashboard(), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect(result.current.data).toBeUndefined();
  });

  it('lê só as colunas que existem em commissions, mais recentes primeiro', async () => {
    const query = {
      select: vi.fn().mockReturnThis(),
      order: vi.fn().mockReturnThis(),
      limit: vi.fn().mockResolvedValue({ data: [], error: null }),
    };
    mocks.from.mockReturnValue(query);
    const { result } = renderHook(() => useMyCommissions(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(mocks.from).toHaveBeenCalledWith('commissions');
    const colunas = (query.select.mock.calls[0][0] as string).split(',').map(c => c.trim());
    expect(colunas).toEqual([
      'id', 'deal_id', 'deal_value', 'commission_pct', 'commission_value',
      'status', 'approved_at', 'paid_at', 'created_at',
    ]);
    expect(query.order).toHaveBeenCalledWith('created_at', { ascending: false });
    expect(query.limit).toHaveBeenCalledWith(200);
  });

  it('traduz as 4 situações que o CHECK do banco permite', () => {
    expect(Object.keys(STATUS_COMISSAO).sort()).toEqual(['approved', 'cancelled', 'paid', 'pending']);
    expect(Object.values(STATUS_COMISSAO).map(s => s.rotulo)).toEqual(
      ['Pendente', 'Aprovada', 'Paga', 'Cancelada'],
    );
  });

  it('formata valor em real', () => {
    // O Intl usa espaco estreito sem quebra entre "R$" e o numero.
    expect(formatarReal(750)).toMatch(/^R\$\s750,00$/);
  });
});
