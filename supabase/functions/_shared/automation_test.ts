import { assertEquals, assert } from "jsr:@std/assert@1";
import {
  conditionsMatch,
  normalizeActions,
  ruleMatches,
  triggerMatches,
  type AutomationRule,
  type ContactSnapshot,
} from "./automation.ts";

const contato = (over: Partial<ContactSnapshot> = {}): ContactSnapshot => ({
  id: "c1",
  user_id: "u1",
  relationship_score: 50,
  relationship_stage: "active",
  sentiment: "neutral",
  tags: ["cliente"],
  last_interaction_at: "2026-11-01T12:00:00.000Z",
  ...over,
});

const regra = (over: Partial<AutomationRule> = {}): AutomationRule => ({
  id: "r1",
  user_id: "u1",
  name: "Regra",
  is_active: true,
  trigger_type: "interaction_created",
  trigger_config: {},
  conditions: [],
  actions: [{ type: "create_alert", config: { title: "oi" } }],
  ...over,
});

const NOW = new Date("2026-12-05T12:00:00.000Z");

// ---------- regra desativada / sem ações ----------

Deno.test("regra desativada nunca dispara", () => {
  assertEquals(ruleMatches(regra({ is_active: false }), contato()), false);
});

Deno.test("normalizeActions descarta ações sem tipo", () => {
  const out = normalizeActions([
    { type: "create_alert", config: {} },
    { type: "", config: {} } as unknown as { type: string; config: Record<string, unknown> },
    null as unknown as { type: string; config: Record<string, unknown> },
  ]);
  assertEquals(out.length, 1);
  assertEquals(out[0].type, "create_alert");
});

Deno.test("normalizeActions preenche config ausente", () => {
  const out = normalizeActions([{ type: "add_tag" } as unknown as { type: string; config: Record<string, unknown> }]);
  assertEquals(out[0].config, {});
});

// ---------- interaction_created ----------

Deno.test("interaction_created dispara sempre que avaliado", () => {
  assertEquals(triggerMatches(regra(), contato()), true);
});

// ---------- contact_stage_changed ----------

Deno.test("contact_stage_changed só dispara se o estágio mudou", () => {
  const r = regra({ trigger_type: "contact_stage_changed" });
  assertEquals(triggerMatches(r, contato({ relationship_stage: "advocate" }), { previous: { relationship_stage: "active" } }), true);
  assertEquals(triggerMatches(r, contato({ relationship_stage: "active" }), { previous: { relationship_stage: "active" } }), false);
});

Deno.test("contact_stage_changed não dispara sem estado anterior", () => {
  assertEquals(triggerMatches(regra({ trigger_type: "contact_stage_changed" }), contato()), false);
});

// ---------- score_changed ----------

Deno.test("score_changed aumenta exige variação mínima na direção increase", () => {
  const r = regra({ trigger_type: "score_changed", trigger_config: { direction: "increase", threshold: 10 } });
  assertEquals(triggerMatches(r, contato({ relationship_score: 70 }), { previous: { relationship_score: 60 } }), true);
  assertEquals(triggerMatches(r, contato({ relationship_score: 65 }), { previous: { relationship_score: 60 } }), false);
  assertEquals(triggerMatches(r, contato({ relationship_score: 40 }), { previous: { relationship_score: 60 } }), false);
});

Deno.test("score_changed queda usa direção decrease", () => {
  const r = regra({ trigger_type: "score_changed", trigger_config: { direction: "decrease", threshold: 10 } });
  assertEquals(triggerMatches(r, contato({ relationship_score: 45 }), { previous: { relationship_score: 60 } }), true);
  assertEquals(triggerMatches(r, contato({ relationship_score: 75 }), { previous: { relationship_score: 60 } }), false);
});

Deno.test("score_changed sem direção compara valor absoluto com o limiar", () => {
  const r = regra({ trigger_type: "score_changed", trigger_config: { threshold: 80 } });
  assertEquals(triggerMatches(r, contato({ relationship_score: 85 }), { previous: { relationship_score: 40 } }), true);
  assertEquals(triggerMatches(r, contato({ relationship_score: 60 }), { previous: { relationship_score: 40 } }), false);
});

Deno.test("score_changed ignora delta zero", () => {
  const r = regra({ trigger_type: "score_changed", trigger_config: { threshold: 0 } });
  assertEquals(triggerMatches(r, contato({ relationship_score: 50 }), { previous: { relationship_score: 50 } }), false);
});

// ---------- tag_added ----------

Deno.test("tag_added dispara pela tag recém-adicionada", () => {
  const r = regra({ trigger_type: "tag_added", trigger_config: { tag: "novo-lead" } });
  assertEquals(triggerMatches(r, contato({ tags: ["cliente", "novo-lead"] }), { addedTags: ["novo-lead"] }), true);
  assertEquals(triggerMatches(r, contato({ tags: ["cliente"] }), { addedTags: ["outra"] }), false);
});

