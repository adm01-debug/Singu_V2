/* eslint-disable max-lines -- orquestrador do motor de automacao: leitura de contexto e acoes no mesmo arquivo porque a edge e publicada como arquivo unico. */
import { normalizeActions, ruleMatches, type AutomationAction, type AutomationEvent, type AutomationRule, type ContactSnapshot } from "./automation.ts";
import { bestEffortWrite } from "./best-effort-write.ts";

/** Forma mínima do cliente Supabase usada aqui (sem genérico <Database>). */
// deno-lint-ignore no-explicit-any
// eslint-disable-next-line @typescript-eslint/no-explicit-any, sonarjs/redundant-type-aliases -- cliente Supabase sem generico <Database>
type Db = any;

interface ExecuteOptions {
  contactId: string;
  userId: string;
  event?: AutomationEvent;
  /** Limite por execução para não travar a edge function com base grande. */
  maxRules?: number;
  /**
   * MARK-001: simula a regra sem efeito colateral. As ações são avaliadas,
   * mas nada é gravado (nem tabelas de efeito, nem `automation_logs`, nem o
   * contador `execution_count`) e `outcomes[].effect` diz o que aconteceria.
   */
  dryRun?: boolean;
}

export interface ActionOutcome {
  type: string;
  ok: boolean;
  error?: string;
  /** MARK-001: verdadeiro quando a ação foi apenas simulada (nada gravado). */
  simulated?: boolean;
  /** MARK-001: descrição do efeito que a ação teria neste contato (modo simulação). */
  effect?: string;
}

export interface ExecutionSummary {
  ruleId: string;
  ruleName: string;
  success: boolean;
  outcomes: ActionOutcome[];
  error: string | null;
  /** true quando a regra casou mas já rodou para este contato dentro da janela. */
  skipped?: boolean;
}

/** Janela padrão de recorrência: uma regra não repete a mesma ação no mesmo contato antes disso. */
export const JANELA_PADRAO_HORAS = 24;
/** Teto da janela configurável (`trigger_config.cooldown_hours`). */
export const JANELA_MAXIMA_HORAS = 168;

/**
 * MARK-002 — janela de recorrência por regra.
 *
 * O cron roda a cada 30 min e `no_contact_days` casa todo dia: sem janela a
 * mesma regra criava tarefa/alerta repetido para o mesmo contato. A regra pode
 * pedir um intervalo diferente em `trigger_config.cooldown_hours` (ou
 * `window_hours`); ausente ou inválido cai em 24h, e o teto de 7 dias evita
 * configurar uma regra que nunca repete.
 */
export function janelaDeRecorrenciaHoras(rule: { trigger_config?: unknown }): number {
  const cfg = (rule.trigger_config ?? {}) as Record<string, unknown>;
  const bruto = cfg.cooldown_hours ?? cfg.window_hours;
  const n = typeof bruto === "number" ? bruto : Number(bruto);
  if (!Number.isFinite(n) || n <= 0) return JANELA_PADRAO_HORAS;
  return Math.min(Math.round(n), JANELA_MAXIMA_HORAS);
}

interface LogRecente {
  rule_id?: unknown;
  trigger_entity_id?: unknown;
  executed_at?: unknown;
}

/** Chave de idempotência do motor: uma regra por contato. */
export function chaveExecucao(ruleId: string, entityId: string): string {
  return `${ruleId}|${entityId}`;
}

/** Maior `executed_at` (em ms) de cada chave regra|entidade. */
export function ultimaExecucaoPorChave(logs: LogRecente[]): Map<string, number> {
  const ultimas = new Map<string, number>();
  for (const log of logs) {
    if (typeof log.rule_id !== "string" || typeof log.trigger_entity_id !== "string") continue;
    if (typeof log.executed_at !== "string") continue;
    const quando = Date.parse(log.executed_at);
    if (!Number.isFinite(quando)) continue;
    const chave = chaveExecucao(log.rule_id, log.trigger_entity_id);
    const anterior = ultimas.get(chave);
    if (anterior === undefined || quando > anterior) ultimas.set(chave, quando);
  }
  return ultimas;
}

/** true quando a regra já rodou para este contato dentro da janela. */
export function devePularPorRecorrencia(
  ultima: number | undefined,
  agora: Date,
  janelaHoras: number,
): boolean {
  if (ultima === undefined) return false;
  return agora.getTime() - ultima < janelaHoras * 3_600_000;
}

