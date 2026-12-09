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

import { useAcoesEmpresa, useEstadoEmpresa } from '../useCompanyQuickActions';
import type { AtividadeInput } from '../useCompanyQuickActions';

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

const atividade = (tipo: AtividadeInput['tipo']): AtividadeInput => ({
  tipo, vendedorId: 7, resumo: 'Cliente pediu proposta', data: '2026-12-21',
});

describe('ações rápidas da empresa (comportamento)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.from.mockImplementation(roteador({}));
    mocks.rpc.mockResolvedValue({ data: { success: true }, error: null });
  });

  it('lê tags e status da empresa', async () => {
    mocks.from.mockImplementation(roteador({
      companies: { data: { tags_array: ['vip'], status: 'ativo' }, error: null },
    }));
    const { result } = renderHook(() => useEstadoEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({ tags: ['vip'], status: 'ativo' });
  });

  it('empresa sem tags e sem status cai no padrão', async () => {
    mocks.from.mockImplementation(roteador({ companies: { data: null, error: null } }));
    const { result } = renderHook(() => useEstadoEmpresa('c1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({ tags: [], status: null });
  });

  it('registra ligação, e-mail, visita e agendamento nas RPCs certas', async () => {
    const { result } = renderHook(() => useAcoesEmpresa('c1'), { wrapper });
    for (const tipo of ['call', 'email', 'visit', 'schedule_visit'] as const) {
      await result.current.registrar.mutateAsync(atividade(tipo));
    }
    expect(mocks.rpc.mock.calls.map((c) => c[0])).toEqual([
      'register_call', 'register_email', 'register_visit', 'schedule_visit',
    ]);
    expect(mocks.toast.success).toHaveBeenCalledWith('Visita agendada.');
  });

  it('RPC recusada vira erro na atividade', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: { success: false, message: 'Você não é o responsável.' }, error: null });
    const { result } = renderHook(() => useAcoesEmpresa('c1'), { wrapper });
    await expect(result.current.registrar.mutateAsync(atividade('call'))).rejects.toThrow('Você não é o responsável.');
  });

  it('tag já existente ou sem permissão não é adicionada', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: null, error: null });
    const { result } = renderHook(() => useAcoesEmpresa('c1'), { wrapper });
    await expect(result.current.adicionarTag.mutateAsync('  VIP ')).rejects.toThrow(/já tem a tag/);
    expect(mocks.rpc).toHaveBeenCalledWith('bulk_add_tag', { p_company_ids: ['c1'], p_tag: 'vip' });
  });

  it('tag não removida sem ser responsável', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: null, error: null });
    const { result } = renderHook(() => useAcoesEmpresa('c1'), { wrapper });
    await expect(result.current.removerTag.mutateAsync('vip')).rejects.toThrow(/não é o responsável/);
  });

  it('status recusado pelo banco vira erro', async () => {
    mocks.rpc.mockResolvedValueOnce({ data: { success: false, message: 'Status inválido.' }, error: null });
    const { result } = renderHook(() => useAcoesEmpresa('c1'), { wrapper });
    await expect(result.current.mudarStatus.mutateAsync('suspenso')).rejects.toThrow('Status inválido.');
  });
});
