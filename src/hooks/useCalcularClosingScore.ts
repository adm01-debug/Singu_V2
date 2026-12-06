import { useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

export interface ClosingScoreCalculado {
  contact_id: string;
  score: number;
  temperature: string;
  recommended_action: string;
}

/**
 * Dispara public.calculate_closing_score, a unica rotina que grava em
 * relationship_score_history — a fonte das views vw_closing_score_ranking e
 * vw_closing_score_alerts. Sem esta chamada o card, o ranking e os alertas
 * ficam vazios. E uma mutacao (atualiza contacts.relationship_score e insere
 * historico), por isso so roda por acao explicita do usuario, nunca no render.
 */
export function useCalcularClosingScore(contactId: string | undefined) {
  const qc = useQueryClient();

  return useMutation({
    mutationFn: async (): Promise<ClosingScoreCalculado> => {
      if (!contactId) throw new Error('Contato não informado');
      const { data, error } = await supabase.rpc('calculate_closing_score', {
        p_contact_id: contactId,
      });
      if (error) throw error;
      const linha = Array.isArray(data) ? data[0] : null;
      if (!linha) throw new Error('A rotina não retornou score para este contato');
      return {
        contact_id: linha.contact_id,
        score: linha.score,
        temperature: linha.temperature,
        recommended_action: linha.recommended_action,
      };
    },
    onSuccess: (resultado) => {
      qc.invalidateQueries({ queryKey: ['closing-score-view', contactId] });
      qc.invalidateQueries({ queryKey: ['closing-score-ranking'] });
      qc.invalidateQueries({ queryKey: ['closing-score-alerts'] });
      qc.invalidateQueries({ queryKey: ['closing-score-alerts-view', contactId] });
      qc.invalidateQueries({ queryKey: ['contact', contactId] });
      toast.success(`Score de fechamento: ${resultado.score} — ${resultado.temperature}`, {
        description: resultado.recommended_action,
      });
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });
}
