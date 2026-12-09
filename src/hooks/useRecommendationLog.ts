import { useCallback, useRef } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import type { Json } from '@/integrations/supabase/types';

export type AcaoRecomendacao = 'aceita' | 'descartada';

export interface RecomendacaoInput {
  title: string;
  confidence?: number;
  reasoning?: string;
  rationale?: string;
  action_type?: string;
  urgency?: string;
}

/** Regra de negócio: o score vira 0–1 (aceita 0–100 do modelo) e nunca fica negativo ou acima de 1. */
export function normalizarScore(confidence: number | undefined): number {
  if (confidence == null || Number.isNaN(confidence)) return 0;
  const v = confidence > 1 ? confidence / 100 : confidence;
  return Math.min(Math.max(v, 0), 1);
}

export function montarLinhaLog(userId: string, contactId: string, s: RecomendacaoInput) {
  const motivos = [s.reasoning, s.rationale].filter((m): m is string => !!m?.trim());
  return {
    user_id: userId,
    contact_id: contactId,
    recommendation_score: normalizarScore(s.confidence),
    recommendation_reasons: motivos as unknown as Json,
    input_data_snapshot: { title: s.title, action_type: s.action_type ?? null, urgency: s.urgency ?? null } as Json,
  };
}

/** Registra cada recomendação da IA mostrada e o que o vendedor fez com ela (aceitou/descartou). */
export function useRecommendationLog(contactId: string) {
  const { user } = useAuth();
  const ultimoId = useRef<string | null>(null);

  const registrar = useCallback(async (s: RecomendacaoInput) => {
    if (!user) return;
    ultimoId.current = null;
    try { // o log é secundário: nunca pode quebrar a sugestão mostrada ao vendedor
      const { data, error } = await supabase.from('ai_recommendation_logs').insert(montarLinhaLog(user.id, contactId, s)).select('id').single();
      if (error) { logger.error('[ai_recommendation_logs] falha ao registrar', error); return; }
      ultimoId.current = data.id;
    } catch (e) {
      logger.error('[ai_recommendation_logs] falha ao registrar', e);
    }
  }, [user, contactId]);

  const resolver = useCallback(async (acao: AcaoRecomendacao) => {
    const id = ultimoId.current;
    if (!id) return;
    ultimoId.current = null;
    const { error } = await supabase.from('ai_recommendation_logs')
      .update({ user_action: acao, action_timestamp: new Date().toISOString() }).eq('id', id);
    if (error) logger.error('[ai_recommendation_logs] falha ao resolver', error);
  }, []);

  return { registrar, resolver };
}
