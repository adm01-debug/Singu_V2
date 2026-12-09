/**
 * Regras puras da fatia "Oportunidades e negócios".
 *
 * Espelham o que o banco valida (CHECK constraints e corpo das RPCs) e acrescentam
 * as regras que o banco NÃO valida (valores negativos, textos vazios, datas passadas),
 * verificadas no banco de produção:
 *  - sales_opportunities.status: identified | qualified | proposal | negotiation | won | lost | on_hold
 *  - sales_opportunities.priority: low | medium | high | urgent
 *  - sales_opportunities.opportunity_type: texto livre (sem CHECK) -> lista fechada só no front
 *  - advance_lead_status: novo | contatado | qualificando | qualificado | negociacao | proposta | fechamento | cliente | perdido
 */

/** Erro de validação de regra de negócio: a mensagem já é amigável para o toast. */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

export const STATUS_OPORTUNIDADE = [
  'identified',
  'qualified',
  'proposal',
  'negotiation',
  'won',
  'lost',
  'on_hold',
] as const;
export type StatusOportunidade = (typeof STATUS_OPORTUNIDADE)[number];

export const ROTULO_STATUS_OPORTUNIDADE: Record<StatusOportunidade, string> = {
  identified: 'Identificada',
  qualified: 'Qualificada',
  proposal: 'Proposta',
  negotiation: 'Negociação',
  won: 'Ganha',
  lost: 'Perdida',
  on_hold: 'Em espera',
};

export const PRIORIDADES = ['low', 'medium', 'high', 'urgent'] as const;
export type PrioridadeOportunidade = (typeof PRIORIDADES)[number];

export const ROTULO_PRIORIDADE: Record<PrioridadeOportunidade, string> = {
  low: 'Baixa',
  medium: 'Média',
  high: 'Alta',
  urgent: 'Urgente',
};

export const TIPOS_OPORTUNIDADE = [
  'cross_sell',
  'up_sell',
  'expansion',
  'renewal',
  'reactivation',
  'new_business',
] as const;
export type TipoOportunidade = (typeof TIPOS_OPORTUNIDADE)[number];

export const ROTULO_TIPO_OPORTUNIDADE: Record<TipoOportunidade, string> = {
  cross_sell: 'Venda cruzada',
  up_sell: 'Venda maior (upsell)',
  expansion: 'Expansão',
  renewal: 'Renovação',
  reactivation: 'Reativação',
  new_business: 'Novo negócio',
};

export const STATUS_LEAD = [
  'novo',
  'contatado',
  'qualificando',
  'qualificado',
  'negociacao',
  'proposta',
  'fechamento',
  'cliente',
  'perdido',
] as const;
export type StatusLead = (typeof STATUS_LEAD)[number];

export const ROTULO_STATUS_LEAD: Record<StatusLead, string> = {
  novo: 'Novo',
  contatado: 'Contatado',
  qualificando: 'Qualificando',
  qualificado: 'Qualificado',
  negociacao: 'Negociação',
  proposta: 'Proposta',
  fechamento: 'Fechamento',
  cliente: 'Cliente',
  perdido: 'Perdido',
};

const VALOR_MAXIMO = 1_000_000_000_000;
const REGEX_DATA_CIVIL = /^(\d{4})-(\d{2})-(\d{2})$/;

export function ehStatusOportunidade(v: string | null | undefined): v is StatusOportunidade {
  return !!v && (STATUS_OPORTUNIDADE as readonly string[]).includes(v);
}

export function ehStatusLead(v: string | null | undefined): v is StatusLead {
  return !!v && (STATUS_LEAD as readonly string[]).includes(v);
}

/** Data de hoje no fuso local como YYYY-MM-DD (sem passar por toISOString, que usa UTC). */
export function hojeCivil(agora: Date = new Date()): string {
  const mes = String(agora.getMonth() + 1).padStart(2, '0');
  const dia = String(agora.getDate()).padStart(2, '0');
  return `${agora.getFullYear()}-${mes}-${dia}`;
}

