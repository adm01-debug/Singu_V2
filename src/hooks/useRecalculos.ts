import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { logger } from '@/lib/logger';
import {
  BUSCA_MIN_CARACTERES,
  mensagemDeErroRecalculo,
  resumoScore,
  termoDeBuscaSeguro,
  validarLimiteLote,
  validarMesesPrevisao,
  resumoConsolidacaoRfm,
  ehPeriodoRfm,
  type ModoScore,
  type PeriodoRfm,
} from '@/hooks/recalculos.regras';

/** Retorno de uma rotina: o valor devolvido pela RPC e o tempo gasto, para o ResultadoRotina. */
export interface ExecucaoRotina { resultado: unknown; ms: number }

export function falhaDeRotina(acao: string) {
  return (e: unknown) => {
    logger.error(`[recalculos] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : mensagemDeErroRecalculo(e));
  };
}

async function cronometrar(chamada: () => PromiseLike<{ data: unknown; error: unknown }>): Promise<ExecucaoRotina> {
  const t0 = performance.now();
  const { data, error } = await chamada();
  if (error) throw error;
  return { resultado: data, ms: Math.round(performance.now() - t0) };
}

/** Score de leads em lote: update_all_lead_scores / recalculate_all_lead_scores / batch_recalculate_lead_scores. */
export function useRecalcularScoreLeads() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ modo, limite }: { modo: ModoScore; limite: string }) => {
      const erro = validarLimiteLote(limite);
      if (erro) throw new ErroDeRegra(erro);
      const n = Number(limite);
      const exec = await cronometrar(() => {
        if (modo === 'desatualizados') return supabase.rpc('update_all_lead_scores', { p_limit: n });
        if (modo === 'mais_antigos') return supabase.rpc('recalculate_all_lead_scores', { p_batch_size: n });
        return supabase.rpc('batch_recalculate_lead_scores', { p_limit: n });
      });
      return { ...exec, modo };
    },
    onSuccess: ({ modo, resultado }) => {
      toast.success(resumoScore(modo, resultado));
      void qc.invalidateQueries({ queryKey: ['companies'] });
      void qc.invalidateQueries({ queryKey: ['company'] });
      void qc.invalidateQueries({ queryKey: ['lead-score'] });
    },
    onError: falhaDeRotina('recalcular o score dos leads'),
  });
}

/** recalculate_rfm_for_company: recência/frequência/valor de uma empresa da carteira do usuário. */
export function useRecalcularRfmEmpresa() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (empresaId: string) => {
      if (!empresaId) throw new ErroDeRegra('Escolha a empresa.');
      return cronometrar(() => supabase.rpc('recalculate_rfm_for_company', { p_company_id: empresaId }));
    },
    onSuccess: () => {
      toast.success('RFM da empresa recalculado.');
      void qc.invalidateQueries({ queryKey: ['company_rfm_scores'] });
    },
    onError: falhaDeRotina('recalcular o RFM da empresa'),
  });
}

/** recalcular_rfm_metrics: consolida as análises RFM do período em rfm_metrics (segmentos, média, receita). */
export function useConsolidarMetricasRfm() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (periodo: PeriodoRfm) => {
      if (!user?.id) throw new ErroDeRegra('Faça login para consolidar.');
      if (!ehPeriodoRfm(periodo)) throw new ErroDeRegra('Escolha o período.');
      const exec = await cronometrar(() => supabase.rpc('recalcular_rfm_metrics', { _user_id: user.id, _periodo: periodo }));
      return { ...exec, periodo };
    },
    onSuccess: ({ resultado, periodo }) => {
      toast.success(resumoConsolidacaoRfm(resultado, periodo));
      void qc.invalidateQueries({ queryKey: ['rfm-metrics'] });
    },
    onError: falhaDeRotina('consolidar as métricas RFM'),
  });
}

/** update_user_goals_progress: reapura as metas do usuário no período corrente. */
export function useAtualizarProgressoMetas() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      if (!user) throw new ErroDeRegra('Faça login para atualizar suas metas.');
      return cronometrar(() => supabase.rpc('update_user_goals_progress', { p_user_id: user.id }));
    },
    onSuccess: ({ resultado }) => {
      toast.success(`${Number(resultado ?? 0)} meta(s) reapurada(s).`);
      void qc.invalidateQueries({ queryKey: ['metas-pessoais'] });
    },
    onError: falhaDeRotina('atualizar o progresso das metas'),
  });
}

/** generate_pipeline_forecast: previsão ponderada do funil por mês (grava/atualiza sales_forecasts). */
export function useGerarPrevisaoPipeline() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (meses: string) => {
      if (!user) throw new ErroDeRegra('Faça login para gerar a previsão.');
      const erro = validarMesesPrevisao(meses);
      if (erro) throw new ErroDeRegra(erro);
      return cronometrar(() => supabase.rpc('generate_pipeline_forecast', { p_user_id: user.id, p_months_ahead: Number(meses) }));
    },
    onSuccess: () => {
      toast.success('Previsão do funil atualizada.');
      void qc.invalidateQueries({ queryKey: ['sales-forecasts'] });
      void qc.invalidateQueries({ queryKey: ['forecast-periods'] });
    },
    onError: falhaDeRotina('gerar a previsão do funil'),
  });
}

/** evaluate_alert_rules: só leitura; roda sob demanda (refetch). */
export function useAvaliarRegrasAlerta() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['recalculos-regras-alerta', user?.id],
    enabled: false,
    retry: false,
    queryFn: async (): Promise<ExecucaoRotina> => {
      if (!user) throw new ErroDeRegra('Faça login para avaliar suas regras.');
      return cronometrar(() => supabase.rpc('evaluate_alert_rules', { p_user_id: user.id }));
    },
  });
}

export interface OpcaoBusca { id: string; rotulo: string }

/** Empresas da carteira do usuário (a rotina de RFM só aceita empresas dele). */
export function useBuscaEmpresas(termo: string) {
  const { user } = useAuth();
  const t = termoDeBuscaSeguro(termo);
  return useQuery({
    queryKey: ['recalculos-busca-empresas', user?.id, t],
    enabled: !!user && t.length >= BUSCA_MIN_CARACTERES,
    queryFn: async (): Promise<OpcaoBusca[]> => {
      if (!user) return [];
      const { data, error } = await supabase.from('companies')
        .select('id, razao_social, nome_fantasia')
        .eq('user_id', user.id).is('deleted_at', null)
        .or(`razao_social.ilike.%${t}%,nome_fantasia.ilike.%${t}%`)
        .order('razao_social').limit(20);
      if (error) throw error;
      return (data ?? []).map((c) => ({ id: c.id, rotulo: c.nome_fantasia || c.razao_social || 'Empresa sem nome' }));
    },
  });
}