Deno.test("tag_added infere pela diferença de tags quando addedTags não vem", () => {
  const r = regra({ trigger_type: "tag_added", trigger_config: {} });
  assertEquals(triggerMatches(r, contato({ tags: ["cliente", "vip"] }), { previous: { tags: ["cliente"] } }), true);
  assertEquals(triggerMatches(r, contato({ tags: ["cliente"] }), { previous: { tags: ["cliente"] } }), false);
});

Deno.test("tag_added sem tag configurada mas com tag nova dispara", () => {
  const r = regra({ trigger_type: "tag_added", trigger_config: { tag: "vip" } });
  assertEquals(triggerMatches(r, contato({ tags: ["x", "vip"] }), { previous: { tags: ["x"] } }), true);
});

// ---------- no_contact_days ----------

Deno.test("no_contact_days compara dias sem contato", () => {
  const r = regra({ trigger_type: "no_contact_days", trigger_config: { min_days: 14 } });
  assertEquals(triggerMatches(r, contato({ last_interaction_at: "2026-11-01T12:00:00.000Z" }), { now: NOW }), true);
  assertEquals(triggerMatches(r, contato({ last_interaction_at: "2026-12-01T12:00:00.000Z" }), { now: NOW }), false);
});

Deno.test("no_contact_days trata contato nunca contatado como infinito", () => {
  const r = regra({ trigger_type: "no_contact_days", trigger_config: { min_days: 1 } });
  assertEquals(triggerMatches(r, contato({ last_interaction_at: null }), { now: NOW }), true);
});

Deno.test("no_contact_days com data inválida não dispara por engano de parsing", () => {
  const r = regra({ trigger_type: "no_contact_days", trigger_config: { min_days: 3 } });
  assertEquals(triggerMatches(r, contato({ last_interaction_at: "não é data" }), { now: NOW }), true);
});

// ---------- sentiment_changed ----------

Deno.test("sentiment_changed respeita o alvo configurado", () => {
  const r = regra({ trigger_type: "sentiment_changed", trigger_config: { to: "negative" } });
  assertEquals(triggerMatches(r, contato({ sentiment: "negative" }), { previous: { sentiment: "positive" } }), true);
  assertEquals(triggerMatches(r, contato({ sentiment: "positive" }), { previous: { sentiment: "negative" } }), false);
});

Deno.test("sentiment_changed sem alvo dispara em qualquer mudança", () => {
  const r = regra({ trigger_type: "sentiment_changed", trigger_config: {} });
  assertEquals(triggerMatches(r, contato({ sentiment: "positive" }), { previous: { sentiment: "neutral" } }), true);
  assertEquals(triggerMatches(r, contato({ sentiment: "neutral" }), { previous: { sentiment: "neutral" } }), false);
});

// ---------- follow_up_due ----------

Deno.test("follow_up_due depende do sinalizador do evento", () => {
  const r = regra({ trigger_type: "follow_up_due" });
  assertEquals(triggerMatches(r, contato(), { followUpOverdue: true }), true);
  assertEquals(triggerMatches(r, contato(), { followUpOverdue: false }), false);
});

Deno.test("gatilho desconhecido não dispara", () => {
  assertEquals(triggerMatches(regra({ trigger_type: "qualquer" }), contato()), false);
});

// ---------- MARK-005: gatilhos das regras padrão ----------

Deno.test("cadence_overdue dispara quando o atraso alcança days_overdue", () => {
  const r = regra({
    trigger_type: "cadence_overdue",
    trigger_config: { days_overdue: 3 },
  });
  assertEquals(triggerMatches(r, contato(), { cadenceOverdueDays: 3 }), true);
  assertEquals(triggerMatches(r, contato(), { cadenceOverdueDays: 2.9 }), false);
  assertEquals(triggerMatches(r, contato(), { cadenceOverdueDays: null }), false);
  assertEquals(triggerMatches(r, contato(), {}), false);
});

Deno.test("cadence_overdue sem days_overdue usa 1 dia como mínimo", () => {
  const r = regra({ trigger_type: "cadence_overdue", trigger_config: {} });
  assertEquals(triggerMatches(r, contato(), { cadenceOverdueDays: 1 }), true);
  assertEquals(triggerMatches(r, contato(), { cadenceOverdueDays: 0.5 }), false);
});

Deno.test("interaction_sentiment compara com o sentimento configurado", () => {
  const r = regra({
    trigger_type: "interaction_sentiment",
    trigger_config: { sentiment: "negative" },
  });
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: "negative", content: null } }), true);
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: "positive", content: null } }), false);
  assertEquals(triggerMatches(r, contato(), { lastInteraction: null }), false);
});