/** Aceita só YYYY-MM-DD que exista no calendário (rejeita 2025-02-30). */
export function ehDataCivilValida(v: string): boolean {
  const m = REGEX_DATA_CIVIL.exec(v);
  if (!m) return false;
  const ano = Number(m[1]);
  const mes = Number(m[2]);
  const dia = Number(m[3]);
  const d = new Date(ano, mes - 1, dia);
  return d.getFullYear() === ano && d.getMonth() === mes - 1 && d.getDate() === dia;
}

/** Converte texto digitado ("1.500,50" ou "1500.5") em número; NaN quando vazio/ilegível. */
export function parseValorBR(texto: string): number {
  const t = texto.trim().replace(/\s/g, '').replace(/^R\$/i, '');
  if (!t) return Number.NaN;
  // "1.500" (só pontos, grupos de 3 dígitos) é milhar brasileiro; "1500.5" é decimal simples
  const milharSoPonto = /^\d{1,3}(\.\d{3})+$/.test(t);
  const normalizado = t.includes(',') ? t.replace(/\./g, '').replace(',', '.') : milharSoPonto ? t.replace(/\./g, '') : t;
  if (!/^-?\d+(\.\d+)?$/.test(normalizado)) return Number.NaN;
  return Number(normalizado);
}

function valorFinitoNaFaixa(v: number): boolean {
  return Number.isFinite(v) && Math.abs(v) <= VALOR_MAXIMO;
}

/* ------------------------------------------------------------------ */
/* create_sales_opportunity                                            */
/* ------------------------------------------------------------------ */

export interface EntradaNovaOportunidade {
  companyId: string;
  tipo: string;
  titulo: string;
  valorEstimado: number;
  descricao: string;
  prioridade: string;
  atribuirAMim: boolean;
  /** YYYY-MM-DD ou vazio */
  vencimento: string;
}

export interface ArgsCriarOportunidade {
  p_company_id: string;
  p_opportunity_type: string;
  p_title: string;
  p_estimated_value: number;
  p_description?: string;
  p_priority: PrioridadeOportunidade;
  p_assigned_to?: string;
  p_due_date?: string;
}

/** Retorna a lista de problemas (vazia = válido). */
export function validarNovaOportunidade(e: EntradaNovaOportunidade, hoje: string = hojeCivil()): string[] {
  const erros: string[] = [];
  if (!e.companyId) erros.push('Escolha a empresa.');
  if (!(TIPOS_OPORTUNIDADE as readonly string[]).includes(e.tipo)) erros.push('Escolha o tipo da oportunidade.');
  const titulo = e.titulo.trim();
  if (titulo.length < 3) erros.push('O título precisa ter ao menos 3 caracteres.');
  if (titulo.length > 200) erros.push('O título pode ter no máximo 200 caracteres.');
  if (!Number.isFinite(e.valorEstimado) || e.valorEstimado < 0) {
    erros.push('O valor estimado não pode ser negativo.');
  } else if (!valorFinitoNaFaixa(e.valorEstimado)) {
    erros.push('O valor estimado está acima do limite permitido.');
  }
  if (e.descricao.trim().length > 2000) erros.push('A descrição pode ter no máximo 2000 caracteres.');
  if (!(PRIORIDADES as readonly string[]).includes(e.prioridade)) erros.push('Escolha a prioridade.');
  if (e.vencimento) {
    if (!ehDataCivilValida(e.vencimento)) erros.push('Data de vencimento inválida.');
    else if (e.vencimento < hoje) erros.push('A data de vencimento não pode estar no passado.');
  }
  return erros;
}

/** Monta os argumentos da RPC; lança ErroDeRegra se a entrada for inválida. */
export function montarArgsCriarOportunidade(
  e: EntradaNovaOportunidade,
  userId: string | null | undefined,
  hoje: string = hojeCivil(),
): ArgsCriarOportunidade {
  const erros = validarNovaOportunidade(e, hoje);
  if (erros.length > 0) throw new ErroDeRegra(erros[0]);
  if (e.atribuirAMim && !userId) throw new ErroDeRegra('Sessão expirada. Entre novamente.');
  const descricao = e.descricao.trim();
  return {
    p_company_id: e.companyId,
    p_opportunity_type: e.tipo,
    p_title: e.titulo.trim(),
    p_estimated_value: e.valorEstimado,
    p_description: descricao || undefined,
    p_priority: e.prioridade as PrioridadeOportunidade,
    p_assigned_to: e.atribuirAMim && userId ? userId : undefined,
    p_due_date: e.vencimento || undefined,
  };
}

