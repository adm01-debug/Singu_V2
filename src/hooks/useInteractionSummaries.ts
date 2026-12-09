import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import type { Json, Tables } from '@/integrations/supabase/types';

export type InteractionSummary = Tables<'interaction_summaries'>;

export interface SummaryInput {
  summary: string;
  takeaways: string[];
  next_steps: string;
  negotiation_stage_summary: string;
}

/** Regra de negócio: resumo obrigatório (10–4000 caracteres); no máximo 10 aprendizados. */
export function validateSummary(input: SummaryInput): string | null {
  const s = input.summary.trim();
  if (s.length < 10) return 'O resumo precisa ter ao menos 10 caracteres.';
  if (s.length > 4000) return 'O resumo pode ter no máximo 4000 caracteres.';
  if (input.takeaways.filter((t) => t.trim()).length > 10) return 'Use no máximo 10 aprendizados.';
  return null;
}

export function takeawaysOf(row: InteractionSummary): string[] {
  return Array.isArray(row.key_takeaways) ? row.key_takeaways.filter((t): t is string => typeof t === 'string') : [];
}

export function useInteractionSummaries(contactId: string) {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['interaction-summaries', contactId, user?.id],
    enabled: !!user && !!contactId,
    queryFn: async () => {
      const { data, error } = await supabase
        .from('interaction_summaries')
        .select('*')
        .eq('contact_id', contactId)
        .order('created_at', { ascending: false });
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useInteractionSummaryActions(contactId: string, companyId?: string | null) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const invalidate = () => qc.invalidateQueries({ queryKey: ['interaction-summaries', contactId] });
  const onError = (e: unknown) => {
    logger.error('[interaction_summaries] falha', e);
    toast.error('Não foi possível salvar o resumo.');
  };

  const save = useMutation({
    mutationFn: async (input: SummaryInput & { id?: string; last_interaction_id?: string | null }) => {
      if (!user) throw new Error('Não autenticado');
      const invalid = validateSummary(input);
      if (invalid) throw new Error(invalid);
      const row = {
        summary: input.summary.trim(),
        key_takeaways: input.takeaways.map((t) => t.trim()).filter(Boolean) as unknown as Json,
        next_steps: input.next_steps.trim() || null,
        negotiation_stage_summary: input.negotiation_stage_summary.trim() || null,
        last_interaction_id: input.last_interaction_id ?? null,
      };
      if (input.id) {
        const { error } = await supabase.from('interaction_summaries').update(row).eq('id', input.id);
        if (error) throw error;
        return;
      }
      const { error } = await supabase.from('interaction_summaries').insert({
        ...row, contact_id: contactId, company_id: companyId ?? null, user_id: user.id,
      });
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Resumo salvo'); invalidate(); },
    onError,
  });

  const remove = useMutation({
    mutationFn: async (id: string) => {
      const { error } = await supabase.from('interaction_summaries').delete().eq('id', id);
      if (error) throw error;
    },
    onSuccess: () => { toast.success('Resumo removido'); invalidate(); },
    onError,
  });

  return { save, remove };
}