const STAGE_LABELS: Record<string, string> = {
  lead: "Lead",
  prospect: "Prospect",
  active: "Ativo",
  at_risk: "Em Risco",
  advocate: "Advocate",
  churned: "Perdido",
};

function todayISO(now: Date): string {
  return now.toISOString().slice(0, 10);
}

function txt(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const s = value.trim();
  return s ? s : null;
}

function delta(value: unknown): number {
  const n = typeof value === "number" ? value : Number(value);
  return Number.isFinite(n) ? n : 0;
}

/** Percentual opcional 0-100 (confidence/probability); ausente ou inválido = null. */
function tipoConfianca(value: unknown): number | null {
  if (value === null || value === undefined || value === "") return null;
  const n = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(n)) return null;
  return Math.min(100, Math.max(0, Math.round(n)));
}

/**
 * MARK-005: ações que gravam achados derivados da regra no contato. Ficam fora
 * de `runAction` porque somavam complexidade cognitiva ao switch de ações.
 */
/** Valores aceitos por `create_insight`/`create_hidden_objection` (usados também na simulação). */
const CATEGORIAS_INSIGHT = ["opportunity", "risk", "pattern", "suggestion"];
const SEVERIDADES_OBJECAO = ["high", "medium", "low"];

async function acaoDeAchado(
  db: Db,
  tipo: string,
  cfg: Record<string, unknown>,
  contact: ContactSnapshot,
  userId: string,
  ruleName: string,
): Promise<void> {
  switch (tipo) {
    case "create_insight": {
      const categoria = txt(cfg.category) ?? "suggestion";
      if (!CATEGORIAS_INSIGHT.includes(categoria)) throw new Error(`config.category inválida: ${categoria}`);
      const title = txt(cfg.title) ?? ruleName;
      const content = txt(cfg.content) ?? `Gerado pela automação "${ruleName}".`;
      // Colunas reais de `public.insights` (sem `type`/`content`): `description`
      // carrega o texto e `source` marca a origem para a UI e para auditoria.
      const { error } = await db.from("insights").insert({
        user_id: userId,
        contact_id: contact.id,
        title,
        description: content,
        category: categoria,
        confidence: tipoConfianca(cfg.confidence),
        actionable: false,
        source: "automation_rule",
      });
      if (error) throw new Error(error.message);
      break;
    }

    case "create_hidden_objection": {
      const severidade = txt(cfg.severity) ?? "medium";
      if (!SEVERIDADES_OBJECAO.includes(severidade)) throw new Error(`config.severity inválida: ${severidade}`);
      const objectionType = txt(cfg.objection_type) ?? "nao_dito";
      // A UI já pode ter registrado esta objeção: não duplicar.
      const { data: existente, error: existErr } = await db.from("hidden_objections")
        .select("id")
        .eq("user_id", userId)
        .eq("contact_id", contact.id)
        .eq("objection_type", objectionType)
        .maybeSingle();
      if (existErr) throw new Error(existErr.message);
      if (existente) break;
      const { error } = await db.from("hidden_objections").insert({
        user_id: userId,
        contact_id: contact.id,
        objection_type: objectionType,
        indicator: txt(cfg.indicator) ?? `Automação: ${ruleName}`,
        severity: severidade,
        probability: tipoConfianca(cfg.probability),
      });
      if (error) throw new Error(error.message);
      break;
    }

    default:
      throw new Error(`tipo de ação não suportado: ${tipo}`);
  }
}

/**
 * Aplica uma ação e devolve o que aconteceu. Nunca lança: cada ação é isolada,
 * o resto da regra continua e o erro fica registrado em `automation_logs`.
 */
