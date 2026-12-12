/**
 * Leitura e escrita do perfil de relacionamento do contato: DISC, estilo de comunicação,
 * interesses em comum, notas de satisfação e valores pessoais.
 *
 * Essas cinco tabelas existem em produção, são lidas pelas views que as telas já mostram
 * (`vw_rapport_points`, `vw_communication_dashboard`, `vw_satisfaction_trend`,
 * `vw_disc_compatibility`) e por `generate_pre_contact_briefing`,
 * `generate_rapport_suggestions`, `calculate_client_health_score`, `get_adapted_script` e
 * `suggest_triggers_for_contact` — e **nenhuma função ou tela as escrevia**. Estavam vazias
 * por falta de porta de entrada, não por falta de uso. Estes hooks são essa porta.
 *
 * O RLS dessas tabelas é dona-escopado (`contacts.user_id = auth.uid()`): quem não é dono do
 * contato não lê nem grava, e é o banco que decide.
 */
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { z } from 'zod';
import { useAuth } from '@/hooks/useAuth';
import {
  atualizarRelacionamento,
  inserirRelacionamento,
  lerRelacionamento,
  removerRelacionamento,
} from '@/lib/relacionamentoDb';
import {
  avaliacaoDiscSchema,
  categoriaNps,
  estiloComunicacaoSchema,
  interesseEmComumSchema,
  notaSatisfacaoSchema,
  perfisDosScores,
  valorDoContatoSchema,
  type AvaliacaoDisc,
  type CategoriaValor,
  type EstiloComunicacao,
  type EstiloDecisao,
  type InteresseEmComum,
  type NotaSatisfacao,
  type PerfilDisc,
  type PreferenciaDetalhe,
  type Ritmo,
  type Tom,
  type ValorDoContato,
  type ValorRapport,
} from '@/types/relacionamento';

const porContato = (parte: string, contatoId: string | undefined) =>
  ['relacionamento', parte, contatoId ?? ''] as const;

function useInvalidar(contatoId: string) {
  const queryClient = useQueryClient();
  return (parte: string) => {
    void queryClient.invalidateQueries({ queryKey: porContato(parte, contatoId) });
    // As views que as telas já mostram são derivadas destas tabelas: sem isto o cartão
    // continua exibindo o estado anterior depois de gravar.
    void queryClient.invalidateQueries({ queryKey: ['rapport-points', contatoId] });
    void queryClient.invalidateQueries({ queryKey: ['communication-dashboard'] });
    void queryClient.invalidateQueries({ queryKey: ['satisfaction-trend', contatoId] });
    void queryClient.invalidateQueries({ queryKey: ['disc-compatibility'] });
  };
}

function listaDe<T>(schema: z.ZodType<T>) {
  return (linhas: unknown[]): T[] => z.array(schema).parse(linhas);
}

// ─────────────────────────── DISC ───────────────────────────

export function useAvaliacoesDisc(contatoId: string | undefined) {
  return useQuery({
    queryKey: porContato('disc', contatoId),
    enabled: Boolean(contatoId),
    queryFn: async (): Promise<AvaliacaoDisc[]> =>
      listaDe(avaliacaoDiscSchema)(
        await lerRelacionamento('disc_assessments', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }],
          ordenarPor: 'created_at',
        }),
      ),
  });
}

export interface NovaAvaliacaoDisc {
  d: number;
  i: number;
  s: number;
  c: number;
  metodo: string;
  /** 0 a 1. */
  confianca: number;
  interacoesAnalisadas: number | null;
  observacoes: string;
}

/**
 * Grava a avaliação e a torna a vigente.
 *
 * Duas regras que o banco não impõe e por isso vivem aqui:
 * 1. `primary_profile`/`secondary_profile`/`combined_profile` saem da ordem dos quatro scores
 *    (nenhum trigger deriva) — e é `primary_profile` que o briefing, o script adaptado e a
 *    sugestão de gatilhos leem.
 * 2. Não existe índice único de `is_current`: sem virar a anterior para `false`, duas
 *    avaliações ficam vigentes e as funções passam a escolher uma por acaso. Viramos antes de
 *    inserir, para nunca haver duas vigentes; se a inserção falhar, o contato fica sem
 *    vigente — as funções tratam ausência com padrão, duplicidade não.
 *    Fechar essa janela de vez exige transação no banco (RPC), que é DDL em produção.
 */
