import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';
import { z } from 'zod';

export interface CSATSurvey {
  id: string;
  user_id: string;
  contact_id: string;
  interaction_id: string | null;
  ticket_id: string | null;
  score: number | null;
  feedback: string | null;
  channel: string;
  status: 'pending' | 'sent' | 'answered' | 'expired';
  sent_at: string | null;
  answered_at: string | null;
  expires_at: string | null;
  created_at: string;
}

const surveyStatusSchema = z.enum(['pending', 'sent', 'answered', 'expired']);

export function useCSATSurveys(contactId?: string) {
  const { user } = useAuth();
  const qc = useQueryClient();
  const key = ['csat-surveys', contactId, user?.id];

  const { data: surveys = [], isLoading } = useQuery({
    queryKey: key,
    enabled: !!user,
    queryFn: async () => {
      if (!user) return [];
      let query = supabase.from('csat_surveys').select('id, user_id, contact_id, interaction_id, ticket_id, score, feedback, channel, status, sent_at, answered_at, expires_at, created_at').eq('user_id', user.id).eq('survey_type', 'csat').order('created_at', { ascending: false });
      if (contactId) query = query.eq('contact_id', contactId);
      const { data, error } = await query.limit(100);
      if (error) throw error;
      return (data || []).map(survey => ({ ...survey, status: surveyStatusSchema.parse(survey.status) }));
    },
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
  });

  /**
   * MKT-047: antes isto so inseria a linha com status 'pending' e `sent_at`
   * nulo — a pesquisa nunca chegava ao cliente, apesar de a tela publica
   * `/survey/:token` e as RPCs publicas ja existirem. Agora cria e manda o
   * link pelo canal escolhido, via edge function `send-survey`.
   *
   * Se a entrega falhar, a pesquisa fica 'pending' de proposito: e o estado
   * verdadeiro, e da para tentar de novo sem duplicar o registro.
   */
  const send = useMutation({
    mutationFn: async (input: { contactId: string; interactionId?: string; ticketId?: string; channel?: string }) => {
      if (!user) throw new Error('Não autenticado');
      const { data: criada, error } = await supabase.from('csat_surveys').insert({
        user_id: user.id,
        contact_id: input.contactId,
        survey_type: 'csat',
        interaction_id: input.interactionId || null,
        ticket_id: input.ticketId || null,
        channel: input.channel || 'email',
        status: 'pending',
      }).select('id').single();
      if (error) throw error;

      const { data: envio, error: erroEnvio } = await supabase.functions.invoke<{ ok: boolean; channel: string }>(
        'send-survey',
        { body: { surveyId: criada.id } },
      );
      if (erroEnvio || envio?.ok !== true) {
        throw new Error(
          erroEnvio?.message
            ? `Pesquisa criada, mas não enviada: ${erroEnvio.message}`
            : 'Pesquisa criada, mas o envio não foi confirmado',
        );
      }
      return envio;
    },
    onSuccess: (envio) => {
      qc.invalidateQueries({ queryKey: key });
      toast.success(envio?.channel === 'whatsapp' ? 'Pesquisa enviada por WhatsApp!' : 'Pesquisa enviada por e-mail!');
    },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const answer = useMutation({
    mutationFn: async ({ id, score, feedback }: { id: string; score: number; feedback?: string }) => {
      if (!user) throw new Error('Não autenticado');
      if (!Number.isInteger(score) || score < 1 || score > 5) throw new Error('A nota CSAT deve ser um inteiro entre 1 e 5');
      const { data, error } = await supabase.from('csat_surveys').update({
        score,
        feedback: feedback || null,
        status: 'answered' as const,
        answered_at: new Date().toISOString(),
      }).eq('user_id', user.id).eq('survey_type', 'csat').eq('id', id)
        .in('status', ['pending', 'sent']).select('id').maybeSingle();
      if (error) throw error;
      if (!data) throw new Error('Pesquisa não encontrada ou já respondida');
    },
    onSuccess: () => { qc.invalidateQueries({ queryKey: key }); toast.success('Resposta registrada!'); },
    onError: (e: Error) => toast.error(parseApiError(e)),
  });

  const stats = {
    total: surveys.length,
    answered: surveys.filter(s => s.status === 'answered').length,
    avgScore: surveys.filter(s => s.score).reduce((sum, s) => sum + (s.score || 0), 0) / (surveys.filter(s => s.score).length || 1),
    responseRate: surveys.length > 0 ? Math.round((surveys.filter(s => s.status === 'answered').length / surveys.length) * 100) : 0,
  };

  return { surveys, isLoading, send, answer, stats };
}
