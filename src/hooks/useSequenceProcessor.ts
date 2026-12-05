import { useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

// O processador muda inscrições, passos e envios; a tela precisa recarregar essas listas.
const SEQUENCE_QUERY_KEYS = ['sequences', 'sequence-events', 'sequence-manual-steps', 'sequence-paused-emails', 'nurturing-executions', 'nurturing-workflows'];

export function invalidateSequenceData(queryClient: ReturnType<typeof useQueryClient>) {
  SEQUENCE_QUERY_KEYS.forEach((key) => queryClient.invalidateQueries({ queryKey: [key] }));
}

export function useSequenceProcessor() {
  const queryClient = useQueryClient();

  return useMutation({
    retry: 0,
    mutationFn: async () => {
      const { data, error } = await supabase.functions.invoke('sequence-processor', { body: {} });
      if (error) throw error;
      const result = data as { ok: boolean; stats: Record<string, number> };
      if (!result.ok) throw new Error(`Processamento incompleto: ${result.stats.errors} falha(s); verifique as inscrições pausadas.`);
      return result;
    },
    onSuccess: (data) => {
      const { stats } = data;
      toast.success(`Processador rodou: ${stats.sent} enviados, ${stats.advanced} avançados, ${stats.paused} pausados`);
    },
    onSettled: () => {
      invalidateSequenceData(queryClient);
    },
    onError: (e: Error) => toast.error(`Erro: ${parseApiError(e)}`),
  });
}
