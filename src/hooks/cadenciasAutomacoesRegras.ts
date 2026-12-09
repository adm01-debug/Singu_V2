import type { Json } from '@/integrations/supabase/types';
import {
  ACTION_OPTIONS,
  TRIGGER_OPTIONS,
  type AutomationAction,
  type AutomationCondition,
  type CreateRuleData,
} from '@/hooks/useAutomationRules';

/**
 * Regras de negócio da fatia "Cadências e automações".
 * Funções PURAS que espelham o que o banco faz (e validam o que ele NÃO valida:
 * create_cadence, create_automation_rule_v2, schedule_automated_task e
 * trigger_workflow_event gravam qualquer texto/JSON sem checar formato).
 */

/** Erro de validação de regra de negócio (mensagem já em PT-BR, pronta para toast). */
export class ErroDeRegra extends Error {
  constructor(mensagem: string) {
    super(mensagem);
    this.name = 'ErroDeRegra';
  }
}

// ===================== CADÊNCIAS =====================

export const CANAIS_CADENCIA = [
  { value: 'whatsapp', label: 'WhatsApp' },
  { value: 'email', label: 'E-mail' },
  { value: 'call', label: 'Ligação' },
  { value: 'meeting', label: 'Reunião' },
  { value: 'social', label: 'Rede social' },
  { value: 'note', label: 'Anotação' },
] as const;

export type CanalCadencia = (typeof CANAIS_CADENCIA)[number]['value'];

export const LIMITES_CADENCIA = {
  nomeMin: 3,
  nomeMax: 100,
  descricaoMax: 500,
  segmentoMax: 60,
  tituloPassoMin: 3,
  tituloPassoMax: 120,
  passosMin: 1,
  passosMax: 30,
  atrasoMaxDias: 365,
} as const;

export interface PassoRascunho {
  canal: string;
  titulo: string;
  /** Texto do input numérico (pode vir vazio). */
  atrasoDias: string;
}

export interface CadenciaRascunho {
  nome: string;
  descricao: string;
  segmento: string;
  passos: PassoRascunho[];
}

/**
 * Passo gravado em sales_cadences.steps. O banco lê duas chaves diferentes para o
 * mesmo atraso: `delay_days` (enroll_in_cadence, 1º passo) e `day` (advance_cadence_step).
 * Gravamos as duas com o mesmo valor para as duas funções enxergarem o atraso.
 */
export type PassoCadenciaJson = {
  order: number;
  channel: string;
  title: string;
  delay_days: number;
  day: number;
};

export interface CadenciaPayload {
  p_name: string;
  p_description: string;
  p_steps: Json;
  p_target_segment?: string;
}

const CANAIS_VALIDOS: ReadonlySet<string> = new Set(CANAIS_CADENCIA.map((c) => c.value));

export function rotuloCanal(canal: string): string {
  return CANAIS_CADENCIA.find((c) => c.value === canal)?.label ?? canal;
}

/** Converte o texto do input em inteiro de dias; vazio vira 0 (sem espera). */
export function parseAtrasoDias(texto: string): number {
  const t = texto.trim();
  if (t === '') return 0;
  if (!/^\d+$/.test(t)) return Number.NaN;
  return Number(t);
}

export function validarPasso(passo: PassoRascunho, indice: number): PassoCadenciaJson {
  const n = indice + 1;
  if (!CANAIS_VALIDOS.has(passo.canal)) {
    throw new ErroDeRegra(`Passo ${n}: escolha um canal válido.`);
  }
  const titulo = passo.titulo.trim();
  if (titulo.length < LIMITES_CADENCIA.tituloPassoMin) {
    throw new ErroDeRegra(`Passo ${n}: descreva a ação (mínimo ${LIMITES_CADENCIA.tituloPassoMin} caracteres).`);
  }
  if (titulo.length > LIMITES_CADENCIA.tituloPassoMax) {
    throw new ErroDeRegra(`Passo ${n}: descrição passa de ${LIMITES_CADENCIA.tituloPassoMax} caracteres.`);
  }
  const atraso = parseAtrasoDias(passo.atrasoDias);
  if (!Number.isInteger(atraso) || atraso < 0 || atraso > LIMITES_CADENCIA.atrasoMaxDias) {
    throw new ErroDeRegra(`Passo ${n}: a espera deve ser um número inteiro de 0 a ${LIMITES_CADENCIA.atrasoMaxDias} dias.`);
  }
  return { order: n, channel: passo.canal, title: titulo, delay_days: atraso, day: atraso };
}

