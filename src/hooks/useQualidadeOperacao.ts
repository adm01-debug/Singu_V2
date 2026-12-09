import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import type { Json } from '@/integrations/supabase/types';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import { mensagemDeErro } from '@/hooks/useQualidadeCadastro';
import {
  validarAtualizacaoRealizado,
  validarBriefing,
  validarResolucaoSla,
  validarUsuarioMetas,
} from '@/hooks/qualidadeCadastro.regras';

function falhar(contexto: string, fallback: string) {
  return (erro: unknown) => {
    if (!(erro instanceof ErroDeRegra)) logger.error(contexto, erro);
    toast.error(mensagemDeErro(erro, fallback));
  };
}

function lerObjeto(valor: Json | null): Record<string, Json | undefined> {
  return valor && typeof valor === 'object' && !Array.isArray(valor) ? valor : {};
}

export interface BriefingGerado {
  briefing_id: string;
  contact_name: string;
  company_name: string | null;
  disc_profile: string | null;
  approach_tips: string[];
  rapport_points: string[];
  key_questions: string[];
  anticipated_objections: string[];
  recommended_approach: string;
}

/** Atenção: cada chamada GRAVA um novo briefing em pre_contact_briefings. */
export function useGerarBriefing() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: { contatoId: string; tipo: string }): Promise<BriefingGerado> => {
      const v = validarBriefing({ contatoId: entrada.contatoId, usuarioId: user?.id, tipo: entrada.tipo });
      const { data, error } = await supabase.rpc('generate_pre_contact_briefing', {
        p_contact_id: v.contatoId,
        p_contact_type: v.tipo,
        p_user_id: v.usuarioId,
      });
      if (error) throw error;
      const linha = data?.[0];
      if (!linha) throw new ErroDeRegra('O briefing não foi gerado: tente novamente.');
      return linha;
    },
    onSuccess: () => {
      toast.success('Briefing gerado e salvo.');
      void qc.invalidateQueries({ queryKey: ['pre-contact-briefings'] });
    },
    onError: falhar('Erro ao gerar briefing', 'Não foi possível gerar o briefing.'),
  });
}

export interface SugestaoRapport {
  contact_id: string;
  rapport_score: number;
  mirroring_tips: string[];
  shared_interests: Json;
  conversation_starters: string[];
  topics_to_avoid: string[];
}

export function useSugestoesRapport() {
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (contatoId: string): Promise<SugestaoRapport> => {
      const usuarioId = validarUsuarioMetas(user?.id);
      const { data, error } = await supabase.rpc('generate_rapport_suggestions', {
        p_contact_id: contatoId,
        p_user_id: usuarioId,
      });
      if (error) throw error;
      const linha = data?.[0];
      if (!linha) throw new ErroDeRegra('Sem sugestões de rapport para este contato.');
      return linha;
    },
    onError: falhar('Erro ao gerar sugestões de rapport', 'Não foi possível gerar as sugestões.'),
  });
}

export interface ViolacaoSla {
  id: string;
  entity_type: string;
  expected_at: string;
  escalation_level: number | null;
}

export function useViolacoesSlaAbertas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['qualidade-cadastro', 'sla-abertas', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<ViolacaoSla[]> => {
      const { data, error } = await supabase
        .from('sla_violations')
        .select('id, entity_type, expected_at, escalation_level')
        .eq('user_id', user?.id ?? '')
        .eq('is_resolved', false)
        .order('expected_at')
        .limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useResolverViolacaoSla() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (violacaoId: string) => {
      const id = validarResolucaoSla(violacaoId);
      const { data, error } = await supabase.rpc('resolve_sla_violation', { p_violation_id: id });
      if (error) throw error;
      if (!data) throw new ErroDeRegra('Violação não encontrada.');
      return id;
    },
    onSuccess: () => {
      toast.success('Violação de SLA resolvida.');
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'sla-abertas'] });
      void qc.invalidateQueries({ queryKey: ['sla-violations'] });
    },
    onError: falhar('Erro ao resolver violação de SLA', 'Não foi possível resolver a violação.'),
  });
}

export interface PrevisaoVendas {
  id: string;
  forecast_month: string;
  predicted_value: number | null;
  actual_value: number | null;
}

export function usePrevisoesVendas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['qualidade-cadastro', 'previsoes', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<PrevisaoVendas[]> => {
      const { data, error } = await supabase
        .from('sales_forecasts')
        .select('id, forecast_month, predicted_value, actual_value')
        .eq('user_id', user?.id ?? '')
        .order('forecast_month', { ascending: false })
        .limit(24);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useAtualizarRealizadoPrevisao(mesesComPrevisao: ReadonlyArray<string>) {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (mes: string) => {
      const v = validarAtualizacaoRealizado({ mes, usuarioId: user?.id, mesesComPrevisao });
      const { data, error } = await supabase.rpc('update_forecast_actual', {
        p_month: v.mes,
        p_user_id: v.usuarioId,
      });
      if (error) throw error;
      const r = lerObjeto(data);
      return typeof r.actual_value === 'number' ? r.actual_value : 0;
    },
    onSuccess: () => {
      toast.success('Valor realizado da previsão atualizado.');
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'previsoes'] });
      void qc.invalidateQueries({ queryKey: ['sales-forecasts'] });
    },
    onError: falhar('Erro ao atualizar previsão', 'Não foi possível atualizar o realizado.'),
  });
}

export interface MetaUsuario {
  id: string;
  goal_type: string;
  period_end: string;
  target_value: number;
  current_value: number | null;
  is_achieved: boolean | null;
}

export function useMetasUsuario() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['qualidade-cadastro', 'metas', user?.id],
    enabled: !!user,
    queryFn: async (): Promise<MetaUsuario[]> => {
      const { data, error } = await supabase
        .from('user_goals')
        .select('id, goal_type, period_end, target_value, current_value, is_achieved')
        .eq('user_id', user?.id ?? '')
        .gte('period_end', new Date().toISOString().slice(0, 10))
        .order('period_end');
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useRecalcularMetas() {
  const { user } = useAuth();
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async () => {
      const usuarioId = validarUsuarioMetas(user?.id);
      const { data, error } = await supabase.rpc('calculate_goal_progress', { p_user_id: usuarioId });
      if (error) throw error;
      const r = lerObjeto(data);
      return typeof r.goals_updated === 'number' ? r.goals_updated : 0;
    },
    onSuccess: (atualizadas) => {
      toast.success(atualizadas > 0 ? `${atualizadas} meta(s) atualizada(s).` : 'Nenhuma meta mudou de valor.');
      void qc.invalidateQueries({ queryKey: ['qualidade-cadastro', 'metas'] });
      void qc.invalidateQueries({ queryKey: ['user-goals'] });
    },
    onError: falhar('Erro ao recalcular metas', 'Não foi possível recalcular as metas.'),
  });
}
