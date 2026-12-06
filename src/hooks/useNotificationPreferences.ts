import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { parseApiError } from '@/lib/errorMessages';

export type Urgency = 'critical' | 'high' | 'normal' | 'low';
export type DigestMode = 'immediate' | 'hourly' | 'daily';
export type Channel = 'in_app' | 'email' | 'push' | 'whatsapp';

export interface NotificationPreferences {
  user_id: string;
  quiet_hours_start: number;
  quiet_hours_end: number;
  weekend_silence: boolean;
  enabled_channels: Channel[];
  min_urgency_email: Urgency;
  min_urgency_push: Urgency;
  digest_mode: DigestMode;
}

const DEFAULTS: Omit<NotificationPreferences, 'user_id'> = {
  quiet_hours_start: 22,
  quiet_hours_end: 8,
  weekend_silence: false,
  enabled_channels: ['in_app'],
  min_urgency_email: 'high',
  min_urgency_push: 'critical',
  digest_mode: 'immediate',
};

const URGENCY_RANK: Record<Urgency, number> = { critical: 3, high: 2, normal: 1, low: 0 };

/** Severidade do alerta (tabela `alerts`) → urgência das preferências. */
export function severityToUrgency(severity?: string | null): Urgency {
  switch ((severity ?? '').toLowerCase()) {
    case 'critical':
    case 'urgent':
    case 'alta':
    case 'high':
      return 'high';
    case 'low':
    case 'baixa':
      return 'low';
    case 'normal':
    case 'medium':
    case 'media':
    case 'média':
      return 'normal';
    default:
      return 'normal';
  }
}

/**
 * Decide se uma notificação deve aparecer agora (PD-9.1/PD-9.5).
 * Respeita canal `in_app`, quiet hours (janela que cruza a meia-noite) e
 * silêncio de fim de semana. Críticos nunca são silenciados.
 */
export function isWithinDeliveryWindow(
  prefs: Pick<NotificationPreferences, 'quiet_hours_start' | 'quiet_hours_end' | 'weekend_silence' | 'enabled_channels'>,
  now: Date = new Date(),
): boolean {
  if (!prefs.enabled_channels?.includes('in_app')) return false;
  const start = prefs.quiet_hours_start;
  const end = prefs.quiet_hours_end;
  if (typeof start === 'number' && typeof end === 'number' && start !== end) {
    const hour = now.getHours();
    const inQuiet = start < end ? hour >= start && hour < end : hour >= start || hour < end;
    if (inQuiet) return false;
  }
  if (prefs.weekend_silence) {
    const day = now.getDay();
    if (day === 0 || day === 6) return false;
  }
  return true;
}

/** Maior urgência entre as preferências de quiet hours e a severidade do item. */
export function shouldDeliver(
  prefs: Pick<NotificationPreferences, 'quiet_hours_start' | 'quiet_hours_end' | 'weekend_silence' | 'enabled_channels'>,
  urgency: Urgency,
  now: Date = new Date(),
): boolean {
  if (URGENCY_RANK[urgency] >= URGENCY_RANK.critical) return true;
  // 'high' = alerta que precisa de ação: atravessa o silêncio noturno/fim de semana.
  if (URGENCY_RANK[urgency] >= URGENCY_RANK.high) return prefs.enabled_channels?.includes('in_app') ?? false;
  return isWithinDeliveryWindow(prefs, now);
}

export function useNotificationPreferences() {
  const { user } = useAuth();
  const qc = useQueryClient();

  const query = useQuery({
    queryKey: ['notification-preferences', user?.id],
    enabled: !!user?.id,
    staleTime: 60_000,
    queryFn: async (): Promise<NotificationPreferences> => {
      const { data, error } = await supabase
        .from('notification_preferences')
        .select('user_id, quiet_hours_start, quiet_hours_end, weekend_silence, enabled_channels, min_urgency_email, min_urgency_push, digest_mode')
        .eq('user_id', user!.id)
        .maybeSingle();
      if (error) throw error;
      if (!data) return { user_id: user!.id, ...DEFAULTS };
      return {
        user_id: data.user_id,
        quiet_hours_start: data.quiet_hours_start,
        quiet_hours_end: data.quiet_hours_end,
        weekend_silence: data.weekend_silence,
        enabled_channels: (data.enabled_channels ?? ['in_app']) as Channel[],
        min_urgency_email: data.min_urgency_email as Urgency,
        min_urgency_push: data.min_urgency_push as Urgency,
        digest_mode: data.digest_mode as DigestMode,
      };
    },
  });

  const save = useMutation({
    mutationFn: async (patch: Partial<Omit<NotificationPreferences, 'user_id'>>) => {
      if (!user?.id) throw new Error('Sem sessão');
      const current = query.data ?? { user_id: user.id, ...DEFAULTS };
      const next = { ...current, ...patch, user_id: user.id };
      const { error } = await supabase.from('notification_preferences').upsert(next, { onConflict: 'user_id' });
      if (error) throw error;
      return next;
    },
    onSuccess: (next) => {
      qc.setQueryData(['notification-preferences', user?.id], next);
      toast.success('Preferências atualizadas');
    },
    onError: (e: unknown) => toast.error(parseApiError(e)),
  });

  return { ...query, save };
}

/** Preferências prontas para o filtro do sino; enquanto não carregam, nada é silenciado. */
export function useNotificationDelivery() {
  const prefs = useNotificationPreferences();
  const data = prefs.data;
  const accepts = (urgency: Urgency, now: Date = new Date()) =>
    !data || shouldDeliver(data, urgency, now);
  return { accepts, isLoading: prefs.isLoading };
}