async function runAction(
  db: Db,
  action: AutomationAction,
  contact: ContactSnapshot,
  userId: string,
  ruleName: string,
  now: Date,
): Promise<ActionOutcome> {
  const cfg = action.config ?? {};
  try {
    switch (action.type) {
      case "create_insight":
      case "create_hidden_objection": {
        await acaoDeAchado(db, action.type, action.config ?? {}, contact, userId, ruleName);
        break;
      }

      case "create_alert": {
        const title = txt(cfg.title) ?? `Automação: ${ruleName}`;
        const { error } = await db.from("alerts").insert({
          user_id: userId,
          contact_id: contact.id,
          title,
          message: title,
          type: "automation",
          priority: txt(cfg.priority) ?? "medium",
          action_url: `/contatos/${contact.id}`,
          status: "active",
        });
        if (error) throw new Error(error.message);
        break;
      }

      case "create_task": {
        const title = txt(cfg.title) ?? `Follow-up: ${ruleName}`;
        const dueDays = Math.max(0, delta(cfg.due_days ?? 1));
        const due = new Date(now.getTime() + dueDays * 86_400_000);
        const { error } = await db.from("tasks").insert({
          user_id: userId,
          contact_id: contact.id,
          title,
          description: txt(cfg.description) ?? `Criada pela automação "${ruleName}".`,
          due_date: todayISO(due),
          priority: txt(cfg.priority) ?? "medium",
          status: "pending",
          task_type: "automation",
        });
        if (error) throw new Error(error.message);
        break;
      }

      case "update_stage": {
        const stage = txt(cfg.stage);
        if (!stage) throw new Error("config.stage ausente");
        if (contact.relationship_stage === stage) {
          return { type: action.type, ok: true };
        }
        const { error } = await db.from("contacts")
          .update({ relationship_stage: stage })
          .eq("id", contact.id)
          .eq("user_id", userId);
        if (error) throw new Error(error.message);
        contact.relationship_stage = stage;
        break;
      }

      case "add_tag": {
        const tag = txt(cfg.tag);
        if (!tag) throw new Error("config.tag ausente");
        const atuais = contact.tags ?? [];
        if (atuais.includes(tag)) return { type: action.type, ok: true };
        const tags = [...atuais, tag];
        const { error } = await db.from("contacts")
          .update({ tags, tags_array: tags })
          .eq("id", contact.id)
          .eq("user_id", userId);
        if (error) throw new Error(error.message);
        contact.tags = tags;
        break;
      }

      case "send_notification": {
        const message = txt(cfg.message) ?? `Automação "${ruleName}" disparou.`;
        const title = txt(cfg.title) ?? ruleName;
        const { error } = await db.from("notifications").insert({
          user_id: userId,
          title,
          message,
          type: "automation",
          action_url: `/contatos/${contact.id}`,
          entity_type: "contact",
          entity_id: contact.id,
        });
        if (error) throw new Error(error.message);
        break;
      }

      case "update_score": {
        const change = delta(cfg.delta);
        if (!change) return { type: action.type, ok: true };
        const atual = contact.relationship_score ?? 0;
        const novo = Math.min(100, Math.max(0, atual + change));
        const { error } = await db.from("contacts")
          .update({ relationship_score: novo })
          .eq("id", contact.id)
          .eq("user_id", userId);
        if (error) throw new Error(error.message);
        contact.relationship_score = novo;
        break;
      }

      case "enroll_in_sequence": {
        const sequenceId = txt(cfg.sequence_id);
        if (!sequenceId) throw new Error("config.sequence_id ausente");
        const { data: sequence, error: seqError } = await db.from("sequences")
          .select("id, is_active, status")
          .eq("id", sequenceId)
          .eq("user_id", userId)
          .maybeSingle();
        if (seqError) throw new Error(seqError.message);
        if (!sequence) throw new Error("sequência não encontrada");
        if (sequence.is_active === false || (sequence.status && sequence.status !== "active")) {
          throw new Error("sequência inativa");
        }
        const { data: existente, error: existErr } = await db.from("sequence_enrollments")
          .select("id")
          .eq("sequence_id", sequenceId)
          .eq("contact_id", contact.id)
          .eq("user_id", userId)
          .in("status", ["active", "paused"])
          .maybeSingle();
        if (existErr) throw new Error(existErr.message);
        if (existente) break;
        const { error } = await db.from("sequence_enrollments").insert({
          user_id: userId,
          sequence_id: sequenceId,
          contact_id: contact.id,
          status: "active",
          current_step: 0,
          metadata: { source: "automation_rule", rule_name: ruleName },
        });
        if (error) throw new Error(error.message);
        break;
      }

      default:
        throw new Error(`tipo de ação não suportado: ${action.type}`);
    }
    return { type: action.type, ok: true };
  } catch (error) {
    return { type: action.type, ok: false, error: error instanceof Error ? error.message : String(error) };
  }
}

/**
 * MARK-001: avalia uma ação em modo de simulação. Não escreve nada — só lê o
 * necessário para saber se a ação faria algo (sequência existe/está ativa,
 * inscrição/objeção já existe) — e devolve em `effect` o que aconteceria
 * neste contato. Configuração inválida vira `ok: false`, como na execução real.
 */
