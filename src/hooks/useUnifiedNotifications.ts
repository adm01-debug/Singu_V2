import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';

export type UnifiedNotification = {
  id: string;
  source: 'persisted' | 'alert' | 'churn' | 'nps' | 'task';
  priority: 'low' | 'medium' | 'high' | 'critical';
  title: string;
  description?: string | null;
  href: string;
  createdAt: string;
  /** id real na tabela notifications; só vem preenchido quando source === 'persisted'. */
  notificationId?: string;
};

const PRIORITY_RANK: Record<UnifiedNotification['priority'], number> = {
  critical: 4, high: 3, medium: 2, low: 1,
};

/** type da tabela notifications (CHECK notifications_type_check) → prioridade exibida no sino. */
const PRIORIDADE_POR_TIPO: Record<string, UnifiedNotification['priority']> = {
  error: 'critical',
  action_required: 'high',
  warning: 'high',
  info: 'medium',
  success: 'low',
};

const CHAVE_LISTA = 'notificacoes-lista';

function destinoDaNotificacao(
  actionUrl: string | null,
  entityType: string | null,
  entityId: string | null,
): string {
  if (actionUrl) return actionUrl;
  if (entityId && entityType === 'contact') return `/contatos/${entityId}`;
  if (entityId && entityType === 'company') return `/empresas/${entityId}`;
  return '/notificacoes';
}

export function useUnifiedNotifications() {
  const { user } = useAuth();
  const queryClient = useQueryClient();
  const uid = user?.id;

  const query = useQuery({
    queryKey: ['unified-notifications', uid],
    enabled: !!uid,
    staleTime: 30_000,
    refetchInterval: 60_000,
    refetchOnWindowFocus: false,
    queryFn: async (): Promise<UnifiedNotification[]> => {
      const [persistidasRes, alertsRes, churnRes, npsRes] = await Promise.all([
        supabase.from('notifications')
          .select('id, type, title, message, action_url, entity_type, entity_id, created_at')
          .eq('user_id', uid as string)
          .eq('is_read', false)
          .order('created_at', { ascending: false })
          .limit(30),
        supabase.from('alerts')
          .select('id, title, description, priority, contact_id, action_url, created_at')
          .eq('user_id', uid as string)
          .eq('dismissed', false)
          .order('created_at', { ascending: false })
          .limit(20),
        supabase.from('churn_risk_scores')
          .select('id, contact_id, risk_level, risk_score, analyzed_at')
          .eq('user_id', uid as string)
          .in('risk_level', ['high', 'critical'])
          .order('risk_score', { ascending: false })
          .limit(10),
        supabase.from('csat_surveys')
          .select('id, contact_id, channel, sent_at, created_at, expires_at, status')
          .eq('user_id', uid as string)
          .eq('survey_type', 'nps')
          .in('status', ['pending', 'sent'])
          .order('created_at', { ascending: false })
          .limit(10),
      ]);

      const items: UnifiedNotification[] = [];

      (persistidasRes.data ?? []).forEach((n) => {
        items.push({
          id: `notificacao-${n.id}`,
          source: 'persisted',
          priority: PRIORIDADE_POR_TIPO[n.type] ?? 'medium',
          title: n.title,
          description: n.message,
          href: destinoDaNotificacao(n.action_url, n.entity_type, n.entity_id),
          createdAt: n.created_at ?? '',
          notificationId: n.id,
        });
      });

      (alertsRes.data ?? []).forEach((a) => {
        items.push({
          id: `alert-${a.id}`,
          source: 'alert',
          priority: ((a.priority as UnifiedNotification['priority']) ?? 'medium'),
          title: a.title,
          description: a.description,
          href: a.action_url || (a.contact_id ? `/contatos/${a.contact_id}` : '/notificacoes'),
          createdAt: a.created_at ?? '',
        });
      });

      (churnRes.data ?? []).forEach((c) => {
        items.push({
          id: `churn-${c.id}`,
          source: 'churn',
          priority: c.risk_level === 'critical' ? 'critical' : 'high',
          title: `Risco de churn ${c.risk_level === 'critical' ? 'crítico' : 'alto'} (${c.risk_score})`,
          description: 'Contato com sinais fortes de evasão. Acione retenção.',
          href: `/contatos/${c.contact_id}`,
          createdAt: c.analyzed_at,
        });
      });

      (npsRes.data ?? []).forEach((s) => {
        items.push({
          id: `nps-${s.id}`,
          source: 'nps',
          priority: 'low',
          title: 'Pesquisa NPS pendente',
          description: s.status === 'pending'
            ? 'Link criado; compartilhe a pesquisa com o contato.'
            : `Aguardando resposta via ${s.channel ?? 'canal'}.`,
          href: '/nps',
          createdAt: s.sent_at ?? s.created_at,
        });
      });

      return items.sort((a, b) => {
        const p = PRIORITY_RANK[b.priority] - PRIORITY_RANK[a.priority];
        if (p !== 0) return p;
        return new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime();
      });
    },
  });

  const invalidar = () => {
    void queryClient.invalidateQueries({ queryKey: ['unified-notifications'] });
    void queryClient.invalidateQueries({ queryKey: [CHAVE_LISTA] });
  };

  const marcarLida = useMutation({
    mutationFn: async (notificationId: string): Promise<boolean> => {
      if (!uid) throw new Error('Sessão sem usuário autenticado.');
      const { data, error } = await supabase.rpc('mark_notification_read', {
        p_notification_id: notificationId,
        p_user_id: uid,
      });
      if (error) throw error;
      return data === true;
    },
    onSuccess: invalidar,
    onError: (erro) => {
      logger.error('Falha ao marcar notificação como lida pelo sino', { erro });
      toast.error('Não foi possível marcar a notificação como lida.');
    },
  });

  const marcarTodasLidas = useMutation({
    mutationFn: async (): Promise<number> => {
      if (!uid) throw new Error('Sessão sem usuário autenticado.');
      const { data, error } = await supabase.rpc('mark_all_notifications_read', { p_user_id: uid });
      if (error) throw error;
      return typeof data === 'number' ? data : 0;
    },
    onSuccess: (total) => {
      toast.success(total === 1 ? '1 notificação marcada como lida.' : `${total} notificações marcadas como lidas.`);
      invalidar();
    },
    onError: (erro) => {
      logger.error('Falha ao marcar todas as notificações como lidas pelo sino', { erro });
      toast.error('Não foi possível marcar as notificações como lidas.');
    },
  });

  const items = query.data ?? [];
  const persistidas = items.filter((i) => i.source === 'persisted');

  return {
    items,
    count: items.length,
    criticalCount: items.filter(i => i.priority === 'critical' || i.priority === 'high').length,
    persistidasNaoLidas: persistidas.length,
    isLoading: query.isLoading,
    refetch: query.refetch,
    marcarComoLida: marcarLida.mutate,
    marcandoComoLida: marcarLida.isPending ? marcarLida.variables : undefined,
    marcarTodasComoLidas: marcarTodasLidas.mutate,
    marcandoTodas: marcarTodasLidas.isPending,
  };
}