export function useSalvarAvaliacaoDisc(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (nova: NovaAvaliacaoDisc) => {
      const scores: Record<PerfilDisc, number> = { D: nova.d, I: nova.i, S: nova.s, C: nova.c };
      const { primario, secundario, combinado } = perfisDosScores(scores);
      const vigentes = listaDe(avaliacaoDiscSchema)(
        await lerRelacionamento('disc_assessments', {
          colunas: '*',
          filtros: [{ coluna: 'contact_id', valor: contatoId }, { coluna: 'is_current', valor: true }],
        }),
      );
      for (const anterior of vigentes) {
        await atualizarRelacionamento('disc_assessments', anterior.id, { is_current: false });
      }
      return inserirRelacionamento('disc_assessments', {
        contact_id: contatoId,
        user_id: user?.id ?? null,
        d_score: nova.d,
        i_score: nova.i,
        s_score: nova.s,
        c_score: nova.c,
        primary_profile: primario,
        secondary_profile: secundario,
        combined_profile: combinado,
        confidence: nova.confianca,
        assessment_method: nova.metodo,
        interactions_analyzed: nova.interacoesAnalisadas,
        notes: nova.observacoes.trim() || null,
        is_current: true,
      });
    },
    onSuccess: () => invalidar('disc'),
  });
}

// ──────────────────── Estilo de comunicação ────────────────────

export function useEstiloComunicacao(contatoId: string | undefined) {
  return useQuery({
    queryKey: porContato('estilo', contatoId),
    enabled: Boolean(contatoId),
    queryFn: async (): Promise<EstiloComunicacao | null> => {
      const linhas = listaDe(estiloComunicacaoSchema)(
        await lerRelacionamento('contact_communication_style', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }, { coluna: 'is_current', valor: true }],
          ordenarPor: 'analyzed_at',
          limite: 1,
        }),
      );
      return linhas[0] ?? null;
    },
  });
}

export interface NovoEstiloComunicacao {
  ritmo: Ritmo;
  tom: Tom;
  detalhe: PreferenciaDetalhe;
  decisao: EstiloDecisao;
  prefereDados: boolean;
  prefereHistorias: boolean;
  prefereVisual: boolean;
  palavrasFrequentes: string[];
  expressoesFavoritas: string[];
  gatilhosDeEngajamento: string[];
  gatilhosDeDesengajamento: string[];
  /** 0 a 100. */
  confianca: number;
}

/** Mesma regra de `is_current` da avaliação DISC: vira a anterior antes de inserir. */
export function useSalvarEstiloComunicacao(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (novo: NovoEstiloComunicacao) => {
      const vigentes = listaDe(estiloComunicacaoSchema)(
        await lerRelacionamento('contact_communication_style', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }, { coluna: 'is_current', valor: true }],
        }),
      );
      for (const anterior of vigentes) {
        await atualizarRelacionamento('contact_communication_style', anterior.id, { is_current: false });
      }
      return inserirRelacionamento('contact_communication_style', {
        contact_id: contatoId,
        user_id: user?.id ?? null,
        pace: novo.ritmo,
        tone: novo.tom,
        detail_preference: novo.detalhe,
        decision_style: novo.decisao,
        prefers_data: novo.prefereDados,
        prefers_stories: novo.prefereHistorias,
        prefers_visuals: novo.prefereVisual,
        frequent_words: novo.palavrasFrequentes,
        favorite_expressions: novo.expressoesFavoritas,
        engagement_triggers: novo.gatilhosDeEngajamento,
        disengagement_triggers: novo.gatilhosDeDesengajamento,
        confidence_level: novo.confianca,
        is_current: true,
      });
    },
    onSuccess: () => invalidar('estilo'),
  });
}

// ──────────────────── Interesses em comum ────────────────────

export function useInteressesEmComum(contatoId: string | undefined) {
  return useQuery({
    queryKey: porContato('interesses', contatoId),
    enabled: Boolean(contatoId),
    queryFn: async (): Promise<InteresseEmComum[]> =>
      listaDe(interesseEmComumSchema)(
        await lerRelacionamento('shared_interests', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }],
          ordenarPor: 'discovered_at',
        }),
      ),
  });
}

export interface NovoInteresse {
  categoria: string;
  nome: string;
  detalhes: string;
  origem: string;
  valorRapport: ValorRapport;
  aberturasDeConversa: string[];
}

