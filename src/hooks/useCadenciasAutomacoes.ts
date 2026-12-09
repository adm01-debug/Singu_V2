import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { toast } from 'sonner';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { logger } from '@/lib/logger';
import { parseApiError } from '@/lib/errorMessages';
import type { CreateRuleData } from '@/hooks/useAutomationRules';
import {
  ErroDeRegra,
  montarCadencia,
  montarEventoWorkflow,
  montarRegraAutomacao,
  montarTarefaAgendada,
  validarInscricao,
  type CadenciaRascunho,
  type EventoEntrada,
  type InscricaoEntrada,
  type PassoCadenciaJson,
  type TarefaEntrada,
} from '@/hooks/cadenciasAutomacoesRegras';

const STALE = 60 * 1000;

export const CHAVES_CADENCIAS = {
  cadencias: ['cadencias-automacoes', 'cadencias'] as const,
  inscricoes: ['cadencias-automacoes', 'inscricoes'] as const,
  regras: ['cadencias-automacoes', 'regras'] as const,
  eventos: ['cadencias-automacoes', 'eventos'] as const,
  tarefas: ['cadencias-automacoes', 'tarefas'] as const,
};

// ===================== TIPOS DE LEITURA =====================

export interface CadenciaLinha {
  id: string;
  name: string;
  description: string | null;
  target_segment: string | null;
  is_active: boolean | null;
  created_at: string | null;
  passos: PassoCadenciaJson[];
}

export interface InscricaoLinha {
  id: string;
  cadence_id: string | null;
  company_id: string | null;
  contact_id: string | null;
  status: string | null;
  current_step: number | null;
  next_action_at: string | null;
  enrolled_at: string | null;
}

export interface RegraLinha {
  id: string;
  name: string;
  description: string | null;
  trigger_type: string;
  is_active: boolean;
  execution_count: number;
  created_at: string;
}

export interface EmpresaOpcao {
  id: string;
  nome: string;
}

export interface ContatoOpcao {
  id: string;
  nome: string;
}

export interface EventoLinha {
  id: string;
  company_id: string | null;
  title: string | null;
  created_at: string | null;
}

export interface TarefaLinha {
  id: string;
  company_id: string | null;
  title: string | null;
  data_agendada: string | null;
}

/** Lê o array `steps` (jsonb) com segurança: ignora itens que não tenham o formato esperado. */
export function lerPassos(steps: unknown): PassoCadenciaJson[] {
  if (!Array.isArray(steps)) return [];
  return steps.flatMap((s, i): PassoCadenciaJson[] => {
    if (s === null || typeof s !== 'object') return [];
    const o = s as Record<string, unknown>;
    const atraso = Number(o.delay_days ?? o.day ?? 0);
    return [{
      order: i + 1,
      channel: typeof o.channel === 'string' ? o.channel : 'note',
      title: typeof o.title === 'string' ? o.title : `Passo ${i + 1}`,
      delay_days: Number.isFinite(atraso) ? atraso : 0,
      day: Number.isFinite(atraso) ? atraso : 0,
    }];
  });
}

export function mensagemDeFalha(e: unknown): string {
  return e instanceof ErroDeRegra ? e.message : parseApiError(e);
}

function aoFalhar(contexto: string) {
  return (e: unknown) => {
    if (!(e instanceof ErroDeRegra)) logger.error(contexto, e);
    toast.error(mensagemDeFalha(e));
  };
}

// ===================== LEITURAS =====================

export function useCadencias() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVES_CADENCIAS.cadencias, user?.id],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<CadenciaLinha[]> => {
      const { data, error } = await supabase
        .from('sales_cadences')
        .select('id, name, description, target_segment, is_active, created_at, steps')
        .order('created_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return (data ?? []).map((c) => ({
        id: c.id,
        name: c.name,
        description: c.description,
        target_segment: c.target_segment,
        is_active: c.is_active,
        created_at: c.created_at,
        passos: lerPassos(c.steps),
      }));
    },
  });
}

export function useInscricoes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVES_CADENCIAS.inscricoes, user?.id],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<InscricaoLinha[]> => {
      const { data, error } = await supabase
        .from('cadence_enrollments')
        .select('id, cadence_id, company_id, contact_id, status, current_step, next_action_at, enrolled_at')
        .eq('user_id', user?.id ?? '')
        .order('enrolled_at', { ascending: false })
        .limit(200);
      if (error) throw error;
      return data ?? [];
    },
  });
}