/** Valida o rascunho inteiro e devolve os argumentos de create_cadence. */
export function montarCadencia(rascunho: CadenciaRascunho): CadenciaPayload {
  const nome = rascunho.nome.trim();
  if (nome.length < LIMITES_CADENCIA.nomeMin) {
    throw new ErroDeRegra(`Informe o nome da cadência (mínimo ${LIMITES_CADENCIA.nomeMin} caracteres).`);
  }
  if (nome.length > LIMITES_CADENCIA.nomeMax) {
    throw new ErroDeRegra(`O nome da cadência passa de ${LIMITES_CADENCIA.nomeMax} caracteres.`);
  }
  const descricao = rascunho.descricao.trim();
  if (descricao.length > LIMITES_CADENCIA.descricaoMax) {
    throw new ErroDeRegra(`A descrição passa de ${LIMITES_CADENCIA.descricaoMax} caracteres.`);
  }
  const segmento = rascunho.segmento.trim();
  if (segmento.length > LIMITES_CADENCIA.segmentoMax) {
    throw new ErroDeRegra(`O segmento passa de ${LIMITES_CADENCIA.segmentoMax} caracteres.`);
  }
  if (rascunho.passos.length < LIMITES_CADENCIA.passosMin) {
    throw new ErroDeRegra('Adicione pelo menos um passo à cadência.');
  }
  if (rascunho.passos.length > LIMITES_CADENCIA.passosMax) {
    throw new ErroDeRegra(`Uma cadência pode ter no máximo ${LIMITES_CADENCIA.passosMax} passos.`);
  }
  const passos = rascunho.passos.map(validarPasso);
  return {
    p_name: nome,
    p_description: descricao,
    p_steps: passos,
    ...(segmento ? { p_target_segment: segmento } : {}),
  };
}

// ===================== INSCRIÇÃO NA CADÊNCIA =====================

export interface InscricaoExistente {
  cadence_id: string | null;
  company_id: string | null;
  status: string | null;
  current_step: number | null;
}

export interface InscricaoEntrada {
  cadenciaId: string;
  empresaId: string;
  contatoId: string;
  userId: string | undefined;
  cadenciaAtiva: boolean;
}

export interface InscricaoPayload {
  p_cadence_id: string;
  p_company_id: string;
  p_contact_id?: string;
  p_user_id: string;
}

/**
 * enroll_in_cadence não checa dono da empresa nem se a cadência está ativa,
 * e sempre exige p_user_id (a RLS de cadence_enrollments compara user_id com auth.uid()).
 */
export function validarInscricao(e: InscricaoEntrada): InscricaoPayload {
  if (!e.userId) throw new ErroDeRegra('Sessão expirada. Entre novamente para inscrever a empresa.');
  if (!e.cadenciaId) throw new ErroDeRegra('Escolha a cadência.');
  if (!e.empresaId) throw new ErroDeRegra('Escolha a empresa.');
  if (!e.cadenciaAtiva) throw new ErroDeRegra('Esta cadência está desativada e não aceita novas inscrições.');
  return {
    p_cadence_id: e.cadenciaId,
    p_company_id: e.empresaId,
    p_user_id: e.userId,
    ...(e.contatoId ? { p_contact_id: e.contatoId } : {}),
  };
}

/** A tabela tem UNIQUE (cadence_id, company_id): reinscrever reativa e volta à etapa 1. */
export function encontrarInscricao(
  inscricoes: InscricaoExistente[],
  cadenciaId: string,
  empresaId: string,
): InscricaoExistente | undefined {
  return inscricoes.find((i) => i.cadence_id === cadenciaId && i.company_id === empresaId);
}

