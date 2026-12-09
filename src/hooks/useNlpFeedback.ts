import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Json, Tables } from '@/integrations/supabase/types';

export type NlpFeedback = Tables<'nlp_feedback'>;

export const NLP_ANALYSIS_TYPES = [
  { value: 'vak', label: 'Perfil VAK' },
  { value: 'metaprograms', label: 'Metaprogramas' },
  { value: 'disc', label: 'Perfil DISC' },
  { value: 'sentiment', label: 'Sentimento' },
  { value: 'rapport', label: 'Rapport' },
] as const;

export interface NlpFeedbackInput {
  analysis_type: string;
  is_correct: boolean;
  adjusted_value: string;
  feedback_notes: string;
  original_detection: Json;
}

/** Regra: ao marcar a detecção como incorreta, o usuário precisa dizer o valor correto. */
export function validateNlpFeedback(i: NlpFeedbackInput): string | null {
  if (!i.analysis_type) return 'Escolha o tipo de análise.';
  if (!i.is_correct && !i.adjusted_value.trim()) return 'Informe o valor correto para a detecção marcada como errada.';
  return null;
}

/** Taxa de acerto das detecções avaliadas, em %; null sem avaliações. */
export function accuracyRate(rows: Pick<NlpFeedback, 'is_correct'>[]): number | null {
  const rated = rows.filter((r) => r.is_correct !== null);
  if (rated.length === 0) return null;
  return (rated.filter((r) => r.is_correct).length / rated.length) * 100;
}

export function useNlpFeedback(contactId?: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['nlp-feedback', user?.id, contactId ?? 'all'],
    enabled: !!user,
    queryFn: async () => {
      let q = supabase.from('nlp_feedback').select('*').order('created_at', { ascending: false }).limit(200);
      if (contactId) q = q.eq('contact_id', contactId);
      const { data, error } = await q;
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useSubmitNlpFeedback(contactId: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (i: NlpFeedbackInput) => {
      if (!user) throw new Error('Não autenticado');
      const invalid = validateNlpFeedback(i);
      if (invalid) throw new Error(invalid);
      const { error } = await supabase.from('nlp_feedback').insert({
        user_id: user.id,
        contact_id: contactId,
        analysis_type: i.analysis_type,
        is_correct: i.is_correct,
        original_detection: i.original_detection,
        adjusted_value: i.is_correct ? null : ({ value: i.adjusted_value.trim() } as Json),
        feedback_notes: i.feedback_notes.trim() || null,
      });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Obrigado! Seu feedback calibra as próximas análises.'); qc.invalidateQueries({ queryKey: ['nlp-feedback'] }); },
    onError: (e) => { logger.error('[nlp_feedback] falha', e); toast.error('Não foi possível enviar o feedback.'); },
  });
}