export function useRegrasAutomacao() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVES_CADENCIAS.regras, user?.id],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<RegraLinha[]> => {
      const { data, error } = await supabase
        .from('automation_rules')
        .select('id, name, description, trigger_type, is_active, execution_count, created_at')
        .eq('user_id', user?.id ?? '')
        .order('created_at', { ascending: false })
        .limit(100);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Empresas da carteira do usuário (assert_company_access só libera as próprias). */
export function useEmpresasDoUsuario(termo: string) {
  const { user } = useAuth();
  const busca = termo.trim().replace(/[%,()]/g, ' ').trim();
  return useQuery({
    queryKey: ['cadencias-automacoes', 'empresas', user?.id, busca],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<EmpresaOpcao[]> => {
      let q = supabase
        .from('companies')
        .select('id, nome_crm, nome_fantasia')
        .eq('user_id', user?.id ?? '')
        .order('nome_crm', { ascending: true })
        .limit(50);
      if (busca.length >= 2) q = q.or(`nome_crm.ilike.%${busca}%,nome_fantasia.ilike.%${busca}%`);
      const { data, error } = await q;
      if (error) throw error;
      return (data ?? []).map((e) => ({ id: e.id, nome: e.nome_fantasia || e.nome_crm || 'Sem nome' }));
    },
  });
}

export function useNomesEmpresas(ids: string[]) {
  const unicos = Array.from(new Set(ids)).sort();
  return useQuery({
    queryKey: ['cadencias-automacoes', 'nomes-empresas', unicos],
    enabled: unicos.length > 0,
    staleTime: STALE,
    queryFn: async (): Promise<Record<string, string>> => {
      const { data, error } = await supabase
        .from('companies')
        .select('id, nome_crm, nome_fantasia')
        .in('id', unicos);
      if (error) throw error;
      return Object.fromEntries((data ?? []).map((e) => [e.id, e.nome_fantasia || e.nome_crm || 'Sem nome']));
    },
  });
}

export function useContatosDaEmpresa(empresaId: string) {
  return useQuery({
    queryKey: ['cadencias-automacoes', 'contatos', empresaId],
    enabled: !!empresaId,
    staleTime: STALE,
    queryFn: async (): Promise<ContatoOpcao[]> => {
      const { data, error } = await supabase
        .from('contacts')
        .select('id, full_name')
        .eq('company_id', empresaId)
        .is('deleted_at', null)
        .order('full_name', { ascending: true })
        .limit(100);
      if (error) throw error;
      return (data ?? []).map((c) => ({ id: c.id, nome: c.full_name || 'Sem nome' }));
    },
  });
}

/** Eventos gravados por trigger_workflow_event (source_system = 'workflow_engine'). */
export function useEventosWorkflow() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVES_CADENCIAS.eventos, user?.id],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<EventoLinha[]> => {
      const { data, error } = await supabase
        .from('interactions')
        .select('id, company_id, title, created_at')
        .eq('user_id', user?.id ?? '')
        .eq('source_system', 'workflow_engine')
        .order('created_at', { ascending: false })
        .limit(20);
      if (error) throw error;
      return data ?? [];
    },
  });
}

/** Tarefas gravadas por schedule_automated_task (canal 'sistema', título 'Tarefa: …', status agendado). */
export function useTarefasAgendadas() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [...CHAVES_CADENCIAS.tarefas, user?.id],
    enabled: !!user,
    staleTime: STALE,
    queryFn: async (): Promise<TarefaLinha[]> => {
      const { data, error } = await supabase
        .from('interactions')
        .select('id, company_id, title, data_agendada')
        .eq('user_id', user?.id ?? '')
        .eq('status', 'agendado')
        .eq('channel', 'sistema')
        .like('title', 'Tarefa: %')
        .order('data_agendada', { ascending: true })
        .limit(50);
      if (error) throw error;
      return data ?? [];
    },
  });
}

// ===================== MUTAÇÕES =====================

export function useCriarCadencia() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (rascunho: CadenciaRascunho) => {
      const payload = montarCadencia(rascunho);
      const { data, error } = await supabase.rpc('create_cadence', payload);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Cadência criada.');
      void qc.invalidateQueries({ queryKey: CHAVES_CADENCIAS.cadencias });
    },
    onError: aoFalhar('Erro ao criar cadência'),
  });
}

export function useInscreverNaCadencia() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: InscricaoEntrada) => {
      const payload = validarInscricao(entrada);
      const { data, error } = await supabase.rpc('enroll_in_cadence', payload);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Empresa inscrita na cadência.');
      void qc.invalidateQueries({ queryKey: CHAVES_CADENCIAS.inscricoes });
    },
    onError: aoFalhar('Erro ao inscrever na cadência'),
  });
}

export function useCriarRegraV2() {
  const qc = useQueryClient();
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (dados: CreateRuleData) => {
      const payload = montarRegraAutomacao(dados, user?.id);
      const { data, error } = await supabase.rpc('create_automation_rule_v2', payload);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Regra de automação criada.');
      void qc.invalidateQueries({ queryKey: CHAVES_CADENCIAS.regras });
      void qc.invalidateQueries({ queryKey: ['automation-rules'] });
    },
    onError: aoFalhar('Erro ao criar regra de automação'),
  });
}

export function useRegistrarEventoWorkflow() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: EventoEntrada) => {
      const payload = montarEventoWorkflow(entrada);
      const { data, error } = await supabase.rpc('trigger_workflow_event', payload);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Evento registrado no histórico da empresa.');
      void qc.invalidateQueries({ queryKey: CHAVES_CADENCIAS.eventos });
    },
    onError: aoFalhar('Erro ao registrar evento de workflow'),
  });
}

export function useAgendarTarefaAutomatica() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (entrada: TarefaEntrada) => {
      const payload = montarTarefaAgendada(entrada);
      const { data, error } = await supabase.rpc('schedule_automated_task', payload);
      if (error) throw error;
      return data;
    },
    onSuccess: () => {
      toast.success('Tarefa agendada.');
      void qc.invalidateQueries({ queryKey: CHAVES_CADENCIAS.tarefas });
    },
    onError: aoFalhar('Erro ao agendar tarefa'),
  });
}
