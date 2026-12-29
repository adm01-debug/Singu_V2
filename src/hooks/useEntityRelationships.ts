import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

export type EntityType = 'company' | 'contact';
export type EntityRelationshipRole =
  | 'buyer' | 'manager' | 'owner' | 'decision_maker' | 'influencer'
  | 'user' | 'sponsor' | 'partner' | 'supplier'
  | 'subsidiary' | 'parent' | 'employee_of' | 'other';

export const ROLE_LABELS: Record<EntityRelationshipRole, string> = {
  buyer: 'Comprador',
  manager: 'Gerente',
  owner: 'Proprietário',
  decision_maker: 'Decisor',
  influencer: 'Influenciador',
  user: 'Usuário',
  sponsor: 'Patrocinador',
  partner: 'Parceiro',
  supplier: 'Fornecedor',
  subsidiary: 'Filial',
  parent: 'Matriz',
  employee_of: 'Funcionário',
  other: 'Outro',
};

export interface EntityRelationship {
  id: string;
  from_type: EntityType;
  from_id: string;
  to_type: EntityType;
  to_id: string;
  role: EntityRelationshipRole;
  is_primary: boolean;
  started_at: string | null;
  ended_at: string | null;
  notes: string | null;
  created_at: string;
  updated_at: string;
  created_by: string | null;
}

export interface NewEntityRelationship {
  from_type: EntityType;
  from_id: string;
  to_type: EntityType;
  to_id: string;
  role: EntityRelationshipRole;
  is_primary?: boolean;
  started_at?: string | null;
  ended_at?: string | null;
  notes?: string | null;
}

function key(entityType?: EntityType, entityId?: string) {
  return ['entity-relationships', entityType ?? 'all', entityId ?? 'all'] as const;
}

export function useEntityRelationships(entityType?: EntityType, entityId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...key(entityType, entityId), user?.id],
    enabled: !!user && (!entityType || !!entityId),
    staleTime: 30_000,
    refetchOnWindowFocus: false,
    queryFn: async (): Promise<EntityRelationship[]> => {
      let q = supabase
        .from('entity_relationships')
        .select('id, from_type, from_id, to_type, to_id, role, is_primary, started_at, ended_at, notes, created_at, updated_at, created_by')
        .eq('created_by', user!.id)
        .is('ended_at', null)
        .order('created_at', { ascending: false })
        .limit(200);
      if (entityType && entityId) {
        q = q.or(
          `and(from_type.eq.${entityType},from_id.eq.${entityId}),and(to_type.eq.${entityType},to_id.eq.${entityId})`
        );
      }
      const { data, error } = await q;
      if (error) throw error;
      return (data ?? []) as EntityRelationship[];
    },
  });
}

export function useCreateEntityRelationship() {
  const qc = useQueryClient();
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (input: NewEntityRelationship) => {
      if (!user?.id) throw new Error('Não autenticado');
      const payload = { ...input, created_by: user.id };
      const { data, error } = await supabase.from('entity_relationships').insert(payload).select('id, from_type, from_id, to_type, to_id, role, is_primary, started_at, ended_at, notes, created_at, updated_at, created_by').single();
      if (error) throw error;
      return data as EntityRelationship;
    },
    onSuccess: () => {
      toast.success('Vínculo criado');
      qc.invalidateQueries({ queryKey: ['entity-relationships'] });
    },
    onError: (e: Error) => toast.error(`Falha ao criar vínculo: ${parseApiError(e)}`),
  });
}

/** Encerra o vínculo (a data fica gravada). Vínculo não se apaga: o histórico é da empresa. */
export function useEndEntityRelationship() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (id: string) => {
      if (!user) throw new Error('Não autenticado');
      const { data, error } = await supabase
        .from('entity_relationships')
        .update({ ended_at: new Date().toISOString().slice(0, 10) })
        .eq('id', id)
        .select('id');
      if (error) throw error;
      if (data.length !== 1) throw new Error('Só quem criou o vínculo ou um administrador pode encerrar.');
    },
    onSuccess: () => {
      toast.success('Vínculo encerrado');
      qc.invalidateQueries({ queryKey: ['entity-relationships'] });
    },
    onError: (e: Error) => toast.error(`Falha ao encerrar vínculo: ${parseApiError(e)}`),
  });
}
