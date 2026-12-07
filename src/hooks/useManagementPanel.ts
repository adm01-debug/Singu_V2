import { useQuery } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { useIsAdmin } from '@/hooks/useIsAdmin';

export interface ExecutiveKpis {
  revenueMtd: number;
  revenueYtd: number;
  pipelineValue: number;
  dealsWonMtd: number;
  totalDealsOpen: number;
  winRate: number | null;
  avgDealCycleDays: number | null;
  totalCompanies: number;
  totalContacts: number;
  activeUsers: number;
  interactionsMtd: number;
}

export interface MonthClosingProjection {
  mesAtual: string;
  diasPassados: number;
  diasRestantes: number;
  valorRealizado: number;
  taxaDiaria: number;
  projecaoFinal: number;
  clientesNoMes: number;
  empresasNoMes: number;
}

export interface RevenueForecastMonth {
  mes: string;
  valorProjetado: number | null;
}

export interface RevenueForecast {
  metodologia: string;
  mediaMensalHistorica: number | null;
  totalProjetado: number | null;
  meses: RevenueForecastMonth[];
}

export interface TeamQuotaRow {
  user_name: string;
  quota: number;
  achieved: number;
  pct_achieved: number;
  status: string;
}

export interface BottleneckRow {
  stage: string;
  stuck_deals: number;
  avg_days_stuck: number;
  total_value: number;
}

type Obj = Record<string, unknown>;

function asObj(v: unknown): Obj {
  return v && typeof v === 'object' && !Array.isArray(v) ? (v as Obj) : {};
}

function num(v: unknown): number {
  const n = typeof v === 'number' ? v : Number(v);
  return Number.isFinite(n) ? n : 0;
}

function numOrNull(v: unknown): number | null {
  if (v === null || v === undefined) return null;
  const n = typeof v === 'number' ? v : Number(v);
  return Number.isFinite(n) ? n : null;
}

/** O retorno de get_executive_kpis é `Json`: normaliza para números, sem deixar `undefined` chegar à tela. */
export function parseExecutiveKpis(raw: unknown): ExecutiveKpis {
  const o = asObj(raw);
  return {
    revenueMtd: num(o.revenue_mtd),
    revenueYtd: num(o.revenue_ytd),
    pipelineValue: num(o.pipeline_value),
    dealsWonMtd: num(o.deals_won_mtd),
    totalDealsOpen: num(o.total_deals_open),
    winRate: numOrNull(o.win_rate),
    avgDealCycleDays: numOrNull(o.avg_deal_cycle_days),
    totalCompanies: num(o.total_companies),
    totalContacts: num(o.total_contacts),
    activeUsers: num(o.active_users),
    interactionsMtd: num(o.interactions_mtd),
  };
}

export function parseMonthClosing(raw: unknown): MonthClosingProjection {
  const o = asObj(raw);
  return {
    mesAtual: typeof o.mes_atual === 'string' ? o.mes_atual.trim() : '',
    diasPassados: num(o.dias_passados),
    diasRestantes: num(o.dias_restantes),
    valorRealizado: num(o.valor_realizado),
    taxaDiaria: num(o.taxa_diaria),
    projecaoFinal: num(o.projecao_final),
    clientesNoMes: num(o.clientes_no_mes),
    empresasNoMes: num(o.empresas_no_mes),
  };
}

export function parseRevenueForecast(raw: unknown): RevenueForecast {
  const o = asObj(raw);
  const lista = Array.isArray(o.projecao) ? o.projecao : [];
  return {
    metodologia: typeof o.metodologia === 'string' ? o.metodologia : '',
    mediaMensalHistorica: numOrNull(o.media_mensal_historica),
    totalProjetado: numOrNull(o.total_projetado),
    meses: lista.map((item) => {
      const m = asObj(item);
      return {
        mes: typeof m.mes === 'string' ? m.mes : '',
        valorProjetado: numOrNull(m.valor_projetado),
      };
    }),
  };
}

export function fmtMoeda(v: number | null | undefined): string {
  if (v === null || v === undefined) return '—';
  return `R$ ${Number(v).toLocaleString('pt-BR', { maximumFractionDigits: 0 })}`;
}

export function fmtMes(iso: string): string {
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('pt-BR', { month: 'long', year: 'numeric', timeZone: 'UTC' });
}

const STALE = 5 * 60_000;

/** Painel de gestão: só admin enxerga, e só então as consultas disparam. */
export function useManagementPanel() {
  const { user } = useAuth();
  const { isAdmin, isLoading: carregandoPapel } = useIsAdmin();
  const enabled = !!user && isAdmin;

  const kpis = useQuery({
    queryKey: ['gestao-kpis'],
    enabled,
    staleTime: STALE,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_executive_kpis');
      if (error) throw error;
      return parseExecutiveKpis(data);
    },
  });

  const fechamento = useQuery({
    queryKey: ['gestao-fechamento-mes'],
    enabled,
    staleTime: STALE,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_month_closing_projection');
      if (error) throw error;
      return parseMonthClosing(data);
    },
  });

  const previsao = useQuery({
    queryKey: ['gestao-previsao-receita'],
    enabled,
    staleTime: STALE,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_revenue_forecast', { p_months_ahead: 3 });
      if (error) throw error;
      return parseRevenueForecast(data);
    },
  });

  const metas = useQuery({
    queryKey: ['gestao-metas-equipe'],
    enabled,
    staleTime: STALE,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_team_quota_status');
      if (error) throw error;
      return (data ?? []) as TeamQuotaRow[];
    },
  });

  const gargalos = useQuery({
    queryKey: ['gestao-gargalos'],
    enabled,
    staleTime: STALE,
    queryFn: async () => {
      const { data, error } = await supabase.rpc('get_bottleneck_analysis');
      if (error) throw error;
      return (data ?? []) as BottleneckRow[];
    },
  });

  return { isAdmin, carregandoPapel, kpis, fechamento, previsao, metas, gargalos };
}
