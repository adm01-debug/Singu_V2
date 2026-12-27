/**
 * FLX-07: motor de `automation_rules`.
 *
 * A UI (`src/hooks/useAutomationRules.ts`) já cria/edita/ativa regras há muito
 * tempo, mas nada no backend as executava: `execution_count` nunca subia,
 * `automation_logs` nunca recebia linha e o efeito configurado não acontecia.
 *
 * Este módulo é puro (sem I/O): recebe a regra + o estado atual do contato e
 * decide se ela dispara. Quem executa é `runAutomationRules`, com o cliente
 * Supabase injetado.
 *
 * Contrato dos gatilhos (mesmos nomes do front):
 *  - interaction_created  : sempre que a avaliação roda por interação;
 *  - contact_stage_changed: `event.stageBefore !== contact.relationship_stage`;
 *  - score_changed        : variação >= trigger_config.threshold, respeitando
 *                           trigger_config.direction (increase|decrease);
 *  - tag_added            : `trigger_config.tag` presente nos eventos, ou
 *                           tag atual que antes não existia;
 *  - no_contact_days      : dias desde `last_interaction_at` >= min_days;
 *  - sentiment_changed    : sentiment antes diferente do atual e, se
 *                           `trigger_config.to` existir, igual a ele;
 *  - follow_up_due        : existe tarefa pendente vencida.
 *
 * MARK-005 — gatilhos que as regras padrão usam e o motor ignorava (caíam no
 * `default` e nunca disparavam):
 *  - cadence_overdue      : passo de cadência vencido há >= `days_overdue` dias
 *                           (`event.cadenceOverdueDays`, de cadence_enrollments);
 *  - interaction_sentiment: sentimento da última interação == `sentiment`
 *                           (`event.lastInteraction`);
 *  - objection_keywords   : texto da última interação contém um de `keywords`;
 *  - health_score_drop    : queda do health score da empresa >= `threshold`
 *                           (`event.healthScoreChange`, de customer_health_scores);
 *  - disc_high_compatibility: perfil DISC do contato com confiança >=
 *                           `min_score` (`contacts.behavior.discConfidence`).
 */

export interface AutomationCondition {
  field: string;
  operator: "eq" | "neq" | "gt" | "lt" | "gte" | "lte" | "contains";
  value: string | number | boolean;
}

export interface AutomationAction {
  type: string;
  config: Record<string, unknown>;
}

export interface AutomationRule {
  id: string;
  user_id: string;
  name: string;
  is_active: boolean;
  trigger_type: string;
  trigger_config: Record<string, unknown> | null;
  conditions: AutomationCondition[] | null;
  actions: AutomationAction[] | null;
}

/** Estado do contato observado (subconjunto da tabela `contacts`). */
export interface ContactSnapshot {
  id: string;
  user_id: string;
  relationship_score: number | null;
  relationship_stage: string | null;
  sentiment: string | null;
  tags: string[] | null;
  last_interaction_at: string | null;
  /** Perfil DISC declarado em `contacts.behavior` (jsonb). */
  disc_profile?: string | null;
  /** Confiança do perfil DISC (0-100), também em `contacts.behavior`. */
  disc_confidence?: number | null;
}

export interface AutomationEvent {
  /** Estado do contato imediatamente antes da mudança que gerou a avaliação. */
  previous?: Partial<ContactSnapshot>;
  /** `false` quando a avaliação não nasce de uma interação nova (mudança de contato, varredura). */
  interactionCreated?: boolean;
  /** Tags que acabaram de ser adicionadas. */
  addedTags?: string[];
  /** Há tarefa pendente vencida para o contato. */
  followUpOverdue?: boolean;
  /** Dias de atraso do passo de cadência mais vencido (cadence_enrollments). */
  cadenceOverdueDays?: number | null;
  /** Última interação registrada (interactions). */
  lastInteraction?: { sentiment: string | null; content: string | null } | null;
  /** Variação do health score da empresa: atual - anterior (negativo = queda). */
  healthScoreChange?: number | null;
  /** Relógio injetável (testes). */
  now?: Date;
}

const MS_PER_DAY = 86_400_000;

function num(value: unknown, fallback = 0): number {
  const parsed = typeof value === "number" ? value : Number(value);
  return Number.isFinite(parsed) ? parsed : fallback;
}

function str(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed ? trimmed : null;
}

function diasSemContato(lastInteraction: string | null, now: Date): number {
  if (!lastInteraction) return Number.POSITIVE_INFINITY;
  const ts = Date.parse(lastInteraction);
  if (Number.isNaN(ts)) return Number.POSITIVE_INFINITY;
  return (now.getTime() - ts) / MS_PER_DAY;
}

