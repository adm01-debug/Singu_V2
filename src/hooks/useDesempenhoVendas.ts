import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/hooks/useAuth';
import { toast } from 'sonner';
import { logger } from '@/lib/logger';
import { ErroDeRegra } from '@/lib/erroDeRegra';
import {
  CANAIS,
  descreverErroDesempenho,
  validarMetas,
  validarMotivoDesfecho,
  validarPergunta,
  validarPreferencias,
  type Canal,
  type LinhaCategoria,
  type LinhaDesfecho,
  type LinhaEstagio,
  type LinhaExtratoXp,
  type LinhaPergunta,
  type PainelDesempenho,
  type Som,
} from '@/lib/vendas/xp';

/**
 * As 8 tabelas e as RPCs deste módulo nascem na migration 20261209174600 e
 * ainda não estão em `src/integrations/supabase/types.ts` (o arquivo é gerado
 * da produção, onde elas seguem em `_dormant` até o dono aplicar a migration).
 * Por isso o acesso usa o mesmo escape do repo: `from('<tabela>' as never)`
 * (ver src/hooks/useTeamDashboard.ts:54) e um runner de RPC por nome.
 */
type RpcRunner = (fn: string, args?: Record<string, unknown>) => Promise<{ data: unknown; error: { code?: string; message: string } | null }>;
const rpc: RpcRunner = (fn, args) => (supabase as unknown as { rpc: RpcRunner }).rpc(fn, args);

export const CHAVE_PAINEL = 'vendas-desempenho-painel';
export const CHAVE_EXTRATO = 'vendas-desempenho-extrato';
export const CHAVE_ESTAGIOS = 'vendas-negocio-estagios';
export const CHAVE_DESFECHOS = 'vendas-negocio-desfechos';
export const CHAVE_PERGUNTAS = 'vendas-negocio-perguntas';
export const CHAVE_CATEGORIAS = 'vendas-categorias';

export const LIMITE_LISTA = 50;

interface PainelRow {
  salesperson_id: string;
  nome: string | null;
  total_xp: number | null;
  nivel: number | null;
  xp_proximo_nivel: number | null;
  calls_goal: number | null;
  emails_goal: number | null;
  meetings_goal: number | null;
  linkedin_goal: number | null;
  whatsapp_goal: number | null;
  calls_hoje: number | null;
  emails_hoje: number | null;
  meetings_hoje: number | null;
  linkedin_hoje: number | null;
  whatsapp_hoje: number | null;
  sound_enabled: boolean | null;
  sound_volume: number | string | null;
  celebration_sound: string | null;
  notification_sound: string | null;
  conquistas: number | null;
  vendas_ganhas: number | null;
  vendas_perdidas: number | null;
}

function num(v: unknown, padrao = 0): number {
  const n = typeof v === 'string' ? Number(v) : typeof v === 'number' ? v : NaN;
  return Number.isFinite(n) ? n : padrao;
}

/** Converte a linha da RPC no formato que as regras puras usam. */
export function paraPainel(row: PainelRow): PainelDesempenho {
  return {
    salespersonId: row.salesperson_id,
    nome: row.nome ?? 'Vendedor',
    totalXp: num(row.total_xp),
    nivel: num(row.nivel, 1),
    xpProximoNivel: num(row.xp_proximo_nivel, 100),
    metas: {
      calls: num(row.calls_goal), emails: num(row.emails_goal), meetings: num(row.meetings_goal),
      linkedin: num(row.linkedin_goal), whatsapp: num(row.whatsapp_goal),
    },
    realizado: {
      calls: num(row.calls_hoje), emails: num(row.emails_hoje), meetings: num(row.meetings_hoje),
      linkedin: num(row.linkedin_hoje), whatsapp: num(row.whatsapp_hoje),
    },
    somAtivo: row.sound_enabled ?? true,
    volume: num(row.sound_volume, 0.7),
    somCelebracao: (row.celebration_sound ?? 'default') as Som,
    somNotificacao: (row.notification_sound ?? 'default') as Som,
    conquistas: num(row.conquistas),
    vendasGanhas: num(row.vendas_ganhas),
    vendasPerdidas: num(row.vendas_perdidas),
  };
}

