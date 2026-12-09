import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { roteador } from './stubSupabase';

const mocks = vi.hoisted(() => ({ from: vi.fn(), rpc: vi.fn(), toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'user-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from, rpc: mocks.rpc } }));
vi.mock('sonner', () => ({ toast: mocks.toast }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

import { useAcoesComerciais, useVendedorDaEmpresa } from '../useCompanyCommercialActions';

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('ações comerciais da empresa (comportamento)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.from.mockImplementation(roteador({}));
    mocks.rpc.mockResolvedValue({ data: { success: true }, error: null });
  });

  it('lê a situação comercial do vendedor', async () => {
    mocks.from.mockImplementation(roteador({
      customers: { data: { vendedor_id: 3, cliente_ativado: true, ja_comprou: false, valor_total_compras: 0, total_pedidos: 0 }, error: null },
    }));
    const { result } = renderHook(() => useVendedorDaEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.vendedor_id).toBe(3);
  });

  it('atribui vendedor e ativa/desativa cliente', async () => {
    const { result } = renderHook(() => useAcoesComerciais('c1'), { wrapper });
    await result.current.atribuir.mutateAsync(5);
    await result.current.ativar.mutateAsync(true);
    await result.current.ativar.mutateAsync(false);
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(['assign_salesperson', 'activate_customer', 'deactivate_customer']);
    expect(mocks.toast.success).toHaveBeenCalledWith('Cliente desativado.');
  });

  it('registra compra normalizando vírgula e número do pedido', async () => {
    const { result } = renderHook(() => useAcoesComerciais('c1'), { wrapper });
    await result.current.comprar.mutateAsync({ valor: '1500,50', pedido: ' 1234 ' });
    expect(mocks.rpc).toHaveBeenCalledWith('register_purchase', {
      p_company_id: 'c1', p_valor: 1500.5, p_pedido_numero: '1234',
    });
  });

  it('compra inválida é barrada antes da RPC', async () => {
    const { result } = renderHook(() => useAcoesComerciais('c1'), { wrapper });
    await expect(result.current.comprar.mutateAsync({ valor: '0', pedido: '' })).rejects.toThrow('maior que zero');
    await expect(result.current.comprar.mutateAsync({ valor: 'abc', pedido: '' })).rejects.toThrow('Informe o valor');
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('registra feedback com nota e sem nota', async () => {
    const { result } = renderHook(() => useAcoesComerciais('c1'), { wrapper });
    await result.current.feedback.mutateAsync({ nota: 5, texto: '', canal: 'whatsapp', categoria: '' });
    await result.current.feedback.mutateAsync({ nota: null, texto: 'Gostou do atendimento', canal: 'email', categoria: 'pós-venda' });
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(['log_customer_feedback', 'log_customer_feedback']);
    expect(mocks.rpc.mock.calls[1][1]).toMatchObject({ p_rating: undefined, p_category: 'pós-venda' });
  });

  it('feedback sem nota nem texto é barrado', async () => {
    const { result } = renderHook(() => useAcoesComerciais('c1'), { wrapper });
    await expect(result.current.feedback.mutateAsync({ nota: null, texto: ' ', canal: 'call', categoria: '' }))
      .rejects.toThrow(/Dê uma nota ou escreva o feedback/);
    await expect(result.current.feedback.mutateAsync({ nota: 9, texto: '', canal: 'call', categoria: '' }))
      .rejects.toThrow(/de 1 a 5/);
  });
});
