import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { parseApiError } from '@/lib/errorMessages';
import type { Tables } from '@/integrations/supabase/types';

export type NurturingEnrollment = Tables<'nurturing_enrollments'>;
export type EnrollmentStatus = 'active' | 'paused' | 'completed' | 'cancelled' | 'failed';

/** Transições permitidas do ciclo de vida da inscrição. Estados finais não voltam. */
const TRANSITIONS: Record<EnrollmentStatus, EnrollmentStatus[]> = {
  active: ['paused', 'cancelled', 'completed'],
  paused: ['active', 'cancelled'],
  completed: [],
  cancelled: [],
  failed: ['active', 'cancelled'],
};

export function canTransition(from: string, to: EnrollmentStatus): boolean {
  return (TRANSITIONS[from as EnrollmentStatus] ?? []).includes(to);
}

export const ENROLLMENT_STATUS_LABEL: Record<string, string> = {
  active: 'Ativa', paused: 'Pausada', completed: 'Concluída', cancelled: 'Cancelada', failed: 'Com falha',
};

export interface EnrollmentRow extends NurturingEnrollment {
  workflow_name: string;
  contact_name: string;
}

export function useNurturingEnrollments() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['nurturing-enrollments', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<EnrollmentRow[]> => {
      const { data, error } = await supabase.from('nurturing_enrollments').select('*')
        .order('enrolled_at', { ascending: false }).limit(200);
      if (error) throw error;
      const rows = data ?? [];
      const wfIds = [...new Set(rows.map((r) => r.workflow_id))];
      const ctIds = [...new Set(rows.map((r) => r.contact_id))];
      const [wf, ct] = await Promise.all([
        wfIds.length ? supabase.from('nurturing_workflows').select('id, name').in('id', wfIds) : Promise.resolve({ data: [], error: null }),
        ctIds.length ? supabase.from('contacts').select('id, first_name, last_name').in('id', ctIds) : Promise.resolve({ data: [], error: null }),
      ]);
      if (wf.error) throw wf.error;
      if (ct.error) throw ct.error;
      const wfName = new Map((wf.data ?? []).map((w) => [w.id, w.name]));
      const ctName = new Map((ct.data ?? []).map((c) => [c.id, `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim()]));
      return rows.map((r) => ({
        ...r,
        workflow_name: wfName.get(r.workflow_id) ?? 'Fluxo removido',
        contact_name: ctName.get(r.contact_id) ?? 'Contato removido',
      }));
    },
  });
}

/** Registra a inscrição (ou reativa a existente) — chamado logo após enroll_contact_in_workflow. */
export async function recordEnrollment(userId: string, workflowId: string, contactId: string): Promise<void> {
  const { data: existing, error: selErr } = await supabase.from('nurturing_enrollments').select('id')
    .eq('workflow_id', workflowId).eq('contact_id', contactId).eq('user_id', userId).maybeSingle();
  if (selErr) throw selErr;
  if (existing) {
    const { error } = await supabase.from('nurturing_enrollments')
      .update({ status: 'active', completed_at: null }).eq('id', existing.id);
    if (error) throw error;
    return;
  }
  const { error } = await supabase.from('nurturing_enrollments')
    .insert({ workflow_id: workflowId, contact_id: contactId, user_id: userId, status: 'active', next_action_at: new Date().toISOString() });
  if (error) throw error;
}

/**
 * Muda o estado da inscrição e propaga para a execução que o runner de fato lê
 * (nurturing_executions), para que pausar/cancelar tenha efeito real.
 */
export function useChangeEnrollmentStatus() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ enrollment, to }: { enrollment: NurturingEnrollment; to: EnrollmentStatus }) => {
      if (!canTransition(enrollment.status, to)) {
        throw new Error(`Não é possível mudar de "${ENROLLMENT_STATUS_LABEL[enrollment.status] ?? enrollment.status}" para "${ENROLLMENT_STATUS_LABEL[to]}".`);
      }
      const finished = to === 'completed' || to === 'cancelled';
      const { error: e1 } = await supabase.from('nurturing_enrollments')
        .update({ status: to, completed_at: finished ? new Date().toISOString() : null }).eq('id', enrollment.id);
      if (e1) throw e1;
      const { error: e2 } = await supabase.from('nurturing_executions')
        .update({ status: to, ...(finished ? { completed_at: new Date().toISOString() } : {}) })
        .eq('workflow_id', enrollment.workflow_id).eq('contact_id', enrollment.contact_id);
      if (e2) {
        logger.error('[nurturing] execução não acompanhou a inscrição', e2);
        throw e2;
      }
    },
    onSuccess: () => {
      toast.success('Inscrição atualizada');
      qc.invalidateQueries({ queryKey: ['nurturing-enrollments'] });
      qc.invalidateQueries({ queryKey: ['nurturing-executions'] });
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}
