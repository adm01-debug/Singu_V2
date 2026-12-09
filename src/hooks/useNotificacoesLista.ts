import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  contarNaoLidas,
  lerResultadoMarcarTodas,
  mensagemDeErro,
  textoMarcadas,
  validarMarcarNotificacao,
  validarMarcarTodas,
  type NotificacaoLinha,
} from '@/hooks/notificacoesEventosRegras';

const CHAVE = 'notificacoes-lista';
const LIMITE = 100;

/**
 * Lista as notificações do usuário (tabela notifications) e expõe as RPCs
 * mark_notification_read (uma) e mark_all_notifications_read (todas).
 * O filtro por user_id é obrigatório: a policy notifications_select_admin deixa
 * o admin ler as de todos.
 */
export function useNotificacoesLista() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const userId = user?.id;
  const chave = [CHAVE, userId];

  const consulta = useQuery({
    queryKey: chave,
    enabled: Boolean(userId),
    staleTime: 30_000,
    queryFn: async (): Promise<NotificacaoLinha[]> => {
      const { data, error } = await supabase
        .from('notifications')
        .select('id, type, title, message, action_url, is_read, read_at, created_at')
        .eq('user_id', userId as string)
        .order('created_at', { ascending: false })
        .limit(LIMITE);
      if (error) throw error;
      return data ?? [];
    },
  });

  const lista = consulta.data ?? [];

  const marcarUma = useMutation({
    mutationFn: async (notificacaoId: string): Promise<boolean> => {
      const { userId: uid, notificacaoId: nid } = validarMarcarNotificacao(userId, notificacaoId);
      const { data, error } = await supabase.rpc('mark_notification_read', {
        p_notification_id: nid,
        p_user_id: uid,
      });
      if (error) throw error;
      return data === true;
    },
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
    },
    onError: (erro) => {
      logger.error('Falha ao marcar notificação como lida', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível marcar a notificação como lida.'));
    },
  });

  const marcarTodas = useMutation({
    mutationFn: async (): Promise<number> => {
      const uid = validarMarcarTodas(userId, contarNaoLidas(lista));
      const { data, error } = await supabase.rpc('mark_all_notifications_read', { p_user_id: uid });
      if (error) throw error;
      return lerResultadoMarcarTodas(data);
    },
    onSuccess: (total) => {
      toast.success(textoMarcadas(total));
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
    },
    onError: (erro) => {
      logger.error('Falha ao marcar todas as notificações como lidas', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível marcar as notificações como lidas.'));
    },
  });

  return {
    lista,
    naoLidas: contarNaoLidas(lista),
    carregando: consulta.isLoading,
    erro: consulta.error,
    recarregar: () => void consulta.refetch(),
    marcarUma: marcarUma.mutate,
    marcandoUma: marcarUma.isPending ? marcarUma.variables : undefined,
    marcarTodas: marcarTodas.mutate,
    marcandoTodas: marcarTodas.isPending,
  };
}