export const STATUS_INSCRICAO: Record<string, string> = {
  active: 'Ativa',
  paused: 'Pausada',
  completed: 'Concluída',
  replied: 'Respondeu',
  bounced: 'Devolvida',
  opted_out: 'Saiu da lista',
};

// ===================== REGRA DE AUTOMAÇÃO =====================

const GATILHOS_VALIDOS: ReadonlySet<string> = new Set(TRIGGER_OPTIONS.map((t) => t.value));
const ACOES_VALIDAS: ReadonlySet<string> = new Set(ACTION_OPTIONS.map((a) => a.value));
const OPERADORES_VALIDOS: ReadonlySet<string> = new Set(['eq', 'neq', 'gt', 'lt', 'gte', 'lte', 'contains']);
const OPERADORES_NUMERICOS: ReadonlySet<string> = new Set(['gt', 'lt', 'gte', 'lte']);

export const LIMITES_REGRA = { nomeMin: 3, nomeMax: 100, descricaoMax: 500, acoesMax: 10, condicoesMax: 10 } as const;

export interface RegraPayload {
  p_name: string;
  p_trigger_type: string;
  p_actions: Json;
  p_description?: string;
  p_conditions: Json;
  p_trigger_config: Json;
  p_user_id: string;
}

function textoDoCampo(config: Record<string, unknown>, chave: string): string {
  const v = config[chave];
  return typeof v === 'string' ? v.trim() : '';
}

export function validarAcao(acao: AutomationAction, indice: number): void {
  const n = indice + 1;
  if (!ACOES_VALIDAS.has(acao.type)) throw new ErroDeRegra(`Ação ${n}: tipo inválido.`);
  const cfg = acao.config ?? {};
  switch (acao.type) {
    case 'create_alert':
    case 'create_task':
      if (!textoDoCampo(cfg, 'title')) throw new ErroDeRegra(`Ação ${n}: informe o título.`);
      break;
    case 'update_stage':
      if (!textoDoCampo(cfg, 'stage')) throw new ErroDeRegra(`Ação ${n}: escolha o novo estágio.`);
      break;
    case 'add_tag':
      if (!textoDoCampo(cfg, 'tag')) throw new ErroDeRegra(`Ação ${n}: informe a tag.`);
      break;
    case 'send_notification':
      if (!textoDoCampo(cfg, 'message')) throw new ErroDeRegra(`Ação ${n}: informe a mensagem da notificação.`);
      break;
    case 'update_score': {
      const delta = Number(cfg.delta);
      if (!Number.isFinite(delta) || delta === 0 || Math.abs(delta) > 100) {
        throw new ErroDeRegra(`Ação ${n}: a variação de score deve ser diferente de 0 e ficar entre -100 e 100.`);
      }
      break;
    }
    default:
      break;
  }
}

export function validarCondicao(c: AutomationCondition, indice: number): void {
  const n = indice + 1;
  if (!c.field.trim()) throw new ErroDeRegra(`Condição ${n}: escolha o campo.`);
  if (!OPERADORES_VALIDOS.has(c.operator)) throw new ErroDeRegra(`Condição ${n}: operador inválido.`);
  const valor = String(c.value).trim();
  if (valor === '') throw new ErroDeRegra(`Condição ${n}: informe o valor.`);
  if (OPERADORES_NUMERICOS.has(c.operator) && !Number.isFinite(Number(valor))) {
    throw new ErroDeRegra(`Condição ${n}: este operador exige um valor numérico.`);
  }
}