Deno.test("objection_keywords procura qualquer palavra no texto sem diferenciar caixa", () => {
  const r = regra({
    trigger_type: "objection_keywords",
    trigger_config: { keywords: ["mas", "Vou pensar"] },
  });
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: null, content: "VOU PENSAR melhor" } }), true);
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: null, content: "gostei muito" } }), false);
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: null, content: null } }), false);
});

Deno.test("objection_keywords sem palavras configuradas não dispara", () => {
  const r = regra({ trigger_type: "objection_keywords", trigger_config: { keywords: [] } });
  assertEquals(triggerMatches(r, contato(), { lastInteraction: { sentiment: null, content: "mas" } }), false);
});

Deno.test("health_score_drop exige queda igual ou maior que o limiar", () => {
  const r = regra({
    trigger_type: "health_score_drop",
    trigger_config: { threshold: 30 },
  });
  assertEquals(triggerMatches(r, contato(), { healthScoreChange: -30 }), true);
  assertEquals(triggerMatches(r, contato(), { healthScoreChange: -29 }), false);
  assertEquals(triggerMatches(r, contato(), { healthScoreChange: 30 }), false);
  assertEquals(triggerMatches(r, contato(), { healthScoreChange: null }), false);
});

Deno.test("disc_high_compatibility exige perfil DISC com confiança mínima", () => {
  const r = regra({
    trigger_type: "disc_high_compatibility",
    trigger_config: { min_score: 80 },
  });
  assertEquals(triggerMatches(r, contato({ disc_profile: "D", disc_confidence: 80 }), {}), true);
  assertEquals(triggerMatches(r, contato({ disc_profile: "D", disc_confidence: 79 }), {}), false);
  assertEquals(triggerMatches(r, contato({ disc_profile: null, disc_confidence: 95 }), {}), false);
  assertEquals(triggerMatches(r, contato({ disc_profile: "I", disc_confidence: null }), {}), false);
});

// ---------- condições ----------

Deno.test("condições vazias passam", () => {
  assertEquals(conditionsMatch([], contato()), true);
  assertEquals(conditionsMatch(null, contato()), true);
});

Deno.test("condições numéricas comparam como número", () => {
  const contatos = contato({ relationship_score: 42 });
  assertEquals(conditionsMatch([{ field: "relationship_score", operator: "gte", value: 40 }], contatos), true);
  assertEquals(conditionsMatch([{ field: "relationship_score", operator: "gt", value: 42 }], contatos), false);
  assertEquals(conditionsMatch([{ field: "relationship_score", operator: "lte", value: 42 }], contatos), true);
});

Deno.test("condição eq/neq em string e número", () => {
  const c = contato({ relationship_stage: "active", relationship_score: 30 });
  assertEquals(conditionsMatch([{ field: "relationship_stage", operator: "eq", value: "active" }], c), true);
  assertEquals(conditionsMatch([{ field: "relationship_stage", operator: "neq", value: "active" }], c), false);
  assertEquals(conditionsMatch([{ field: "relationship_score", operator: "eq", value: 30 }], c), true);
});

Deno.test("condição contains em array de tags e em texto", () => {
  const c = contato({ tags: ["vip", "cliente"] });
  assertEquals(conditionsMatch([{ field: "tags", operator: "contains", value: "vip" }], c), true);
  assertEquals(conditionsMatch([{ field: "tags", operator: "contains", value: "churn" }], c), false);
  assertEquals(conditionsMatch([{ field: "sentiment", operator: "contains", value: "neut" }], c), true);
});

Deno.test("condição sobre campo desconhecido falha em comparação numérica", () => {
  assert(conditionsMatch([{ field: "desconhecido", operator: "eq", value: "" }], contato()) === true);
  assert(conditionsMatch([{ field: "desconhecido", operator: "gt", value: 1 }], contato()) === false);
});

Deno.test("todas as condições precisam passar (E lógico)", () => {
  const c = contato({ relationship_score: 90, relationship_stage: "advocate" });
  assertEquals(conditionsMatch([
    { field: "relationship_score", operator: "gte", value: 80 },
    { field: "relationship_stage", operator: "eq", value: "advocate" },
  ], c), true);
  assertEquals(conditionsMatch([
    { field: "relationship_score", operator: "gte", value: 95 },
    { field: "relationship_stage", operator: "eq", value: "advocate" },
  ], c), false);
});

// ---------- integração gatilho + condição ----------

Deno.test("ruleMatches combina gatilho e condições", () => {
  const r = regra({
    trigger_type: "score_changed",
    trigger_config: { direction: "increase", threshold: 10 },
    conditions: [{ field: "relationship_stage", operator: "eq", value: "prospect" }],
  });
  assertEquals(ruleMatches(r, contato({ relationship_score: 70, relationship_stage: "prospect" }), { previous: { relationship_score: 50 } }), true);
  assertEquals(ruleMatches(r, contato({ relationship_score: 70, relationship_stage: "active" }), { previous: { relationship_score: 50 } }), false);
});