export function usePainelDesempenho() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_PAINEL, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<PainelDesempenho | null> => {
      const { data, error } = await rpc('fn_vendas_desempenho_painel');
      if (error) throw error;
      const rows = (data ?? []) as PainelRow[];
      return rows.length > 0 ? paraPainel(rows[0]) : null;
    },
  });
}

export function useExtratoXp() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_EXTRATO, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<LinhaExtratoXp[]> => {
      const { data, error } = await supabase
        .from('xp_history' as never)
        .select('id, xp_amount, source_type, description, created_at')
        .order('created_at', { ascending: false })
        .limit(LIMITE_LISTA);
      if (error) throw error;
      type Row = { id: string; xp_amount: number; source_type: string; description: string | null; created_at: string };
      return ((data ?? []) as Row[]).map((r) => ({
        id: r.id, xp: num(r.xp_amount), origem: r.source_type, descricao: r.description, em: r.created_at,
      }));
    },
  });
}

export function useEstagiosDoNegocio() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_ESTAGIOS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<LinhaEstagio[]> => {
      const { data, error } = await supabase
        .from('deal_stage_history' as never)
        .select('id, sale_id, stage, entered_at, exited_at')
        .order('entered_at', { ascending: false })
        .limit(LIMITE_LISTA);
      if (error) throw error;
      type Row = { id: string; sale_id: string | null; stage: string; entered_at: string; exited_at: string | null };
      return ((data ?? []) as Row[]).map((r) => ({
        id: r.id, saleId: r.sale_id, estagio: r.stage, entrouEm: r.entered_at, saiuEm: r.exited_at,
      }));
    },
  });
}

export function useDesfechos() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_DESFECHOS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<LinhaDesfecho[]> => {
      const { data, error } = await supabase
        .from('deal_outcomes' as never)
        .select('id, sale_id, outcome, reason, notes, created_at')
        .order('created_at', { ascending: false })
        .limit(LIMITE_LISTA);
      if (error) throw error;
      type Row = { id: string; sale_id: string | null; outcome: string; reason: string; notes: string | null; created_at: string };
      return ((data ?? []) as Row[]).map((r) => ({
        id: r.id, saleId: r.sale_id, desfecho: r.outcome === 'won' ? 'won' : 'lost',
        motivo: r.reason, notas: r.notes, em: r.created_at,
      }));
    },
  });
}

export function usePerguntasDoNegocio() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_PERGUNTAS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<LinhaPergunta[]> => {
      const { data, error } = await supabase
        .from('deal_chat_history' as never)
        .select('id, deal_id, question, response, created_at')
        .order('created_at', { ascending: false })
        .limit(LIMITE_LISTA);
      if (error) throw error;
      type Row = { id: string; deal_id: string; question: string; response: string | null; created_at: string };
      return ((data ?? []) as Row[]).map((r) => ({
        id: r.id, dealId: r.deal_id, pergunta: r.question, resposta: r.response, em: r.created_at,
      }));
    },
  });
}

export function useParticipacaoPorCategoria() {
  const { user } = useAuth();
  return useQuery({
    queryKey: [CHAVE_CATEGORIAS, user?.id],
    enabled: !!user,
    queryFn: async (): Promise<LinhaCategoria[]> => {
      const { data, error } = await supabase
        .from('category_metrics' as never)
        .select('date, category, percentage')
        .order('date', { ascending: false })
        .limit(LIMITE_LISTA);
      if (error) throw error;
      type Row = { date: string; category: string; percentage: number | string };
      return ((data ?? []) as Row[]).map((r) => ({
        dia: r.date, categoria: r.category, percentual: num(r.percentage),
      }));
    },
  });
}