async function simulateAction(
  db: Db,
  action: AutomationAction,
  contact: ContactSnapshot,
  userId: string,
  ruleName: string,
): Promise<ActionOutcome> {
  const cfg = action.config ?? {};
  const simulado = (effect: string): ActionOutcome => ({ type: action.type, ok: true, simulated: true, effect });
  try {
    switch (action.type) {
      case "create_insight": {
        const categoria = txt(cfg.category) ?? "suggestion";
        if (!CATEGORIAS_INSIGHT.includes(categoria)) throw new Error(`config.category inválida: ${categoria}`);
        return simulado(`criaria o insight (${categoria}) "${txt(cfg.title) ?? ruleName}"`);
      }

      case "create_hidden_objection": {
        const severidade = txt(cfg.severity) ?? "medium";
        if (!SEVERIDADES_OBJECAO.includes(severidade)) throw new Error(`config.severity inválida: ${severidade}`);
        const objectionType = txt(cfg.objection_type) ?? "nao_dito";
        const { data: existente, error } = await db.from("hidden_objections")
          .select("id")
          .eq("user_id", userId)
          .eq("contact_id", contact.id)
          .eq("objection_type", objectionType)
          .maybeSingle();
        if (error) throw new Error(error.message);
        if (existente) return simulado(`objeção oculta "${objectionType}" já registrada neste contato`);
        return simulado(`registraria a objeção oculta "${objectionType}" (${severidade})`);
      }

      case "create_alert": {
        const alertTitle = txt(cfg.title) ?? `Automação: ${ruleName}`;
        return simulado(`criaria o alerta "${alertTitle}"`);
      }

      case "create_task": {
        const dueDays = Math.max(0, delta(cfg.due_days ?? 1));
        const title = txt(cfg.title) ?? `Follow-up: ${ruleName}`;
        return simulado(`criaria a tarefa "${title}" para daqui a ${dueDays} dia(s)`);
      }

      case "update_stage": {
        const stage = txt(cfg.stage);
        if (!stage) throw new Error("config.stage ausente");
        if (contact.relationship_stage === stage) return simulado(`contato já está no estágio "${stage}"`);
        return simulado(`mudaria o estágio de "${contact.relationship_stage ?? "—"}" para "${stage}"`);
      }

      case "add_tag": {
        const tag = txt(cfg.tag);
        if (!tag) throw new Error("config.tag ausente");
        if ((contact.tags ?? []).includes(tag)) return simulado(`contato já tem a tag "${tag}"`);
        return simulado(`adicionaria a tag "${tag}"`);
      }

      case "send_notification": {
        return simulado(`enviaria a notificação "${txt(cfg.title) ?? ruleName}"`);
      }

      case "update_score": {
        const change = delta(cfg.delta);
        if (!change) return simulado("score não mudaria (variação zero)");
        const atual = contact.relationship_score ?? 0;
        const novo = Math.min(100, Math.max(0, atual + change));
        if (novo === atual) return simulado(`score já está no limite (${atual})`);
        return simulado(`mudaria o score de ${atual} para ${novo}`);
      }

      case "enroll_in_sequence": {
        const sequenceId = txt(cfg.sequence_id);
        if (!sequenceId) throw new Error("config.sequence_id ausente");
        const { data: sequence, error: seqError } = await db.from("sequences")
          .select("id, is_active, status")
          .eq("id", sequenceId)
          .eq("user_id", userId)
          .maybeSingle();
        if (seqError) throw new Error(seqError.message);
        if (!sequence) throw new Error("sequência não encontrada");
        if (sequence.is_active === false || (sequence.status && sequence.status !== "active")) {
          throw new Error("sequência inativa");
        }
        const { data: existente, error: existErr } = await db.from("sequence_enrollments")
          .select("id")
          .eq("sequence_id", sequenceId)
          .eq("contact_id", contact.id)
          .eq("user_id", userId)
          .in("status", ["active", "paused"])
          .maybeSingle();
        if (existErr) throw new Error(existErr.message);
        if (existente) return simulado("contato já inscrito nesta sequência");
        return simulado("inscreveria o contato nesta sequência");
      }

      default:
        throw new Error(`tipo de ação não suportado: ${action.type}`);
    }
  } catch (error) {
    return {
      type: action.type,
      ok: false,
      simulated: true,
      error: error instanceof Error ? error.message : String(error),
    };
  }
}

