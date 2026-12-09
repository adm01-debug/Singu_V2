import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import {
  mensagemDeErro,
  rotuloStatusEvento,
  validarMudancaStatusEvento,
} from '@/hooks/notificacoesEventosRegras';

const CHAVE = 'eventos-agenda-status';

export interface EventoAgendaLinha {
  id: string;
  title: string;
  event_type: string | null;
  start_time: string;
  end_time: string | null;
  status: string | null;
  location: string | null;
}

/** Eventos do usuário nos últimos 7 dias e nos próximos 30 (calendar_events, RLS por user_id). */
export function useEventosAgenda() {
  const { user } = useAuth();
  const userId = user?.id;
  return useQuery({
    queryKey: [CHAVE, userId],
    enabled: Boolean(userId),
    staleTime: 30_000,
    queryFn: async (): Promise<EventoAgendaLinha[]> => {
      const dia = 24 * 60 * 60 * 1000;
      const de = new Date(Date.now() - 7 * dia).toISOString();
      const ate = new Date(Date.now() + 30 * dia).toISOString();
      const { data, error } = await supabase
        .from('calendar_events')
        .select('id, title, event_type, start_time, end_time, status, location')
        .eq('user_id', userId as string)
        .gte('start_time', de)
        .lte('start_time', ate)
        .order('start_time', { ascending: true })
        .limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export interface MudancaStatusEvento {
  eventoId: string;
  statusAtual: string | null;
  novoStatus: string;
  inicio: string;
}

/** RPC update_event_status (o banco confere o dono do evento via assert_event_access). */
export function useAtualizarStatusEvento() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: async (mudanca: MudancaStatusEvento): Promise<string> => {
      const { eventoId, novoStatus } = validarMudancaStatusEvento(mudanca);
      const { error } = await supabase.rpc('update_event_status', {
        p_event_id: eventoId,
        p_status: novoStatus,
      });
      if (error) throw error;
      return novoStatus;
    },
    onSuccess: (novoStatus) => {
      toast.success(`Evento marcado como ${rotuloStatusEvento(novoStatus).toLowerCase()}.`);
      void queryClient.invalidateQueries({ queryKey: [CHAVE] });
      void queryClient.invalidateQueries({ queryKey: ['calendar-events'] });
    },
    onError: (erro) => {
      logger.error('Falha ao atualizar status do evento', { erro });
      toast.error(mensagemDeErro(erro, 'Não foi possível atualizar o status do evento.'));
    },
  });
}
