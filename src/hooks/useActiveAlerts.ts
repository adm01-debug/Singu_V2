import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';

export interface ActiveAlert {
  id: string;
  alert_type: string;
  contact_id: string | null;
  contact_name: string | null;
  company_id: string | null;
  company_name: string | null;
  days_inactive: number | null;
  last_interaction_date: string | null;
  severity: string | null;
  risk_score: number | null;
  recommended_actions: string[] | null;
  urgency_reason: string | null;
  status: string | null;
  detected_at: string | null;
  severity_label: string | null;
  type_label: string | null;
}

interface AlertRow {
  id: string;
  type: string | null;
  priority: string | null;
  status: string | null;
  title: string | null;
  message: string | null;
  description: string | null;
  contact_id: string | null;
  company_id: string | null;
  created_at: string | null;
  contacts: { full_name: string | null; first_name: string | null; last_name: string | null } | null;
  companies: { nome_crm: string | null; razao_social: string | null } | null;
}

// Montado com join para o tipo ser string larga: a string literal com dois embeds
// faz o parser de tipos do supabase-js estourar (TS2589 no typecheck do CI).
const COLUNAS_ALERTA = [
  'id', 'type', 'priority', 'status', 'title', 'message', 'description',
  'contact_id', 'company_id', 'created_at',
  'contacts(full_name, first_name, last_name)',
  'companies(nome_crm, razao_social)',
].join(', ');

const SEVERITY_LABELS: Record<string, string> = {
  critical: '🔴 CRÍTICO',
  high: '🟠 ALTO',
  medium: '🟡 MÉDIO',
  low: '🟢 BAIXO',
};

const TYPE_LABELS: Record<string, string> = {
  contact_inactive: '😴 Contato Inativo',
  company_inactive: '🏢 Empresa Inativa',
  deal_stalled: '⏸️ Negócio Parado',
  engagement_drop: '📉 Queda de Engajamento',
  at_risk: '⚠️ Cliente em Risco',
  relationship_risk: '🤝 Risco de Relacionamento',
  closing_score: '🎯 Score de Fechamento',
};

function nomeDoContato(c: AlertRow['contacts']): string | null {
  if (!c) return null;
  const composto = [c.first_name, c.last_name].filter(Boolean).join(' ').trim();
  return c.full_name?.trim() || composto || null;
}

export function useActiveAlerts() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['active-alerts', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<ActiveAlert[]> => {
      const agora = new Date().toISOString();
      const { data, error } = await supabase
        .from('alerts')
        .select(COLUNAS_ALERTA)
        .eq('user_id', user!.id)
        .eq('dismissed', false)
        .or(`expires_at.is.null,expires_at.gt.${agora}`)
        .or(`snoozed_until.is.null,snoozed_until.lt.${agora}`)
        .order('created_at', { ascending: false })
        .range(0, 19);
      if (error) throw error;

      return ((data ?? []) as unknown as AlertRow[]).map((a) => ({
        id: a.id,
        alert_type: a.type ?? '',
        contact_id: a.contact_id,
        contact_name: nomeDoContato(a.contacts),
        company_id: a.company_id,
        company_name: a.companies?.nome_crm || a.companies?.razao_social || null,
        days_inactive: null,
        last_interaction_date: null,
        severity: a.priority,
        risk_score: null,
        recommended_actions: null,
        urgency_reason: a.message || a.description || null,
        status: a.status,
        detected_at: a.created_at,
        severity_label: a.priority ? SEVERITY_LABELS[a.priority] ?? null : null,
        type_label: a.type ? TYPE_LABELS[a.type] ?? a.title ?? null : null,
      }));
    },
    staleTime: 5 * 60 * 1000,
    gcTime: 10 * 60 * 1000,
  });
}
