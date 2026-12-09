/**
 * Regras puras da página /recalculos. Espelham o que as funções do banco aceitam
 * (e cobrem o que o banco NÃO valida: limites, intervalos e textos de busca).
 */

export const LIMITE_LOTE_PADRAO = 1000;
export const LIMITE_LOTE_MAX = 5000;
export const DIAS_INATIVO_PADRAO = 90;
export const MESES_PREVISAO_PADRAO = 3;

/** Inteiro entre min e max (inclusive); devolve a mensagem de erro ou null se válido. */
export function validarInteiroEntre(valor: string, rotulo: string, min: number, max: number): string | null {
  const n = Number(valor);
  if (valor.trim() === '' || !Number.isInteger(n)) return `"${rotulo}" precisa ser um número inteiro.`;
  if (n < min || n > max) return `"${rotulo}" vai de ${min} a ${max}.`;
  return null;
}

/** Quantas empresas processar por rodada (o banco aceita qualquer número, inclusive 0 e negativo). */
export const validarLimiteLote = (v: string) => validarInteiroEntre(v, 'Limite de empresas', 1, LIMITE_LOTE_MAX);
/** Dias sem interação (detect_inactive_contacts). */
export const validarDiasInativo = (v: string) => validarInteiroEntre(v, 'Dias sem interação', 1, 3650);
/** Meses à frente (generate_pipeline_forecast faz um upsert por mês; negativo/0 não faz nada). */
export const validarMesesPrevisao = (v: string) => validarInteiroEntre(v, 'Meses à frente', 1, 12);

/**
 * As três funções de score de lead NÃO são equivalentes (lidas no corpo no banco):
 * - desatualizados: update_all_lead_scores   -> calculate_lead_score nas empresas sem score ou com score de mais de 1 dia.
 * - mais_antigos:   recalculate_all_lead_scores -> calculate_lead_score nas N empresas de score mais antigo (força, mesmo se recente).
 * - completo:       batch_recalculate_lead_scores -> calculate_lead_score_full nas N empresas ativas (outra fórmula,
 *                   nota A-F e histórico em lead_score_history; sobrescreve lead_score).
 */
export type ModoScore = 'desatualizados' | 'mais_antigos' | 'completo';

export const MODOS_SCORE: Record<ModoScore, { rotulo: string; descricao: string }> = {
  desatualizados: {
    rotulo: 'Só os desatualizados (recomendado)',
    descricao: 'Recalcula o score das empresas que nunca foram pontuadas ou cuja pontuação tem mais de 1 dia. Fórmula padrão (dados cadastrais, interações, negócios, propostas, contatos e RFM).',
  },
  mais_antigos: {
    rotulo: 'Forçar os mais antigos',
    descricao: 'Mesma fórmula padrão, mas reprocessa as empresas com a pontuação mais antiga mesmo que seja de hoje. Use depois de mudar dados em massa.',
  },
  completo: {
    rotulo: 'Score completo com histórico (A a F)',
    descricao: 'Outra fórmula (engajamento, perfil e comportamento) sobre as empresas ativas. Grava histórico diário e SOBRESCREVE o score padrão — as duas fórmulas dão números diferentes para a mesma empresa.',
  },
};

export function ehModoScore(v: string): v is ModoScore {
  return v === 'desatualizados' || v === 'mais_antigos' || v === 'completo';
}

/** Etapas aceitas pelo banco (CHECK contacts_relationship_stage_check). */
export const ETAPAS_RELACIONAMENTO: Record<string, string> = {
  unknown: 'Desconhecido',
  prospect: 'Prospect',
  qualified_lead: 'Lead qualificado',
  opportunity: 'Oportunidade',
  negotiation: 'Negociação',
  customer: 'Cliente',
  loyal_customer: 'Cliente fiel',
  advocate: 'Promotor',
  at_risk: 'Em risco',
  lost: 'Perdido',
};

export const rotuloEtapa = (etapa: string | null | undefined): string =>
  (etapa && ETAPAS_RELACIONAMENTO[etapa]) || 'Sem etapa';

/**
 * Regra de determine_relationship_stage: score do relacionamento + existência de compra.
 * Atenção: sem score (nulo) a função grava "unknown" e apaga a etapa que estava salva.
 */
export function etapaEsperada(score: number | null, temCompra: boolean): string {
  if (score !== null && score >= 80 && temCompra) return 'advocate';
  if (score !== null && score >= 70 && temCompra) return 'loyal_customer';
  if (temCompra) return 'customer';
  if (score === null) return 'unknown';
  if (score >= 60) return 'negotiation';
  if (score >= 40) return 'opportunity';
  if (score >= 20) return 'qualified_lead';
  if (score > 0) return 'prospect';
  return 'unknown';
}

/** Tira caracteres que quebram o filtro .or() do PostgREST (vírgula, parênteses, % e _ do LIKE). */
export function termoDeBuscaSeguro(termo: string): string {
  return termo.replace(/[,()%_\\*"']/g, ' ').replace(/\s+/g, ' ').trim().slice(0, 60);
}

export const BUSCA_MIN_CARACTERES = 2;

/** Mensagem em português para erros vindos do banco nas rotinas de recálculo. */
export function mensagemDeErroRecalculo(erro: unknown): string {
  const e = erro as { code?: string; message?: string } | null;
  if (e?.code === '42501' || /row-level security|Unauthorized/i.test(e?.message ?? '')) {
    return 'Seu perfil enxerga registros de outros usuários e esta rotina só processa os da sua própria carteira. Ela já roda automaticamente para todos.';
  }
  if (e?.code === '57014') return 'A rotina demorou demais. Reduza o limite e tente de novo.';
  return 'Não foi possível concluir o recálculo. Tente novamente em instantes.';
}

/** Resumo curto (toast) do retorno de cada modo de score. */
export function resumoScore(modo: ModoScore, retorno: unknown): string {
  if (typeof retorno === 'number') return `${retorno.toLocaleString('pt-BR')} empresa(s) recalculada(s).`;
  const r = (retorno ?? {}) as Record<string, unknown>;
  const n = modo === 'completo' ? r.companies_processed : r.updated;
  return typeof n === 'number' ? `${n.toLocaleString('pt-BR')} empresa(s) recalculada(s).` : 'Recálculo concluído.';
}

export const PERIODOS_RFM = {
  daily: 'Hoje',
  weekly: 'Esta semana',
  monthly: 'Este mês',
  quarterly: 'Este trimestre',
} as const;
export type PeriodoRfm = keyof typeof PERIODOS_RFM;

export function ehPeriodoRfm(v: string): v is PeriodoRfm {
  return Object.prototype.hasOwnProperty.call(PERIODOS_RFM, v);
}

/** Resumo do consolidado de métricas RFM; 0 = nenhuma análise RFM no período para consolidar. */
export function resumoConsolidacaoRfm(gravadas: unknown, periodo: PeriodoRfm): string {
  if (typeof gravadas !== 'number') return 'Consolidação concluída.';
  if (gravadas === 0) return `Nenhuma análise RFM de "${PERIODOS_RFM[periodo].toLowerCase()}" para consolidar. Recalcule o RFM das empresas antes.`;
  return `Métricas RFM consolidadas (${PERIODOS_RFM[periodo].toLowerCase()}).`;
}
