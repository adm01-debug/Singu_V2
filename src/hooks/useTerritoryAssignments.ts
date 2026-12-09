import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';

export interface TerritoryAssignee {
  id: string;
  territory_id: string | null;
  user_id: string;
  assigned_at: string | null;
  name: string;
  email: string;
}

export interface TeamUser { id: string; name: string; email: string }

const displayName = (p: { full_name: string | null; first_name: string | null; last_name: string | null; email: string }) =>
  p.full_name?.trim() || `${p.first_name ?? ''} ${p.last_name ?? ''}`.trim() || p.email;

/** Regra: um usuário não pode ser atribuído duas vezes ao mesmo território. */
export function alreadyAssigned(assignees: Pick<TerritoryAssignee, 'user_id'>[], userId: string): boolean {
  return assignees.some((a) => a.user_id === userId);
}

export function useTerritoryAssignees(territoryId: string | null) {
  return useQuery({
    queryKey: ['territory-assignees', territoryId],
    enabled: !!territoryId,
    queryFn: async (): Promise<TerritoryAssignee[]> => {
      const { data, error } = await supabase.from('territory_assignments').select('*')
        .eq('territory_id', territoryId!).order('assigned_at', { ascending: false });
      if (error) throw error;
      const rows = data ?? [];
      if (rows.length === 0) return [];
      const { data: profs, error: pe } = await supabase.from('profiles')
        .select('id, full_name, first_name, last_name, email').in('id', rows.map((r) => r.user_id));
      if (pe) throw pe;
      const byId = new Map((profs ?? []).map((p) => [p.id, p]));
      return rows.map((r) => {
        const p = byId.get(r.user_id);
        return { ...r, name: p ? displayName(p) : 'Usuário removido', email: p?.email ?? '' };
      });
    },
  });
}

/** Contagem de responsáveis por território (para o selo no card). */
export function useTerritoryAssigneeCounts() {
  return useQuery({
    queryKey: ['territory-assignee-counts'],
    queryFn: async () => {
      const { data, error } = await supabase.from('territory_assignments').select('territory_id');
      if (error) throw error;
      const counts: Record<string, number> = {};
      for (const r of data ?? []) {
        if (r.territory_id) counts[r.territory_id] = (counts[r.territory_id] ?? 0) + 1;
      }
      return counts;
    },
    staleTime: 60_000,
  });
}

export function useTeamUsers(enabled: boolean) {
  return useQuery({
    queryKey: ['team-users-active'],
    enabled,
    queryFn: async (): Promise<TeamUser[]> => {
      const { data, error } = await supabase.from('profiles')
        .select('id, full_name, first_name, last_name, email').eq('is_active', true).order('full_name').limit(500);
      if (error) throw error;
      return (data ?? []).map((p) => ({ id: p.id, name: displayName(p), email: p.email }));
    },
    staleTime: 5 * 60_000,
  });
}

export function useTerritoryAssignmentActions(territoryId: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const refresh = () => {
    qc.invalidateQueries({ queryKey: ['territory-assignees', territoryId] });
    qc.invalidateQueries({ queryKey: ['territory-assignee-counts'] });
  };
  const onError = (e: unknown) => { logger.error('[territory_assignments] falha', e); toast.error('Não foi possível alterar os responsáveis.'); };

  const assign = useMutation({
    mutationFn: async (input: { userId: string; current: TerritoryAssignee[] }) => {
      if (!user) throw new Error('Não autenticado');
      if (alreadyAssigned(input.current, input.userId)) throw new Error('Este usuário já é responsável pelo território.');
      const { error } = await supabase.from('territory_assignments').insert({ territory_id: territoryId, user_id: input.userId });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Responsável adicionado'); refresh(); },
    onError: (e: Error) => (e.message.startsWith('Este usuário') ? toast.error(e.message) : onError(e)),
  });

  const unassign = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await supabase.from('territory_assignments').delete().eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Responsável removido'); refresh(); },
    onError,
  });

  return { assign, unassign };
}