/** Valida a regra completa e devolve os argumentos de create_automation_rule_v2. */
export function montarRegraAutomacao(dados: CreateRuleData, userId: string | undefined): RegraPayload {
  if (!userId) throw new ErroDeRegra('Sessão expirada. Entre novamente para criar a regra.');
  const nome = dados.name.trim();
  if (nome.length < LIMITES_REGRA.nomeMin) {
    throw new ErroDeRegra(`Informe o nome da regra (mínimo ${LIMITES_REGRA.nomeMin} caracteres).`);
  }
  if (nome.length > LIMITES_REGRA.nomeMax) throw new ErroDeRegra(`O nome da regra passa de ${LIMITES_REGRA.nomeMax} caracteres.`);
  const descricao = (dados.description ?? '').trim();
  if (descricao.length > LIMITES_REGRA.descricaoMax) {
    throw new ErroDeRegra(`A descrição passa de ${LIMITES_REGRA.descricaoMax} caracteres.`);
  }
  if (!GATILHOS_VALIDOS.has(dados.trigger_type)) throw new ErroDeRegra('Escolha um gatilho válido.');
  if (dados.trigger_type === 'no_contact_days') {
    const dias = Number(dados.trigger_config.min_days);
    if (!Number.isInteger(dias) || dias < 1 || dias > 365) {
      throw new ErroDeRegra('Informe os dias sem contato (inteiro de 1 a 365).');
    }
  }
  if (dados.actions.length < 1) throw new ErroDeRegra('Adicione pelo menos uma ação.');
  if (dados.actions.length > LIMITES_REGRA.acoesMax) {
    throw new ErroDeRegra(`Uma regra pode ter no máximo ${LIMITES_REGRA.acoesMax} ações.`);
  }
  if (dados.conditions.length > LIMITES_REGRA.condicoesMax) {
    throw new ErroDeRegra(`Uma regra pode ter no máximo ${LIMITES_REGRA.condicoesMax} condições.`);
  }
  dados.actions.forEach(validarAcao);
  dados.conditions.forEach(validarCondicao);
  return {
    p_name: nome,
    p_trigger_type: dados.trigger_type,
    p_actions: dados.actions as unknown as Json,
    p_conditions: dados.conditions as unknown as Json,
    p_trigger_config: dados.trigger_config as unknown as Json,
    p_user_id: userId,
    ...(descricao ? { p_description: descricao } : {}),
  };
}

// ===================== EVENTO DE WORKFLOW =====================

export const LIMITES_EVENTO = { tipoMin: 3, tipoMax: 60, payloadMax: 4000 } as const;

const SLUG_EVENTO = /^[a-z][a-z0-9_.-]*$/;

export interface EventoEntrada {
  tipo: string;
  empresaId: string;
  /** JSON em texto; vazio = sem dados extras. */
  payload: string;
  userId: string | undefined;
}

export interface EventoPayload {
  p_event_type: string;
  p_entity_type: string;
  p_entity_id: string;
  p_payload: Json;
  p_user_id: string;
}

/**
 * trigger_workflow_event grava uma interação com company_id só quando entity_type = 'company';
 * para qualquer outro tipo company_id e contact_id ficam nulos e o CHECK chk_interaction_target
 * rejeita o INSERT. Por isso o front só aceita 'company'.
 */
export function montarEventoWorkflow(e: EventoEntrada): EventoPayload {
  if (!e.userId) throw new ErroDeRegra('Sessão expirada. Entre novamente para registrar o evento.');
  const tipo = e.tipo.trim().toLowerCase();
  if (tipo.length < LIMITES_EVENTO.tipoMin || tipo.length > LIMITES_EVENTO.tipoMax) {
    throw new ErroDeRegra(`O tipo do evento deve ter de ${LIMITES_EVENTO.tipoMin} a ${LIMITES_EVENTO.tipoMax} caracteres.`);
  }
  if (!SLUG_EVENTO.test(tipo)) {
    throw new ErroDeRegra('Tipo do evento: use letras minúsculas, números, ponto, hífen ou sublinhado (ex.: proposta_enviada).');
  }
  if (!e.empresaId) throw new ErroDeRegra('Escolha a empresa do evento.');
  return {
    p_event_type: tipo,
    p_entity_type: 'company',
    p_entity_id: e.empresaId,
    p_payload: parsePayloadJson(e.payload),
    p_user_id: e.userId,
  };
}

