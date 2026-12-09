import { describe, expect, it, vi, beforeEach } from 'vitest';
import { renderHook, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import type { ReactNode } from 'react';
import { roteador } from './stubSupabase';

const mocks = vi.hoisted(() => ({ from: vi.fn(), toast: { success: vi.fn(), error: vi.fn() } }));
vi.mock('@/hooks/useAuth', () => ({ useAuth: () => ({ user: { id: 'user-1' } }) }));
vi.mock('@/integrations/supabase/client', () => ({ supabase: { from: mocks.from } }));
vi.mock('sonner', () => ({ toast: mocks.toast }));
vi.mock('@/lib/logger', () => ({ logger: { error: vi.fn(), warn: vi.fn(), info: vi.fn() } }));

import {
  useTerritoryAssigneeCounts, useTerritoryAssignees, useTerritoryAssignmentActions, useTeamUsers,
} from '../useTerritoryAssignments';

function wrapper({ children }: { children: ReactNode }) {
  const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return <QueryClientProvider client={client}>{children}</QueryClientProvider>;
}

describe('responsáveis do território (comportamento)', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    mocks.from.mockImplementation(roteador({}));
  });

  it('junta os responsáveis com o nome do perfil e marca usuário removido', async () => {
    mocks.from.mockImplementation(roteador({
      territory_assignments: {
        data: [{ id: 'a1', user_id: 'u1' }, { id: 'a2', user_id: 'u2' }], error: null,
      },
      profiles: {
        data: [{ id: 'u1', full_name: 'Ana Souza', first_name: null, last_name: null, email: 'ana@promo.com' }], error: null,
      },
    }));
    const { result } = renderHook(() => useTerritoryAssignees('t1'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data?.map((a) => [a.id, a.name, a.email])).toEqual([
      ['a1', 'Ana Souza', 'ana@promo.com'],
      ['a2', 'Usuário removido', ''],
    ]);
  });

  it('território sem responsáveis não consulta perfis', async () => {
    mocks.from.mockImplementation(roteador({ territory_assignments: { data: [], error: null } }));
    const { result } = renderHook(() => useTerritoryAssignees('t2'), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([]);
    expect(mocks.from).toHaveBeenCalledTimes(1);
  });

  it('conta responsáveis por território', async () => {
    mocks.from.mockImplementation(roteador({
      territory_assignments: { data: [{ territory_id: 't1' }, { territory_id: 't1' }, { territory_id: 't2' }, { territory_id: null }], error: null },
    }));
    const { result } = renderHook(() => useTerritoryAssigneeCounts(), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual({ t1: 2, t2: 1 });
  });

  it('lista a equipe ativa com nome de exibição', async () => {
    mocks.from.mockImplementation(roteador({
      profiles: { data: [{ id: 'u1', full_name: null, first_name: 'Ana', last_name: 'Souza', email: 'ana@promo.com' }], error: null },
    }));
    const { result } = renderHook(() => useTeamUsers(true), { wrapper });
    await waitFor(() => expect(result.current.isSuccess).toBe(true));
    expect(result.current.data).toEqual([{ id: 'u1', name: 'Ana Souza', email: 'ana@promo.com' }]);
  });

  it('atribui e remove responsável', async () => {
    const { result } = renderHook(() => useTerritoryAssignmentActions('t1'), { wrapper });
    await result.current.assign.mutateAsync({ userId: 'u1', current: [] });
    await result.current.unassign.mutateAsync('a1');
    expect(mocks.toast.success).toHaveBeenCalledWith('Responsável adicionado');
    expect(mocks.toast.success).toHaveBeenCalledWith('Responsável removido');
  });

  it('não duplica responsável já atribuído', async () => {
    const { result } = renderHook(() => useTerritoryAssignmentActions('t1'), { wrapper });
    await expect(result.current.assign.mutateAsync({ userId: 'u1', current: [{ user_id: 'u1' } as never] }))
      .rejects.toThrow('Este usuário já é responsável pelo território.');
    expect(mocks.toast.error).toHaveBeenCalledWith('Este usuário já é responsável pelo território.');
  });
});