export function useDesempenhoActions() {
  const qc = useQueryClient();
  const refresh = (chaves: string[]) => {
    for (const c of chaves) void qc.invalidateQueries({ queryKey: [c] });
  };
  const falha = (acao: string) => (e: unknown) => {
    logger.error(`[vendas_desempenho] falha ao ${acao}`, e);
    toast.error(e instanceof ErroDeRegra ? e.message : descreverErroDesempenho(e));
  };
  const chamar = async (fn: string, args: Record<string, unknown>) => {
    const { error } = await rpc(fn, args);
    if (error) throw error;
  };

  const definirMetas = useMutation({
    mutationFn: async (metas: Record<Canal, number>) => {
      const erro = validarMetas(metas);
      if (erro) throw new ErroDeRegra(erro);
      await chamar('fn_vendas_definir_metas_atividade', {
        p_calls: metas.calls, p_emails: metas.emails, p_meetings: metas.meetings,
        p_linkedin: metas.linkedin, p_whatsapp: metas.whatsapp,
      });
    },
    onSuccess: () => { toast.success('Metas do dia atualizadas.'); refresh([CHAVE_PAINEL]); },
    onError: falha('salvar as metas'),
  });

  const definirPreferencias = useMutation({
    mutationFn: async (p: { ativo: boolean; volume: number; celebracao: Som; notificacao: Som }) => {
      const erro = validarPreferencias(p.volume, p.celebracao, p.notificacao);
      if (erro) throw new ErroDeRegra(erro);
      await chamar('fn_vendas_definir_preferencias', {
        p_sound_enabled: p.ativo, p_sound_volume: p.volume,
        p_celebration_sound: p.celebracao, p_notification_sound: p.notificacao,
      });
    },
    onSuccess: () => { toast.success('Preferências salvas.'); refresh([CHAVE_PAINEL]); },
    onError: falha('salvar as preferências'),
  });

  const registrarDesfecho = useMutation({
    mutationFn: async (d: { saleId: string; desfecho: 'won' | 'lost'; motivo: string; notas: string }) => {
      const erro = validarMotivoDesfecho(d.motivo);
      if (erro) throw new ErroDeRegra(erro);
      await chamar('fn_vendas_registrar_desfecho', {
        p_sale: d.saleId, p_outcome: d.desfecho,
        p_reason: d.motivo.trim(), p_notes: d.notas.trim() || null,
      });
    },
    onSuccess: () => { toast.success('Desfecho registrado.'); refresh([CHAVE_DESFECHOS, CHAVE_PAINEL]); },
    onError: falha('registrar o desfecho'),
  });

  const registrarPergunta = useMutation({
    mutationFn: async (p: { saleId: string; pergunta: string }) => {
      const erro = validarPergunta(p.pergunta);
      if (erro) throw new ErroDeRegra(erro);
      await chamar('fn_vendas_registrar_pergunta', { p_sale: p.saleId, p_question: p.pergunta.trim() });
    },
    onSuccess: () => { toast.success('Pergunta registrada.'); refresh([CHAVE_PERGUNTAS]); },
    onError: falha('registrar a pergunta'),
  });

  const responderPergunta = useMutation({
    mutationFn: async (r: { id: string; resposta: string }) => {
      if (r.resposta.trim().length < 2) throw new ErroDeRegra('Escreva a resposta.');
      await chamar('fn_vendas_responder_pergunta', { p_id: r.id, p_response: r.resposta.trim() });
    },
    onSuccess: () => { toast.success('Resposta salva.'); refresh([CHAVE_PERGUNTAS]); },
    onError: falha('salvar a resposta'),
  });

  const recalcularCategorias = useMutation({
    mutationFn: async (dia: string) => { await chamar('fn_vendas_metricas_categoria_recalcular', { p_data: dia }); },
    onSuccess: () => { toast.success('Participação por categoria recalculada.'); refresh([CHAVE_CATEGORIAS]); },
    onError: falha('recalcular a participação por categoria'),
  });

  return { definirMetas, definirPreferencias, registrarDesfecho, registrarPergunta, responderPergunta, recalcularCategorias };
}

export { CANAIS };