/** `true` quando o gatilho da regra está satisfeito para o contato. */
export function triggerMatches(
  rule: Pick<AutomationRule, "trigger_type" | "trigger_config">,
  contact: ContactSnapshot,
  event: AutomationEvent = {},
): boolean {
  const cfg = rule.trigger_config ?? {};
  const previous = event.previous ?? {};

  switch (rule.trigger_type) {
    case "interaction_created":
      // Sem a informação (execução manual da regra) continua casando.
      return event.interactionCreated !== false;

    case "contact_stage_changed":
      if (previous.relationship_stage === undefined) return false;
      return (previous.relationship_stage ?? null) !== (contact.relationship_stage ?? null);

    case "score_changed": {
      if (previous.relationship_score === undefined) return false;
      const from = num(previous.relationship_score);
      const to = num(contact.relationship_score);
      const delta = to - from;
      if (delta === 0) return false;
      const threshold = Math.abs(num(cfg.threshold, 0));
      const direction = str(cfg.direction);
      if (direction === "increase" && delta < 0) return false;
      if (direction === "decrease" && delta > 0) return false;
      // Sem direção declarada o gatilho é sobre o valor absoluto: "score passou de X".
      if (!direction) return to >= threshold;
      return Math.abs(delta) >= threshold;
    }

    case "tag_added": {
      const wanted = str(cfg.tag);
      const adicionadas = event.addedTags ?? [];
      if (wanted && adicionadas.includes(wanted)) return true;
      if (previous.tags === undefined) return false;
      const antes = new Set(previous.tags ?? []);
      const agora = contact.tags ?? [];
      return agora.some((tag) => !antes.has(tag) && (!wanted || tag === wanted));
    }

    case "no_contact_days":
      return diasSemContato(contact.last_interaction_at, event.now ?? new Date()) >= num(cfg.min_days, 0);

    case "sentiment_changed": {
      if (previous.sentiment === undefined) return false;
      const antes = previous.sentiment ?? null;
      const agora = contact.sentiment ?? null;
      if (antes === agora) return false;
      const alvo = str(cfg.to);
      return !alvo || agora === alvo;
    }

    case "follow_up_due":
      return event.followUpOverdue === true;

    case "cadence_overdue": {
      const minimo = num(cfg.days_overdue ?? cfg.min_days, 1);
      const atraso = event.cadenceOverdueDays;
      return typeof atraso === "number" && Number.isFinite(atraso) && atraso >= minimo;
    }

    case "interaction_sentiment": {
      const alvo = str(cfg.sentiment ?? cfg.to);
      const atual = str(event.lastInteraction?.sentiment);
      return !!alvo && atual === alvo;
    }

    case "objection_keywords": {
      const lista = Array.isArray(cfg.keywords)
        ? cfg.keywords.map((k) => str(k)).filter((k): k is string => !!k)
        : [];
      if (!lista.length) return false;
      const texto = (event.lastInteraction?.content ?? "").toLowerCase();
      if (!texto) return false;
      return lista.some((palavra) => texto.includes(palavra.toLowerCase()));
    }

    case "health_score_drop": {
      const limiar = num(cfg.threshold, 0);
      const variacao = event.healthScoreChange;
      if (typeof variacao !== "number" || !Number.isFinite(variacao)) return false;
      return limiar > 0 ? variacao <= -limiar : variacao < 0;
    }

    case "disc_high_compatibility": {
      const minimo = num(cfg.min_score, 0);
      if (!str(contact.disc_profile)) return false;
      const confianca = contact.disc_confidence;
      if (typeof confianca !== "number" || !Number.isFinite(confianca)) return false;
      return confianca >= minimo;
    }

    default:
      return false;
  }
}

function valorDoCampo(contact: ContactSnapshot, field: string): unknown {
  switch (field) {
    case "relationship_score":
    case "score":
      return contact.relationship_score;
    case "relationship_stage":
    case "stage":
      return contact.relationship_stage;
    case "sentiment":
      return contact.sentiment;
    case "tags":
      return contact.tags ?? [];
    default:
      return undefined;
  }
}

function comparar(atual: unknown, esperado: string | number | boolean, operator: AutomationCondition["operator"]): boolean {
  if (operator === "contains") {
    if (Array.isArray(atual)) return atual.map(String).includes(String(esperado));
    return String(atual ?? "").includes(String(esperado));
  }

  if (operator === "eq" || operator === "neq") {
    const igual = typeof esperado === "number"
      ? num(atual, Number.NaN) === esperado
      : String(atual ?? "") === String(esperado);
    return operator === "eq" ? igual : !igual;
  }

  const esquerda = num(atual, Number.NaN);
  const direita = num(esperado, Number.NaN);
  if (Number.isNaN(esquerda) || Number.isNaN(direita)) return false;
  switch (operator) {
    case "gt": return esquerda > direita;
    case "lt": return esquerda < direita;
    case "gte": return esquerda >= direita;
    case "lte": return esquerda <= direita;
    default: return false;
  }
}

/** Todas as condições declaradas precisam ser verdadeiras (E lógico). */
export function conditionsMatch(conditions: AutomationCondition[] | null, contact: ContactSnapshot): boolean {
  if (!conditions?.length) return true;
  return conditions.every((cond) => {
    if (!cond || typeof cond.field !== "string" || typeof cond.operator !== "string") return false;
    return comparar(valorDoCampo(contact, cond.field), cond.value, cond.operator);
  });
}

/** Regra dispara quando está ativa, o gatilho casa e as condições passam. */
export function ruleMatches(rule: AutomationRule, contact: ContactSnapshot, event: AutomationEvent = {}): boolean {
  if (!rule.is_active) return false;
  if (!triggerMatches(rule, contact, event)) return false;
  return conditionsMatch(rule.conditions, contact);
}

/** Valida a regra o suficiente para não gravar ações impossíveis. */
export function normalizeActions(actions: AutomationAction[] | null): AutomationAction[] {
  if (!Array.isArray(actions)) return [];
  return actions.filter((a): a is AutomationAction =>
    !!a && typeof a.type === "string" && a.type.length > 0
  ).map((a) => ({ type: a.type, config: (a.config ?? {}) as Record<string, unknown> }));
}

/** Campos de contato que uma ação pode alterar — usado para calcular `previous`. */
export const CONTACT_FIELDS = ["relationship_score", "relationship_stage", "sentiment", "tags"] as const;