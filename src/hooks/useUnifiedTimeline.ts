import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useInteractions } from './useInteractions';
import { useContactTasks } from './useContactTasks';
import { useContactMeetings } from './useContactMeetings';
import { useAuth } from '@/hooks/useAuth';
import { useMemo } from 'react';

export type UnifiedEventType = 'message' | 'call' | 'meeting' | 'note' | 'task' | 'event' | 'score_change' | 'stage_change' | 'alert' | 'neuro_update';

export interface UnifiedTimelineEvent {
  id: string;
  type: UnifiedEventType;
  subType?: string;
  title: string;
  content?: string;
  timestamp: string;
  metadata?: Record<string, unknown>;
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
        metadata: toMetadata({
          sentiment: it.sentiment,
          duration: it.duration,
          initiated_by: it.initiated_by,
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
        metadata: {
          status: t.status,
          priority: t.priority,
          due_date: t.due_date,
        },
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
        metadata: {
          status: m.status,
          type: m.meeting_type,
          duration: m.duration_minutes,
        },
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
        metadata: {
          recurring: le.recurring,
        },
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
        metadata: toMetadata({
          dominance: nh.dominance_data,
          empathy: nh.empathy_score,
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
        metadata: toMetadata({
          severity: alert.severity,
          is_resolved: alert.is_resolved,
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

