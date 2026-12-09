import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  ehUuid,
  mensagemDeErro,
  validarRegistroWhatsapp,
} from '@/hooks/notificacoesEventosRegras';

export interface ContatoOpcao {
  id: string;
  nome: string;
  telefone: string | null;
}

/** Contatos de uma empresa (para preencher contato e telefone no registro). */
export function useContatosDaEmpresa(empresaId: string | null) {
  return useQuery({
    queryKey: ['contatos-da-empresa-opcoes', empresaId],
    enabled: ehUuid(empresaId),
    staleTime: 60_000,
    queryFn: async (): Promise<ContatoOpcao[]> => {
      const { data, error } = await supabase
        .from('contacts')
        .select('id, first_name, last_name, phone')
        .eq('company_id', empresaId as string)
        .order('first_name', { ascending: true })
        .limit(100);
      if (error) throw error;
      return (data ?? []).map((c) => ({
        id: c.id,
        nome: `${c.first_name ?? ''} ${c.last_name ?? ''}`.trim() || 'Sem nome',
        telefone: c.phone,
      }));
    },
  });
}

export interface EntradaRegistroWhatsapp {
  empresaId: string | null;
  contatoId: string | null;
  telefone: string;
  mensagem: string;
}

/**
 * RPC log_whatsapp_sent: registra na linha do tempo (interactions) um WhatsApp
 * enviado manualmente. Retorna o id da interação criada.
 */
export function useRegistrarWhatsapp() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EntradaRegistroWhatsapp): Promise<string> => {
      const v = validarRegistroWhatsapp({ ...entrada, userId: user?.id });
      const { data, error } = await supabase.rpc('log_whatsapp_sent', {
        p_company_id: v.empresaId,
        p_contact_id: v.contatoId ?? undefined,
        p_phone: v.telefone,
        p_message: v.mensagem,
        p_user_id: v.userId,
      });
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('WhatsApp registrado na linha do tempo.');
      void queryClient.invalidateQueries({ queryKey: ['interactions'] });
      void queryClient.invalidateQueries({ queryKey: ['company-interactions'] });
    },
    onError: (erro) => {
      logger.error('Falha ao registrar WhatsApp enviado', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível registrar o WhatsApp.'));
    },
  });
}