/** Texto vazio vira objeto vazio; só aceita objeto JSON (não array/primitivo). */
export function parsePayloadJson(texto: string): Json {
  const t = texto.trim();
  if (t === '') return {};
  if (t.length > LIMITES_EVENTO.payloadMax) {
    throw new ErroDeRegra(`Os dados extras passam de ${LIMITES_EVENTO.payloadMax} caracteres.`);
  }
  let valor: unknown;
  try {
    valor = JSON.parse(t);
  } catch {
    throw new ErroDeRegra('Os dados extras não são um JSON válido.');
  }
  if (valor === null || typeof valor !== 'object' || Array.isArray(valor)) {
    throw new ErroDeRegra('Os dados extras devem ser um objeto JSON, ex.: {"valor": 1000}.');
  }
  return valor as Json;
}

// ===================== TAREFA AGENDADA =====================

export const TIPOS_TAREFA_SUGERIDOS = [
  { value: 'follow_up', label: 'Follow-up' },
  { value: 'enviar_proposta', label: 'Enviar proposta' },
  { value: 'revisar_carteira', label: 'Revisar carteira' },
  { value: 'reativar_cliente', label: 'Reativar cliente' },
] as const;

export const LIMITES_TAREFA = { tipoMin: 3, tipoMax: 60, antecedenciaMinMs: 60_000, horizonteMaxDias: 730 } as const;

export interface TarefaEntrada {
  empresaId: string;
  tipo: string;
  /** Valor do input datetime-local (AAAA-MM-DDTHH:mm), hora local. */
  quando: string;
  payload: string;
  userId: string | undefined;
}

export interface TarefaPayload {
  p_company_id: string;
  p_task_type: string;
  p_scheduled_for: string;
  p_payload: Json;
  p_user_id: string;
}

/** datetime-local (hora local) -> ISO; inválido vira null. */
export function datetimeLocalParaIso(valor: string): string | null {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(valor)) return null;
  const d = new Date(valor);
  return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

/**
 * O banco aceita qualquer data (inclusive passada) e qualquer texto como tipo;
 * a regra de "agendar só para o futuro" e o formato do tipo são do front.
 */
export function montarTarefaAgendada(e: TarefaEntrada, agora: Date = new Date()): TarefaPayload {
  if (!e.userId) throw new ErroDeRegra('Sessão expirada. Entre novamente para agendar a tarefa.');
  if (!e.empresaId) throw new ErroDeRegra('Escolha a empresa da tarefa.');
  const tipo = e.tipo.trim().toLowerCase();
  if (tipo.length < LIMITES_TAREFA.tipoMin || tipo.length > LIMITES_TAREFA.tipoMax) {
    throw new ErroDeRegra(`O tipo da tarefa deve ter de ${LIMITES_TAREFA.tipoMin} a ${LIMITES_TAREFA.tipoMax} caracteres.`);
  }
  if (!SLUG_EVENTO.test(tipo)) {
    throw new ErroDeRegra('Tipo da tarefa: use letras minúsculas, números, ponto, hífen ou sublinhado (ex.: follow_up).');
  }
  const iso = datetimeLocalParaIso(e.quando);
  if (!iso) throw new ErroDeRegra('Informe a data e a hora do agendamento.');
  const alvo = new Date(iso).getTime();
  if (alvo < agora.getTime() + LIMITES_TAREFA.antecedenciaMinMs) {
    throw new ErroDeRegra('Agende para pelo menos 1 minuto no futuro.');
  }
  if (alvo > agora.getTime() + LIMITES_TAREFA.horizonteMaxDias * 86_400_000) {
    throw new ErroDeRegra(`Agende no máximo ${LIMITES_TAREFA.horizonteMaxDias} dias à frente.`);
  }
  return {
    p_company_id: e.empresaId,
    p_task_type: tipo,
    p_scheduled_for: iso,
    p_payload: parsePayloadJson(e.payload),
    p_user_id: e.userId,
  };
}