/**
 * MARK-005: estado que os gatilhos novos precisam e que não vem na linha do
 * contato. Cada consulta só roda quando alguma regra ativa usa o gatilho, para
 * não custar nada nas avaliações disparadas por interação.
 */
async function dadosDosGatilhos(
  db: Db,
  contact: ContactSnapshot,
  companyId: string | null,
  userId: string,
  tipos: Set<string>,
  now: Date,
): Promise<AutomationEvent> {
  const extra: AutomationEvent = {};

  if (tipos.has("cadence_overdue")) {
    // Várias cadências ativas por contato: vale o passo mais vencido.
    const { data } = await db.from("cadence_enrollments")
      .select("next_action_at")
      .eq("user_id", userId)
      .eq("contact_id", contact.id)
      .eq("status", "active")
      .not("next_action_at", "is", null)
      .order("next_action_at", { ascending: true })
      .limit(1);
    const proximo = Array.isArray(data) ? (data[0] as { next_action_at?: string } | undefined)?.next_action_at : null;
    const ts = proximo ? Date.parse(proximo) : Number.NaN;
    extra.cadenceOverdueDays = Number.isNaN(ts) ? null : (now.getTime() - ts) / 86_400_000;
  }

  if (tipos.has("interaction_sentiment") || tipos.has("objection_keywords")) {
    const { data } = await db.from("interactions")
      .select("sentiment, content")
      .eq("user_id", userId)
      .eq("contact_id", contact.id)
      .order("created_at", { ascending: false })
      .limit(1);
    const ultima = Array.isArray(data) ? data[0] as { sentiment?: string; content?: string } | undefined : undefined;
    extra.lastInteraction = ultima
      ? { sentiment: txt(ultima.sentiment), content: txt(ultima.content) }
      : null;
  }

  if (tipos.has("health_score_drop") && companyId) {
    // customer_health_scores não tem contact_id: o score é da empresa.
    const { data } = await db.from("customer_health_scores")
      .select("health_score, score_date")
      .eq("user_id", userId)
      .eq("company_id", companyId)
      .order("score_date", { ascending: false })
      .limit(2);
    const linhas = Array.isArray(data) ? data as { health_score?: number | null }[] : [];
    const atual = Number(linhas[0]?.health_score);
    const anterior = Number(linhas[1]?.health_score);
    extra.healthScoreChange = linhas.length === 2 && Number.isFinite(atual) && Number.isFinite(anterior)
      ? atual - anterior
      : null;
  }

  return extra;
}

/**
 * Executa todas as automações ativas do usuário para um contato.
 *
 * Escreve em `automation_logs` (toda regra que dispara deixa rastro), atualiza
 * `execution_count` / `last_executed_at` / `last_error` na regra, e nunca lança:
 * falha de automação não pode derrubar o fluxo que a disparou.
 */
