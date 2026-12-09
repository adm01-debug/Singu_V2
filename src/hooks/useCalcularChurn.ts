import { useMutation, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { ehUuid } from '@/hooks/notificacoesEventosRegras';
import { mensagemErroChurn } from '@/hooks/churnPredicao.regras';

/** RPC predict_churn: calcula e grava a previsão de churn do contato (recência, frequência, sentimento e engajamento). */
export function useCalcularChurn(contactId: string) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      if (!ehUuid(contactId)) throw new Error('Contato inválido.');
      const { data, error } = await supabase.rpc('predict_churn', { p_contact_id: contactId });
      if (error) throw error;
      return data?.[0] ?? null;
    },
    onSuccess: () => {
      toast.success('Risco de churn calculado.');
      void qc.invalidateQueries({ queryKey: ['churn-predictions', contactId] });
      void qc.invalidateQueries({ queryKey: ['churn-risk', contactId] });
    },
    onError: (e) => {
      logger.error('[churn] falha em predict_churn', e);
      toast.error(mensagemErroChurn(e));
    },
  });
}
