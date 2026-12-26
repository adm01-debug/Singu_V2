import { queryOptions, useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { agregarHorariosDeContato, type EventoDeContato } from '@/lib/horariosDeContato';
import { lerTodasAsPaginas } from '@/lib/lerTodasAsPaginas';

const DAY_LABELS = ['Dom', 'Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb'];
const HOUR_LABELS = Array.from({ length: 24 }, (_, i) => `${i}h`);

/** 'call' é o canal gravado pelo registro rápido e pela próxima melhor ação. */
const CANAIS_DE_LIGACAO = ['telefone', 'call'];
const CANAIS_DE_CONTATO = ['whatsapp', 'bitrix_chat', 'email', 'sms', ...CANAIS_DE_LIGACAO];
/** Registros sintéticos, gerados a partir do cadastro: a data não é a de um contato. */
const ORIGENS_SINTETICAS = new Set(['social_derived', 'address_derived', 'phone_derived', 'email_derived', 'crm_events']);

export interface BestTimeSlot {
  dayOfWeek: number;
  dayLabel: string;
  hourOfDay: number;
  hourLabel: string;
  successRate: number;
  totalAttempts: number;
}

async function buscarHorariosDeContato(contactId: string, userId: string) {
  const [mensagens, interacoes] = await Promise.all([
    lerTodasAsPaginas((de, ate) => supabase
      .from('whatsapp_messages')
      .select('timestamp, from_me')
      .eq('contact_id', contactId)
      .eq('user_id', userId)
      .order('timestamp')
      .order('id')
      .range(de, ate)),
    lerTodasAsPaginas((de, ate) => supabase
      .from('interactions')
      .select('data_interacao, direction, initiated_by, channel, source_system, duracao_segundos')
      .eq('contact_id', contactId)
      .eq('user_id', userId)
      .in('channel', CANAIS_DE_CONTATO)
      // Agendada, pendente ou cancelada não aconteceu.
      .eq('status', 'concluido')
      .order('data_interacao')
      .order('id')
      .range(de, ate)),
  ]);

  const eventos: EventoDeContato[] = mensagens.map(m => ({
    quando: m.timestamp,
    direcao: m.from_me ? 'saida' : 'entrada',
  }));

  for (const i of interacoes) {
    if (i.source_system && ORIGENS_SINTETICAS.has(i.source_system)) continue;
    // O formulário manual não informa direction (o banco assume 'outbound'):
    // quem diz que o cliente procurou é initiated_by.
    const saida = i.direction === 'outbound' && i.initiated_by !== 'them';
    eventos.push({
      quando: i.data_interacao,
      direcao: saida ? 'saida' : 'entrada',
      atendida: saida && CANAIS_DE_LIGACAO.includes(i.channel) && (i.duracao_segundos ?? 0) > 0,
    });
  }

  return agregarHorariosDeContato(eventos);
}

export function horariosDeContatoQueryOptions(contactId: string | undefined, userId: string | undefined) {
  return queryOptions({
    queryKey: ['contact-time-analysis', contactId, userId],
    queryFn: () => buscarHorariosDeContato(contactId!, userId!),
    enabled: !!userId && !!contactId,
    staleTime: 5 * 60 * 1000,
    refetchOnWindowFocus: false,
    gcTime: 10 * 60 * 1000,
  });
}

export function useContactTimeAnalysis(contactId?: string) {
  const { user } = useAuth();

  const { data: timeData = [], isLoading: loading, isError, refetch } = useQuery(
    horariosDeContatoQueryOptions(contactId, user?.id),
  );

  // Horário sem nenhuma resposta não é "melhor horário".
  const bestTimes: BestTimeSlot[] = timeData
    .filter(t => t.success_count > 0)
    .map(t => ({
      dayOfWeek: t.day_of_week,
      dayLabel: DAY_LABELS[t.day_of_week] || '?',
      hourOfDay: t.hour_of_day,
      hourLabel: HOUR_LABELS[t.hour_of_day] || '?',
      successRate: (t.success_count / t.total_attempts) * 100,
      totalAttempts: t.total_attempts,
    }))
    .sort((a, b) => b.successRate - a.successRate || b.totalAttempts - a.totalAttempts)
    .slice(0, 5);

  const heatmapData = DAY_LABELS.map((dayLabel, dayIdx) => ({
    day: dayLabel,
    hours: Array.from({ length: 24 }, (_, hour) => {
      const slot = timeData.find(t => t.day_of_week === dayIdx && t.hour_of_day === hour);
      return {
        hour,
        successRate: slot ? (slot.success_count / slot.total_attempts) * 100 : 0,
        attempts: slot?.total_attempts || 0,
      };
    }),
  }));

  return { timeData, bestTimes, heatmapData, loading, isError, refetch };
}