export async function runAutomationRules(db: Db, opts: ExecuteOptions): Promise<ExecutionSummary[]> {
  const { contactId, userId } = opts;
  const event = opts.event ?? {};
  const now = event.now ?? new Date();
  const summaries: ExecutionSummary[] = [];

  try {
    const { data: contactRow, error: contactError } = await db.from("contacts")
      .select("id, user_id, relationship_score, relationship_stage, sentiment, tags, last_interaction_at, company_id, behavior")
      .eq("id", contactId)
      .eq("user_id", userId)
      .maybeSingle();
    if (contactError || !contactRow) return summaries;

    const behavior = (contactRow.behavior && typeof contactRow.behavior === "object")
      ? contactRow.behavior as Record<string, unknown>
      : {};
    const contact: ContactSnapshot = {
      id: contactRow.id,
      user_id: contactRow.user_id,
      relationship_score: contactRow.relationship_score ?? null,
      relationship_stage: contactRow.relationship_stage ?? null,
      sentiment: contactRow.sentiment ?? null,
      tags: contactRow.tags ?? null,
      last_interaction_at: contactRow.last_interaction_at ?? null,
      disc_profile: txt(behavior.discProfile ?? behavior.disc),
      disc_confidence: typeof behavior.discConfidence === "number" ? behavior.discConfidence : null,
    };

    const { data: rules, error: rulesError } = await db.from("automation_rules")
      .select("id, user_id, name, is_active, trigger_type, trigger_config, conditions, actions")
      .eq("user_id", userId)
      .eq("is_active", true)
      .limit(opts.maxRules ?? 200);
    if (rulesError || !rules?.length) return summaries;

    // MARK-002: uma consulta só com o histórico recente deste contato; a janela
    // de cada regra é filtrada em memória (cada regra pode ter a sua).
    const idsRegras = (rules as AutomationRule[]).map((r) => r.id);
    const maisAntiga = new Date(now.getTime() - JANELA_MAXIMA_HORAS * 3_600_000).toISOString();
    const { data: logsRecentes, error: logsError } = await db.from("automation_logs")
      .select("rule_id, trigger_entity_id, executed_at")
      .eq("user_id", userId)
      .eq("trigger_entity_id", contactId)
      .in("rule_id", idsRegras)
      .gte("executed_at", maisAntiga);
    const ultimas = logsError ? new Map<string, number>() : ultimaExecucaoPorChave(logsRecentes ?? []);

    const tipos = new Set((rules as AutomationRule[]).map((rule) => rule.trigger_type));
    // Evento do chamador vence: em produção ele não traz estes campos, então o
    // estado lido do banco prevalece; em teste, o estado é injetado direto.
    const contexto: AutomationEvent = {
      ...(await dadosDosGatilhos(db, contact, contactRow.company_id ?? null, userId, tipos, now)),
      ...event,
      now,
    };

    for (const rule of rules as AutomationRule[]) {
      let matched = false;
      try {
        matched = ruleMatches(rule, contact, contexto);
      } catch (error) {
        summaries.push({
          ruleId: rule.id, ruleName: rule.name, success: false, outcomes: [],
          error: `avaliação falhou: ${error instanceof Error ? error.message : String(error)}`,
        });
        continue;
      }
      if (!matched) continue;

      const janela = janelaDeRecorrenciaHoras(rule);
      const ultima = ultimas.get(chaveExecucao(rule.id, contactId));
      if (devePularPorRecorrencia(ultima, now, janela)) {
        summaries.push({
          ruleId: rule.id, ruleName: rule.name, success: true, outcomes: [], error: null, skipped: true,
        });
        continue;
      }

      const actions = normalizeActions(rule.actions);
      const outcomes: ActionOutcome[] = [];
      for (const action of actions) {
        outcomes.push(
          opts.dryRun
            ? await simulateAction(db, action, contact, userId, rule.name)
            : await runAction(db, action, contact, userId, rule.name, now),
        );
      }
      const falhas = outcomes.filter((o) => !o.ok);
      const summary: ExecutionSummary = {
        ruleId: rule.id,
        ruleName: rule.name,
        success: falhas.length === 0,
        outcomes,
        error: falhas.length ? falhas.map((f) => `${f.type}: ${f.error}`).join("; ") : null,
      };
      summaries.push(summary);
      // MARK-001: simulação não grava histórico nem incrementa o contador.
      if (!opts.dryRun) await logExecution(db, rule, summary, contact, actions, userId, now);
    }
  } catch (error) {
    console.error("runAutomationRules falhou:", error instanceof Error ? error.message : String(error));
  }

  return summaries;
}

async function logExecution(
  db: Db,
  rule: AutomationRule,
  summary: ExecutionSummary,
  contact: ContactSnapshot,
  actions: AutomationAction[],
  userId: string,
  now: Date,
): Promise<void> {
  const executadas = actions.filter((_, i) => summary.outcomes[i]?.ok !== false);
  await bestEffortWrite(
    db.from("automation_logs").insert({
      user_id: userId,
      rule_id: rule.id,
      trigger_entity_type: "contact",
      trigger_entity_id: contact.id,
      actions_executed: executadas,
      success: summary.success,
      error_message: summary.error,
    }),
    "Falha ao registrar execução de automação:",
  );

  const { data: atual } = await db.from("automation_rules")
    .select("execution_count")
    .eq("id", rule.id)
    .maybeSingle();
  const contador = (atual?.execution_count ?? 0) + 1;
  await bestEffortWrite(
    db.from("automation_rules").update({
      execution_count: contador,
      last_executed_at: now.toISOString(),
      last_error: summary.error,
    }).eq("id", rule.id),
    "Falha ao atualizar contador da automação:",
  );
}

/** Descrição legível do estágio — usada em mensagens de notificação. */
export function stageLabel(stage: string | null): string {
  if (!stage) return "—";
  return STAGE_LABELS[stage] ?? stage;
}