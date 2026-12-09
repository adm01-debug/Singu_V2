import { useMutation, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { logger } from '@/lib/logger';
import { mensagemDeErro } from '@/hooks/notificacoesEventosRegras';
import { validarMensagemWhatsapp, type MensagemWhatsappEntrada } from '@/hooks/whatsappMensagem.regras';

/** RPC log_whatsapp_message_simples: guarda a mensagem em whatsapp_messages e cria a interação na linha do tempo. */
export function useRegistrarMensagemWhatsapp() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: MensagemWhatsappEntrada): Promise<string> => {
      const v = validarMensagemWhatsapp(entrada);
      const { data, error } = await supabase.rpc('log_whatsapp_message_simples', {
        p_company_id: v.empresaId,
        p_direction: v.direcao,
        p_content: v.conteudo,
        p_contact_id: v.contatoId ?? undefined,
        p_message_type: v.tipo,
        p_whatsapp_id: v.idWhatsapp ?? undefined,
        p_media_url: v.urlMidia ?? undefined,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Mensagem registrada na linha do tempo.');
      void qc.invalidateQueries({ queryKey: ['interactions'] });
      void qc.invalidateQueries({ queryKey: ['company-interactions'] });
    },
    onError: (erro) => {
      logger.error('Falha ao registrar mensagem de WhatsApp', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível registrar a mensagem.'));
    },
  });
}
