import { useMutation, useQueryClient } from '@tanstack/react-query';
import { FunctionsHttpError } from '@supabase/supabase-js';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';

export interface DispatchResult {
  sent: number;
  failed: number;
  suppressed: number;
  pending: number;
  error?: string;
}

/** A edge responde o motivo em `{ error }`; o `message` do supabase-js é genérico. */
async function motivoDaFalha(error: unknown): Promise<string> {
  if (error instanceof FunctionsHttpError && error.context instanceof Response) {
    const corpo = await error.context.json().catch(() => null) as { error?: string } | null;
    if (corpo?.error) return corpo.error;
  }
  return 'o serviço de envio não respondeu. Tente novamente.';
}

/** Dispara (ou continua) o envio real de uma campanha já com destinatários preparados. */
export function useDispatchCampaign() {
  const qc = useQueryClient();
  const atualizar = () => {
    qc.invalidateQueries({ queryKey: ['email-campaigns'] });
    qc.invalidateQueries({ queryKey: ['campaign-recipients'] });
  };

  return useMutation({
    mutationFn: async (campaignId: string) => {
      const { data, error } = await supabase.functions.invoke<DispatchResult>('send-email-campaign', {
        body: { campaignId },
      });
      if (error) throw new Error(await motivoDaFalha(error));
      if (!data) throw new Error('o serviço de envio não respondeu. Tente novamente.');
      return data;
    },
    onSuccess: ({ sent, failed, suppressed, pending, error }) => {
      const resumo = [
        `${sent} enviado(s)`,
        suppressed ? `${suppressed} bloqueado(s) por descadastro ou cadastro` : '',
        failed ? `${failed} com falha` : '',
        pending ? `${pending} na fila` : '',
      ].filter(Boolean).join(', ');
      if (error) toast.error(`Envio interrompido pelo provedor de e-mail. ${resumo}.`);
      else toast.success(`${resumo}.`);
    },
    onError: (e: Error) => { toast.error(`Falha no envio: ${e.message}`); },
    onSettled: atualizar,
  });
}
