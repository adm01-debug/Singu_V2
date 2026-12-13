import { useQuery } from '@tanstack/react-query';
import { useCallback, useEffect, useState } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';

interface ClosingScoreAlert {
  id: string;
  contact_id: string;
  contact_name: string;
  current_score: number;
  previous_score: number | null;
  change_type: string;
  created_at: string;
}

interface ScoreAlertRow {
  contact_id: string;
  contact_name: string | null;
  closing_score: number | null;
  previous_score: number | null;
  score_change: number | null;
  measured_at: string | null;
  priority: number | null;
  action_alert: string | null;
}

const DISMISSED_KEY = 'closing-score-alerts:dismissed';

function readDismissed(userId: string | undefined): string[] {
  if (!userId) return [];
  try {
    const raw = localStorage.getItem(`${DISMISSED_KEY}:${userId}`);
    return raw ? (JSON.parse(raw) as string[]) : [];
  } catch {
    return [];
  }
}

function writeDismissed(userId: string | undefined, ids: string[]) {
  if (!userId) return;
  try {
    localStorage.setItem(`${DISMISSED_KEY}:${userId}`, JSON.stringify(ids));
  } catch (error) {
    logger.error('Error persisting dismissed closing score alerts:', { error });
  }
}

/** Só entra na lista o contato que realmente pede ação. */
function deservesAlert(row: ScoreAlertRow): boolean {
  const score = row.closing_score ?? 0;
  const change = row.score_change ?? 0;
  if (change <= -10) return true;
  if (score >= 80 && change >= 10) return true;
  return score < 40 || (row.priority ?? 4) <= 2;
}

function changeType(row: ScoreAlertRow): string {
  const score = row.closing_score ?? 0;
  const change = row.score_change ?? 0;
  if (change > 0) return score >= 60 ? 'improved_to_high' : 'improved';
  if (score < 20) return 'dropped_to_very_low';
  return 'dropped';
}

/**
 * Alertas de Closing Score lidos de `vw_closing_score_alerts`, a mesma fonte que o
 * card da ficha do contato usa (`useClosingScoreAlertsView`).
 *
 * A tabela `alerts` não serve para isso: nenhuma rotina grava `type='closing_score'`
 * (o CHECK de `alerts.type` nem aceita esse valor), então a lista ficava vazia para
 * sempre. O histórico de score é gravado por `calculate_closing_score`, e é disso que
 * a view lê.
 */
export function useClosingScoreAlerts() {
  const { user } = useAuth();
  const [dismissedIds, setDismissedIds] = useState<string[]>(() => readDismissed(user?.id));

  useEffect(() => {
    setDismissedIds(readDismissed(user?.id));
  }, [user?.id]);

  const { data: rows = [], isLoading: loading, refetch } = useQuery({
    queryKey: ['closing-score-alerts', user?.id],
    queryFn: async () => {
      if (!user) return [];
      const { data, error } = await supabase
        .from('vw_closing_score_alerts')
        .select('contact_id, contact_name, closing_score, previous_score, score_change, measured_at, priority, action_alert')
        .not('contact_id', 'is', null)
        .order('score_change', { ascending: true })
        .limit(50);
      if (error) throw error;
      return (data || []) as ScoreAlertRow[];
    },
    enabled: !!user,
    staleTime: 5 * 60 * 1000,
  });

  const alerts: ClosingScoreAlert[] = rows
    .filter(deservesAlert)
    .filter(row => !dismissedIds.includes(row.contact_id))
    .slice(0, 20)
    .map(row => ({
      id: row.contact_id,
      contact_id: row.contact_id,
      contact_name: row.contact_name || row.action_alert || 'Contato sem nome',
      current_score: row.closing_score ?? 0,
      previous_score: row.previous_score,
      change_type: changeType(row),
      created_at: row.measured_at || new Date().toISOString(),
    }));

  const dismissAlert = useCallback((id: string) => {
    setDismissedIds(prev => {
      const next = prev.includes(id) ? prev : [...prev, id];
      writeDismissed(user?.id, next);
      return next;
    });
  }, [user?.id]);

  const dismissAllAlerts = useCallback(() => {
    setDismissedIds(prev => {
      const next = [...new Set([...prev, ...rows.map(row => row.contact_id)])];
      writeDismissed(user?.id, next);
      return next;
    });
  }, [rows, user?.id]);

  return {
    alerts,
    loading,
    dismissAlert,
    dismissAllAlerts,
    refreshAlerts: () => { void refetch(); },
    probabilityLabels: { high: 'Alta', medium: 'Média', low: 'Baixa', very_low: 'Muito Baixa' },
  };
}
