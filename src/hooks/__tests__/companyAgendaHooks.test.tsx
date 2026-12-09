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

import { useAcoesAgenda, useAgendaEmpresa, useProdutosAtivos } from '../useCompanyAgenda';
import { ErroDeRegra } from '@/lib/erroDeRegra';

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('agenda da empresa (comportamento)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.rpc.mockResolvedValue({ data: { success: true }, error: null });
  });

  it('carrega visitas, follow-ups e negócios da empresa', async () => {
    mocks.from.mockImplementation(roteador({
      scheduled_visits: { data: [{ id: 'v1', visit_date: '2026-12-10' }], error: null },
      interactions: { data: [{ id: 'f1', data_followup: '2026-12-11' }], error: null },
      deals: { data: [{ id: 'd1', titulo: 'Negócio' }], error: null },
    }));
    const { result } = renderHook(() => useAgendaEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({
      visitas: [{ id: 'v1', visit_date: '2026-12-10' }],
      followups: [{ id: 'f1', data_followup: '2026-12-11' }],
      negocios: [{ id: 'd1', titulo: 'Negócio' }],
    });
  });

  it('propaga erro da primeira consulta da agenda', async () => {
    mocks.from.mockImplementation(roteador({
      scheduled_visits: { data: null, error: { message: 'sem permissão' } },
      interactions: { data: [], error: null },
      deals: { data: [], error: null },
    }));
    const { result } = renderHook(() => useAgendaEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isError).toBe(true));
    expect((result.current.error as Error).message).toBe('sem permissão');
  });

  it('produtos ativos só consulta quando habilitado', async () => {
    mocks.from.mockImplementation(roteador({ products: { data: [{ id: 'p1', name: 'Caneca' }], error: null } }));
    const desabilitado = renderHook(() => useProdutosAtivos(false), { wrapper });
    expect(desabilitado.result.current.fetchStatus).toBe('idle');
    const { result } = renderHook(() => useProdutosAtivos(true), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([{ id: 'p1', name: 'Caneca' }]);
  });

  it('conclui visita e reagenda visita/follow-up chamando as RPCs', async () => {
    mocks.from.mockImplementation(roteador({}));
    const { result } = renderHook(() => useAcoesAgenda('c1'), { wrapper });
    await result.current.concluirVisita.mutateAsync({ id: 'v1', notas: 'Cliente recebeu' });
    await result.current.reagendarVisita.mutateAsync({ id: 'v1', data: '2026-12-20', motivo: 'Cliente viajou' });
    await result.current.reagendarFollowup.mutateAsync({ id: 'f1', data: '2026-12-21' });
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual(['complete_visit', 'reschedule_visit', 'reschedule_followup']);
    expect(mocks.toast.success).toHaveBeenCalledTimes(3);
  });

  it('visita não encontrada e follow-up recusado viram erro de negócio', async () => {
    mocks.from.mockImplementation(roteador({}));
    mocks.rpc.mockResolvedValueOnce({ data: null, error: null });
    const { result } = renderHook(() => useAcoesAgenda('c1'), { wrapper });
    await expect(result.current.concluirVisita.mutateAsync({ id: 'v9', notas: '' })).rejects.toThrow('Visita não encontrada.');
    mocks.rpc.mockResolvedValueOnce({ data: { success: false, message: 'Follow-up não encontrado.' }, error: null });
    await expect(result.current.reagendarFollowup.mutateAsync({ id: 'f9', data: '2026-12-21' })).rejects.toThrow('Follow-up não encontrado.');
  });

  it('perda sem motivo e item inválido são barrados antes da RPC', async () => {
    mocks.from.mockImplementation(roteador({}));
    const { result } = renderHook(() => useAcoesAgenda('c1'), { wrapper });
    await expect(result.current.mudarNegocio.mutateAsync({ id: 'd1', status: 'perdido', motivo: ' ' }))
      .rejects.toBeInstanceOf(ErroDeRegra);
    await expect(result.current.adicionarItem.mutateAsync({
      dealId: 'd1', produtoId: '', item: { quantidade: '1', preco: '', desconto: '' },
    })).rejects.toBeInstanceOf(ErroDeRegra);
    expect(mocks.rpc).not.toHaveBeenCalled();
  });

  it('negócio inexistente ou sem responsável é rejeitado pelo banco', async () => {
    mocks.from.mockImplementation(roteador({}));
    mocks.rpc.mockResolvedValueOnce({ data: null, error: null });
    const { result } = renderHook(() => useAcoesAgenda('c1'), { wrapper });
    await expect(result.current.mudarNegocio.mutateAsync({ id: 'd1', status: 'ganho', motivo: '' }))
      .rejects.toThrow('Negócio não encontrado ou você não é o responsável.');
  });
});