/* ------------------------------------------------------------------ */
/* update_opportunity_status                                           */
/* ------------------------------------------------------------------ */

/**
 * Funil: identified -> qualified -> proposal -> negotiation -> won.
 * Qualquer etapa aberta pode ir para lost ou on_hold; on_hold volta para qualquer etapa aberta.
 * won e lost são finais na interface (o banco aceitaria qualquer valor).
 */
export function proximosStatusPermitidos(atual: string | null | undefined): StatusOportunidade[] {
  if (!ehStatusOportunidade(atual)) return [];
  switch (atual) {
    case 'identified':
      return ['qualified', 'proposal', 'on_hold', 'lost'];
    case 'qualified':
      return ['proposal', 'negotiation', 'on_hold', 'lost'];
    case 'proposal':
      return ['negotiation', 'won', 'on_hold', 'lost'];
    case 'negotiation':
      return ['won', 'proposal', 'on_hold', 'lost'];
    case 'on_hold':
      return ['identified', 'qualified', 'proposal', 'negotiation', 'lost'];
    case 'won':
    case 'lost':
      return [];
  }
}

export function transicaoPermitida(atual: string | null | undefined, novo: string): boolean {
  return ehStatusOportunidade(novo) && proximosStatusPermitidos(atual).includes(novo);
}

/** Fechar (ganha/perdida) é irreversível na interface: exige confirmação. */
export function statusExigeConfirmacao(novo: StatusOportunidade): boolean {
  return novo === 'won' || novo === 'lost';
}

export function validarMudancaStatus(
  atual: string | null | undefined,
  novo: string,
  notas: string,
): string[] {
  const erros: string[] = [];
  if (!ehStatusOportunidade(novo)) {
    erros.push('Status inválido.');
    return erros;
  }
  if (!transicaoPermitida(atual, novo)) {
    erros.push('Essa mudança de etapa não é permitida a partir do status atual.');
  }
  const n = notas.trim();
  if (novo === 'lost' && n.length < 3) erros.push('Informe o motivo da perda (mínimo 3 caracteres).');
  if (n.length > 2000) erros.push('A observação pode ter no máximo 2000 caracteres.');
  return erros;
}

/* ------------------------------------------------------------------ */
/* register_competitive_loss                                           */
/* ------------------------------------------------------------------ */

export interface EntradaPerdaCompetitiva {
  dealId: string;
  competitorId: string;
  competitorNome: string;
  motivo: string;
  /** diferença de preço para o concorrente; negativo = nosso preço era menor */
  diferencaPreco: number | null;
  notas: string;
}

export function validarPerdaCompetitiva(e: EntradaPerdaCompetitiva): string[] {
  const erros: string[] = [];
  if (!e.dealId) erros.push('Escolha o negócio perdido.');
  if (!e.competitorId && e.competitorNome.trim().length < 2) {
    erros.push('Escolha o concorrente ou informe o nome dele.');
  }
  if (e.competitorNome.trim().length > 120) erros.push('O nome do concorrente pode ter no máximo 120 caracteres.');
  if (e.motivo.trim().length < 3) erros.push('Informe o motivo da perda (mínimo 3 caracteres).');
  if (e.motivo.trim().length > 500) erros.push('O motivo pode ter no máximo 500 caracteres.');
  if (e.diferencaPreco !== null && !valorFinitoNaFaixa(e.diferencaPreco)) {
    erros.push('A diferença de preço está fora do limite permitido.');
  }
  if (e.notas.trim().length > 2000) erros.push('As observações podem ter no máximo 2000 caracteres.');
  return erros;
}

export interface ArgsPerdaCompetitiva {
  p_deal_id: string;
  p_competitor_id?: string;
  p_competitor_name?: string;
  p_loss_reason: string;
  p_price_difference?: number;
  p_notes?: string;
  p_user_id: string;
}