export function useSalvarInteresse(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (novo: NovoInteresse) =>
      inserirRelacionamento('shared_interests', {
        contact_id: contatoId,
        user_id: user?.id ?? null,
        interest_category: novo.categoria,
        interest_name: novo.nome,
        interest_details: novo.detalhes.trim() || null,
        source: novo.origem.trim() || null,
        rapport_value: novo.valorRapport,
        conversation_starters: novo.aberturasDeConversa,
        is_active: true,
      }),
    onSuccess: () => invalidar('interesses'),
  });
}

/** Desativa em vez de apagar: o histórico de rapport continua explicável. */
export function useArquivarInteresse(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  return useMutation({
    mutationFn: async (id: string) =>
      atualizarRelacionamento('shared_interests', id, { is_active: false }),
    onSuccess: () => invalidar('interesses'),
  });
}

/** O contato citou o assunto de novo: alimenta `times_mentioned` e a data da última menção. */
export function useRegistrarMencaoDeInteresse(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  return useMutation({
    mutationFn: async (interesse: InteresseEmComum) =>
      atualizarRelacionamento('shared_interests', interesse.id, {
        times_mentioned: (interesse.times_mentioned ?? 0) + 1,
        last_mentioned_at: new Date().toISOString(),
      }),
    onSuccess: () => invalidar('interesses'),
  });
}

// ──────────────────── Satisfação ────────────────────

export function useNotasSatisfacao(contatoId: string | undefined) {
  return useQuery({
    queryKey: porContato('satisfacao', contatoId),
    enabled: Boolean(contatoId),
    queryFn: async (): Promise<NotaSatisfacao[]> =>
      listaDe(notaSatisfacaoSchema)(
        await lerRelacionamento('satisfaction_scores', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }],
          ordenarPor: 'collected_at',
        }),
      ),
  });
}

export interface NovaNotaSatisfacao {
  /** 0 a 100; é esta que `calculate_client_health_score` usa como componente de satisfação. */
  geral: number;
  produto: number | null;
  atendimento: number | null;
  suporte: number | null;
  /** 0 a 10. */
  nps: number | null;
  comentario: string;
  sugestoes: string[];
  tipoPesquisa: string;
  canal: string;
  empresaId: string | null;
}

export function useSalvarNotaSatisfacao(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (nova: NovaNotaSatisfacao) =>
      inserirRelacionamento('satisfaction_scores', {
        contact_id: contatoId,
        company_id: nova.empresaId,
        user_id: user?.id ?? null,
        overall_score: nova.geral,
        product_score: nova.produto,
        service_score: nova.atendimento,
        support_score: nova.suporte,
        nps_score: nova.nps,
        nps_category: categoriaNps(nova.nps),
        feedback_text: nova.comentario.trim() || null,
        improvement_suggestions: nova.sugestoes,
        survey_type: nova.tipoPesquisa,
        survey_channel: nova.canal,
        collected_at: new Date().toISOString(),
      }),
    onSuccess: () => invalidar('satisfacao'),
  });
}

// ──────────────────── Valores do contato ────────────────────

export function useValoresDoContato(contatoId: string | undefined) {
  return useQuery({
    queryKey: porContato('valores', contatoId),
    enabled: Boolean(contatoId),
    queryFn: async (): Promise<ValorDoContato[]> =>
      listaDe(valorDoContatoSchema)(
        await lerRelacionamento('contact_values', {
          filtros: [{ coluna: 'contact_id', valor: contatoId }],
          ordenarPor: 'importance',
        }),
      ),
  });
}

export interface NovoValor {
  nome: string;
  categoria: CategoriaValor;
  /** 1 a 10. */
  importancia: number;
  evidencia: string;
  /** 0 a 1. */
  confianca: number | null;
}

export function useSalvarValor(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  const { user } = useAuth();
  return useMutation({
    mutationFn: async (novo: NovoValor) =>
      inserirRelacionamento('contact_values', {
        contact_id: contatoId,
        user_id: user?.id ?? null,
        value_name: novo.nome,
        category: novo.categoria,
        importance: novo.importancia,
        evidence: novo.evidencia.trim() || null,
        confidence: novo.confianca,
      }),
    onSuccess: () => invalidar('valores'),
  });
}

export function useRemoverValor(contatoId: string) {
  const invalidar = useInvalidar(contatoId);
  return useMutation({
    mutationFn: async (id: string) => removerRelacionamento('contact_values', id),
    onSuccess: () => invalidar('valores'),
  });
}
