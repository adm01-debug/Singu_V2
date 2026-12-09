import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Json, Tables } from '@/integrations/supabase/types';

export type NeuroPnlSession = Tables<'neuro_pnl_sessions'>;

export const PNL_TECHNIQUES = [
  'Rapport (espelhamento)', 'Ancoragem', 'Reframe', 'Metamodelo', 'Mudança de estado', 'Linha do tempo',
] as const;

export interface PnlSessionInput {
  technique_used: string;
  results_summary: string;
  emotional_state_before: string;
  emotional_state_after: string;
  next_steps: string;
  anchors: string[];
}

/** Regra de negócio: técnica obrigatória e, se informar estados emocionais, os dois lados juntos. */
export function validatePnlSession(i: PnlSessionInput): string | null {
  if (!i.technique_used.trim()) return 'Escolha a técnica usada na sessão.';
  if (!!i.emotional_state_before.trim() !== !!i.emotional_state_after.trim()) {
    return 'Informe o estado emocional antes e depois, ou deixe os dois vazios.';
  }
  return null;
}

export function anchorsOf(s: NeuroPnlSession): string[] {
  return Array.isArray(s.anchors_installed) ? s.anchors_installed.filter((a): a is string => typeof a === 'string') : [];
}

export function useNeuroPnlSessions(contactId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['neuro-pnl-sessions', contactId],
    enabled: !!user && !!contactId,
    queryFn: async () => {
      const { data, error } = await supabase.from('neuro_pnl_sessions').select('*')
        .eq('contact_id', contactId).order('session_date', { ascending: false });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useCreateNeuroPnlSession(contactId: string, companyId?: string | null) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: PnlSessionInput) => {
      const invalid = validatePnlSession(i);
      if (invalid) throw new Error(invalid);
      const { error } = await supabase.from('neuro_pnl_sessions').insert({
        contact_id: contactId,
        company_id: companyId ?? null,
        technique_used: i.technique_used.trim(),
        results_summary: i.results_summary.trim() || null,
        emotional_state_before: i.emotional_state_before.trim() || null,
        emotional_state_after: i.emotional_state_after.trim() || null,
        next_steps: i.next_steps.trim() || null,
        anchors_installed: i.anchors.map((a) => a.trim()).filter(Boolean) as unknown as Json,
      });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Sessão registrada'); qc.invalidateQueries({ queryKey: ['neuro-pnl-sessions', contactId] }); },
    onError: (e) => { logger.error('[neuro_pnl_sessions] falha', e); toast.error('Não foi possível registrar a sessão.'); },
  });
}