export function montarArgsPerdaCompetitiva(
  e: EntradaPerdaCompetitiva,
  userId: string | null | undefined,
): ArgsPerdaCompetitiva {
  const erros = validarPerdaCompetitiva(e);
  if (erros.length > 0) throw new ErroDeRegra(erros[0]);
  if (!userId) throw new ErroDeRegra('Sessão expirada. Entre novamente.');
  const nome = e.competitorNome.trim();
  const notas = e.notas.trim();
  return {
    p_deal_id: e.dealId,
    p_competitor_id: e.competitorId || undefined,
    // com concorrente cadastrado, o nome digitado é ignorado para não divergir do cadastro
    p_competitor_name: e.competitorId ? undefined : nome,
    p_loss_reason: e.motivo.trim(),
    p_price_difference: e.diferencaPreco ?? undefined,
    p_notes: notas || undefined,
    p_user_id: userId,
  };
}

/* ------------------------------------------------------------------ */
/* advance_lead_status                                                 */
/* ------------------------------------------------------------------ */

export function validarAvancoLead(atual: string | null | undefined, novo: string): string[] {
  if (!ehStatusLead(novo)) return ['Status do lead inválido.'];
  if (atual === novo) return ['A empresa já está nesse status.'];
  return [];
}

/** Marcar como cliente ou perdido muda a carteira: pede confirmação. */
export function avancoLeadExigeConfirmacao(novo: string): boolean {
  return novo === 'cliente' || novo === 'perdido';
}

/* ------------------------------------------------------------------ */
/* mark_company_reactivated                                            */
/* ------------------------------------------------------------------ */

export function validarReativacao(statusAtual: string | null | undefined, notas: string): string[] {
  const erros: string[] = [];
  if (statusAtual === 'reativado') erros.push('Essa empresa já está marcada como reativada.');
  const n = notas.trim();
  if (n.length < 5) erros.push('Descreva como o cliente foi reativado (mínimo 5 caracteres).');
  if (n.length > 1000) erros.push('A observação pode ter no máximo 1000 caracteres.');
  return erros;
}

/* ------------------------------------------------------------------ */
/* mark_as_purchased                                                   */
/* ------------------------------------------------------------------ */

export interface EntradaCompra {
  valor: number;
  /** ticket médio informado manualmente; null = deixar o banco calcular */
  ticket: number | null;
}

export function validarCompra(e: EntradaCompra): string[] {
  const erros: string[] = [];
  if (!Number.isFinite(e.valor) || e.valor <= 0) erros.push('O valor da compra precisa ser maior que zero.');
  else if (!valorFinitoNaFaixa(e.valor)) erros.push('O valor da compra está acima do limite permitido.');
  if (e.ticket !== null) {
    if (!Number.isFinite(e.ticket) || e.ticket <= 0) erros.push('O ticket médio precisa ser maior que zero.');
    else if (!valorFinitoNaFaixa(e.ticket)) erros.push('O ticket médio está acima do limite permitido.');
  }
  return erros;
}

/** Resultado de supabase.rpc que devolve { success: false, error } em vez de lançar. */
export function extrairErroDoResultado(resultado: unknown): string | null {
  if (resultado && typeof resultado === 'object' && 'success' in resultado) {
    const r = resultado as { success?: unknown; error?: unknown };
    if (r.success === false) return typeof r.error === 'string' && r.error ? r.error : 'A operação foi recusada.';
  }
  return null;
}

/** Mensagem amigável a partir de erro de RPC (RLS/permissão/regra). */
export function mensagemErroRpc(erro: unknown): string {
  if (erro instanceof ErroDeRegra) return erro.message;
  const msg = erro instanceof Error ? erro.message : typeof erro === 'object' && erro && 'message' in erro ? String((erro as { message: unknown }).message) : '';
  if (/Unauthorized|insufficient_privilege|permission denied|row-level security/i.test(msg)) {
    return 'Você não tem permissão para essa operação nesta empresa.';
  }
  if (/violates check constraint/i.test(msg)) return 'Algum valor informado não é aceito pelo sistema.';
  return 'Não foi possível concluir a operação. Tente novamente.';
}
