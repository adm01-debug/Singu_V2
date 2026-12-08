import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useInteractions } from './useInteractions';
import { useContactTasks } from './useContactTasks';
import { useContactMeetings } from './useContactMeetings';
import { useAuth } from '@/hooks/useAuth';
import { useMemo } from 'react';

export type UnifiedEventType = 'message' | 'call' | 'meeting' | 'note' | 'task' | 'event' | 'score_change' | 'stage_change' | 'alert' | 'neuro_update';

/** Metadados da timeline já normalizados: cada chave é lida por tipo nas telas. */
export type UnifiedTimelineMetadata = {
  sentiment?: 'positive' | 'negative' | 'neutral';
  empathy?: number;
  initiated_by?: 'us' | 'them';
  duration?: number;
  emotion?: string;
  status?: string;
  priority?: string;
  due_date?: string;
};

export interface UnifiedTimelineEvent {
  id: string;
  type: UnifiedEventType;
  subType?: string;
  title: string;
  content?: string;
  timestamp: string;
  metadata?: UnifiedTimelineMetadata;
}

function texto(value: unknown): string | undefined {
  return typeof value === 'string' && value.trim() !== '' ? value : undefined;
}

function numero(value: unknown): number | undefined {
  const n = typeof value === 'string' ? Number(value) : value;
  return typeof n === 'number' && Number.isFinite(n) ? n : undefined;
}

function sentimento(value: unknown): UnifiedTimelineMetadata['sentiment'] {
  return value === 'positive' || value === 'negative' || value === 'neutral' ? value : undefined;
}

function origem(value: unknown): UnifiedTimelineMetadata['initiated_by'] {
  return value === 'us' || value === 'them' ? value : undefined;
}

function isoDate(value: unknown): string | undefined {
  const raw = texto(value);
  if (!raw) return undefined;
  return Number.isNaN(new Date(raw).getTime()) ? undefined : raw;
}

/** Descarta chaves vazias para não renderizar blocos com `0`/`undefined` na tela. */
function compacta(meta: UnifiedTimelineMetadata): UnifiedTimelineMetadata | undefined {
  const limpo = Object.fromEntries(
    Object.entries(meta).filter(([, v]) => v !== undefined && v !== null && v !== ''),
  ) as UnifiedTimelineMetadata;
  return Object.keys(limpo).length > 0 ? limpo : undefined;
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

// Campos jsonb do banco chegam como string, array ou nulo; só objeto vira metadata conhecida.
export function toMetadata(value: unknown): Record<string, unknown> | undefined {
  if (isPlainObject(value)) return value;
  if (typeof value !== 'string') return undefined;
  try {
    const parsed: unknown = JSON.parse(value);
    return isPlainObject(parsed) ? parsed : undefined;
  } catch {
    return undefined;
  }
}

export function useUnifiedTimeline(contactId: string) {
  const { user } = useAuth();
  const { interactions, loading: interactionsLoading } = useInteractions(contactId);
  const { data: tasks, isLoading: tasksLoading } = useContactTasks(contactId);
  const { data: meetings, isLoading: meetingsLoading } = useContactMeetings(contactId);

  // Fetch life events
  const { data: lifeEvents, isLoading: lifeEventsLoading } = useQuery({
    queryKey: ['life-events', contactId],
    queryFn: async () => {
      const { data } = await supabase
        .from('life_events')
        .select('id, event_type, title, description, event_date, recurring')
        .eq('contact_id', contactId)
        .order('event_date', { ascending: false })
        .limit(100);
      return data || [];
    },
    enabled: !!user && !!contactId,
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
  });

  // Fetch CRM Alerts
   const { data: crmAlerts, isLoading: alertsLoading } = useQuery({
    queryKey: ['crm-alerts', contactId],
    queryFn: async () => {
      const { data } = await supabase
        .from('crm_alerts')
        .select('id, type, message, suggested_action, created_at, severity, is_resolved')
        .eq('contact_id', contactId)
        .order('created_at', { ascending: false })
        .limit(100);
      return data || [];
    },
    enabled: !!user && !!contactId,
    staleTime: 5 * 60_000,
    refetchOnWindowFocus: false,
  });

   const { data: neuroHistory } = useQuery({
     queryKey: ['neuro-history-timeline', contactId],
     queryFn: async () => {
       const { data } = await supabase
         .from('neuro_behavioral_history')
         .select('id, created_at, empathy_score, dominance_data')
         .eq('contact_id', contactId)
         .order('created_at', { ascending: false })
         .limit(50);
       return data || [];
     },
     enabled: !!user && !!contactId,
     staleTime: 10 * 60_000,
     refetchOnWindowFocus: false,
   });
 
   const unifiedEvents = useMemo(() => {
    const events: UnifiedTimelineEvent[] = [];

    // Map Interactions
    interactions.forEach((it) => {
      let type: UnifiedEventType = 'note';
      if (it.type === 'call') type = 'call';
      else if (it.type === 'whatsapp' || it.type === 'email') type = 'message';
      else if (it.type === 'meeting') type = 'meeting';

      events.push({
        id: it.id,
        type,
        subType: it.type ?? undefined,
        title: it.title || 'Sem título',
        content: it.content || it.transcription || undefined,
        timestamp: it.created_at ?? '',
        metadata: compacta({
          sentiment: sentimento(it.sentiment),
          duration: numero(it.duration),
          initiated_by: origem(it.initiated_by),
        }),
      });
    });

    // Map Tasks
    (tasks || []).forEach((t) => {
      events.push({
        id: t.id,
        type: 'task',
        title: t.title,
        content: t.description,
        timestamp: t.created_at,
        metadata: compacta({
          status: texto(t.status),
          priority: texto(t.priority),
          due_date: isoDate(t.due_date),
        }),
      });
    });

    // Map Meetings
    (meetings || []).forEach((m) => {
      events.push({
        id: m.id,
        type: 'meeting',
        title: m.title,
        content: m.description || m.notes,
        timestamp: m.scheduled_at || m.created_at,
        metadata: compacta({
          status: texto(m.status),
          duration: numero(m.duration_minutes),
        }),
      });
    });

    // Map Life Events
    (lifeEvents || []).forEach((le) => {
      events.push({
        id: le.id,
        type: 'event',
        subType: le.event_type,
        title: le.title,
        content: le.description || undefined,
        timestamp: le.event_date,
        metadata: undefined,
      });
    });

    // Map Neuro Updates
    (neuroHistory || []).forEach((nh) => {
      events.push({
        id: nh.id,
        type: 'neuro_update',
        title: 'Evolução de Neuromarketing',
        content: `Análise neurocomportamental registrada. Empatia: ${nh.empathy_score}/100.`,
        timestamp: nh.created_at ?? '',
        metadata: compacta({
          empathy: numero(nh.empathy_score),
        }),
      });
    });

    // Map CRM Alerts
    (crmAlerts || []).forEach((alert) => {
      events.push({
        id: alert.id,
        type: 'alert',
        subType: alert.type,
        title: alert.type === 'at_risk' ? '⚠️ Risco de Churn Detectado' : '🔔 Lembrete de Follow-up',
        content: `${alert.message}\n\nAção sugerida: ${alert.suggested_action}`,
        timestamp: alert.created_at ?? '',
        metadata: compacta({
          status: alert.severity == null ? undefined : String(alert.severity),
        }),
      });
    });

    return events.sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime());
  }, [interactions, tasks, meetings, lifeEvents, crmAlerts, neuroHistory]);

  return {
    events: unifiedEvents,
    loading: interactionsLoading || tasksLoading || meetingsLoading || lifeEventsLoading || alertsLoading,
  };
}

