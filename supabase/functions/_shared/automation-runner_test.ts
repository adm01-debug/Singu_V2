/* eslint-disable max-lines -- contrato do runner: acoes e gatilhos avaliados com banco falso no mesmo arquivo. */
import { assertEquals, assert } from "jsr:@std/assert@1";
import {
  chaveExecucao,
  janelaDeRecorrenciaHoras,
  runAutomationRules,
  ultimaExecucaoPorChave,
} from "./automation-runner.ts";
// O CI lista os testes um a um (ci.yml): a fila de reprocessamento, consumida
// pela mesma função, entra por aqui.
import "./crm-reprocesso_test.ts";

/**
 * Cliente Supabase falso: implementa só o subconjunto usado pelo runner.
 * Registra cada operação para as asserções.
 */
interface Op {
  table: string;
  kind: "select" | "insert" | "update";
  payload?: Record<string, unknown>;
  filters: [string, unknown][];
  inList?: [string, unknown[]];
  gte?: [string, unknown];
  single?: boolean;
}

function fakeDb(opts: {
  contacts: Record<string, unknown>[];
  rules: Record<string, unknown>[];
  selects?: Record<string, unknown>;
  logs?: Record<string, unknown>[];
}) {
  const ops: Op[] = [];
  const selects = opts.selects ?? {};

  function query(table: string) {
    const state: Op = { table, kind: "select", filters: [] };
    const api = {
      select: () => api,
      insert: (payload: Record<string, unknown>) => {
        state.kind = "insert";
        state.payload = payload;
        return api;
      },
      update: (payload: Record<string, unknown>) => {
        state.kind = "update";
        state.payload = payload;
        return api;
      },
      eq: (col: string, val: unknown) => {
        state.filters.push([col, val]);
        return api;
      },
      in: (col: string, vals: unknown[]) => {
        state.inList = [col, vals];
        return api;
      },
      gte: (col: string, val: unknown) => {
        state.gte = [col, val];
        return api;
      },
      limit: () => api,
      order: () => api,
      not: () => api,
      maybeSingle: () => {
        state.single = true;
        return api;
      },
      then: (resolve: (v: unknown) => unknown) => resolve(execute(state)),
    };
    return api;
  }

  function execute(state: Op) {
    ops.push(state);
    if (state.kind === "insert") return { error: null };
    if (state.kind === "update") return { error: null };

    if (state.table === "contacts") {
      const filtros = state.filters;
      const id = filtros.find(([c]) => c === "id")?.[1];
      const userId = filtros.find(([c]) => c === "user_id")?.[1];
      const achado = opts.contacts.find((c) => c.id === id && c.user_id === userId);
      return { data: achado ?? null, error: null };
    }
    if (state.table === "automation_rules") {
      if (state.single) {
        return { data: selects.automation_rules_contador ?? { execution_count: 0 }, error: null };
      }
      return { data: opts.rules, error: null };
    }
    if (state.table === "automation_logs") {
      return { data: opts.logs ?? [], error: null };
    }
    return { data: selects[state.table] ?? null, error: null };
  }

  return { db: { from: query }, ops };
}

const contatoBase = {
  id: "c1",
  user_id: "u1",
  relationship_score: 40,
  relationship_stage: "prospect",
  sentiment: "neutral",
  tags: ["cliente"],
  last_interaction_at: "2026-12-01T00:00:00.000Z",
};

const regraAtiva = {
  id: "r1",
  user_id: "u1",
  name: "Promove",
  is_active: true,
  trigger_type: "score_changed",
  trigger_config: { direction: "increase", threshold: 10 },
  conditions: [],
  actions: [
    { type: "update_stage", config: { stage: "advocate" } },
    { type: "create_alert", config: { title: "Subiu!", priority: "high" } },
  ],
};

const insere = (ops: Op[], tabela: string) =>
  ops.filter((o) => o.table === tabela && o.kind === "insert").map((o) => o.payload!);

Deno.test("runAutomationRules aplica ações, grava log e atualiza contador", async () => {
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva] });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 20 } },
  });

  assertEquals(res.length, 1);
  assertEquals(res[0].success, true);
  assertEquals(res[0].outcomes.map((o) => o.type), ["update_stage", "create_alert"]);

  const updates = ops.filter((o) => o.table === "contacts" && o.kind === "update");
  assertEquals(updates[0].payload, { relationship_stage: "advocate" });

  const alertas = insere(ops, "alerts");
  assertEquals(alertas.length, 1);
  assertEquals(alertas[0].contact_id, "c1");
  assertEquals(alertas[0].priority, "high");

  const logs = insere(ops, "automation_logs");
  assertEquals(logs.length, 1);
  assertEquals(logs[0].rule_id, "r1");
  assertEquals(logs[0].success, true);

  const contador = ops.filter((o) => o.table === "automation_rules" && o.kind === "update");
  assertEquals(contador.length, 1);
  assertEquals(contador[0].payload!.execution_count, 1);
});

Deno.test("runAutomationRules não faz nada quando a regra não casa", async () => {
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva] });
  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 39 } },
  });
  assertEquals(res.length, 0);
  assertEquals(ops.filter((o) => o.kind === "insert").length, 0);
  assertEquals(ops.filter((o) => o.kind === "update").length, 0);
});

Deno.test("runAutomationRules ignora contato de outro usuário", async () => {
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva] });
  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "intruso",
    event: { previous: { relationship_score: 0 } },
  });
  assertEquals(res.length, 0);
  assertEquals(ops.filter((o) => o.kind === "insert").length, 0);
});

Deno.test("runAutomationRules continua após ação inválida e marca falha", async () => {
  const regra = {
    ...regraAtiva,
    actions: [
      { type: "update_stage", config: {} },
      { type: "create_task", config: { title: "Ligar" } },
    ],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 0 } },
  });

  assertEquals(res[0].success, false);
  assertEquals(res[0].outcomes[0].ok, false);
  assertEquals(res[0].outcomes[1].ok, true);
  assert(res[0].error?.includes("update_stage"));
  const tarefas = insere(ops, "tasks");
  assertEquals(tarefas.length, 1);
  const log = insere(ops, "automation_logs")[0];
  assertEquals(log.success, false);
  assertEquals((log.actions_executed as unknown[]).length, 1);
});

Deno.test("runAutomationRules não duplica tag já existente nem estágio igual", async () => {
  const regra = {
    ...regraAtiva,
    actions: [
      { type: "add_tag", config: { tag: "cliente" } },
      { type: "update_stage", config: { stage: "prospect" } },
    ],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 0 } },
  });
  assertEquals(res[0].success, true);
  assertEquals(ops.filter((o) => o.table === "contacts" && o.kind === "update").length, 0);
});

Deno.test("runAutomationRules inscreve sequência ativa e evita duplicidade", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "enroll_in_sequence", config: { sequence_id: "s1" } }],
  };
  const { db, ops } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { sequences: { id: "s1", is_active: true, status: "active" }, sequence_enrollments: null },
  });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res[0].success, true);
  assertEquals(insere(ops, "sequence_enrollments").length, 1);

  const duplicado = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { sequences: { id: "s1", is_active: true, status: "active" }, sequence_enrollments: { id: "e1" } },
  });
  const res2 = await runAutomationRules(duplicado.db, { contactId: "c1", userId: "u1" });
  assertEquals(res2[0].success, true);
  assertEquals(insere(duplicado.ops, "sequence_enrollments").length, 0);
});

Deno.test("runAutomationRules falha sequência inativa sem impedir log", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "enroll_in_sequence", config: { sequence_id: "s1" } }],
  };
  const { db, ops } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { sequences: { id: "s1", is_active: false, status: "paused" } },
  });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res[0].success, false);
  assert(res[0].error?.includes("inativa"));
  assertEquals(insere(ops, "automation_logs").length, 1);
});

Deno.test("update_score limita a faixa 0..100", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "update_score", config: { delta: 500 } }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  const upd = ops.find((o) => o.table === "contacts" && o.kind === "update");
  assertEquals(upd!.payload, { relationship_score: 100 });
});

Deno.test("send_notification grava no painel com a rota do contato", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "send_notification", config: { message: "Olá" } }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  const n = insere(ops, "notifications")[0];
  assertEquals(n.action_url, "/contatos/c1");
  assertEquals(n.entity_id, "c1");
  assertEquals(n.message, "Olá");
});

Deno.test("create_task usa due_date de hoje + due_days", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "create_task", config: { title: "Ligar", due_days: 3 } }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const now = new Date("2026-12-05T12:00:00.000Z");
  await runAutomationRules(db, { contactId: "c1", userId: "u1", event: { now } });
  assertEquals(insere(ops, "tasks")[0].due_date, "2026-12-08");
});
// ---------------------------------------------------------------- MARK-002

Deno.test("janelaDeRecorrenciaHoras: padrao 24h, configurada e teto de 7 dias", () => {
  assertEquals(janelaDeRecorrenciaHoras({}), 24);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: null }), 24);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: { cooldown_hours: 6 } }), 6);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: { window_hours: 2 } }), 2);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: { cooldown_hours: 999 } }), 168);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: { cooldown_hours: 0 } }), 24);
  assertEquals(janelaDeRecorrenciaHoras({ trigger_config: { cooldown_hours: "abc" } }), 24);
});

Deno.test("ultimaExecucaoPorChave ignora linha incompleta e fica com a mais recente", () => {
  const ultimas = ultimaExecucaoPorChave([
    { rule_id: "r1", trigger_entity_id: "c1", executed_at: "2026-12-14T10:00:00.000Z" },
    { rule_id: "r1", trigger_entity_id: "c1", executed_at: "2026-12-14T11:00:00.000Z" },
    { rule_id: "r1", trigger_entity_id: null, executed_at: "2026-12-14T11:30:00.000Z" },
    { rule_id: "r2", trigger_entity_id: "c1", executed_at: "sem data" },
  ]);
  assertEquals(ultimas.get(chaveExecucao("r1", "c1")), Date.parse("2026-12-14T11:00:00.000Z"));
  assertEquals(ultimas.size, 1);
});

Deno.test("runAutomationRules pula regra ja executada para o contato dentro da janela", async () => {
  const now = new Date("2026-12-14T12:00:00.000Z");
  const logs = [{
    rule_id: "r1",
    trigger_entity_id: "c1",
    executed_at: "2026-12-14T11:00:00.000Z",
  }];
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva], logs });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { now, previous: { relationship_score: 20 } },
  });

  assertEquals(res.length, 1);
  assertEquals(res[0].skipped, true);
  assertEquals(res[0].outcomes.length, 0);
  assertEquals(insere(ops, "alerts").length, 0);
  assertEquals(insere(ops, "automation_logs").length, 0);
  assertEquals(ops.filter((o) => o.table === "automation_rules" && o.kind === "update").length, 0);
});

Deno.test("runAutomationRules executa de novo quando o log e mais antigo que a janela", async () => {
  const now = new Date("2026-12-14T12:00:00.000Z");
  const logs = [{
    rule_id: "r1",
    trigger_entity_id: "c1",
    executed_at: "2026-12-12T11:00:00.000Z",
  }];
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva], logs });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { now, previous: { relationship_score: 20 } },
  });

  assertEquals(res[0].skipped, undefined);
  assertEquals(insere(ops, "alerts").length, 1);
});

Deno.test("runAutomationRules respeita cooldown_hours menor que a janela padrao", async () => {
  const now = new Date("2026-12-14T12:00:00.000Z");
  const regra = { ...regraAtiva, trigger_config: { direction: "increase", threshold: 10, cooldown_hours: 1 } };
  const logs = [{
    rule_id: "r1",
    trigger_entity_id: "c1",
    executed_at: "2026-12-14T10:00:00.000Z",
  }];
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra], logs });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { now, previous: { relationship_score: 20 } },
  });

  assertEquals(res[0].skipped, undefined);
  assertEquals(insere(ops, "alerts").length, 1);
});

Deno.test("runAutomationRules nao pula outra regra nem outro contato", async () => {
  const now = new Date("2026-12-14T12:00:00.000Z");
  const outra = { ...regraAtiva, id: "r2", name: "Outra" };
  const logs = [{
    rule_id: "r1",
    trigger_entity_id: "c2",
    executed_at: "2026-12-14T11:00:00.000Z",
  }];
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva, outra], logs });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { now, previous: { relationship_score: 20 } },
  });

  assertEquals(res.map((r) => r.skipped ?? false), [false, false]);
  assertEquals(insere(ops, "alerts").length, 2);
});

// ---------- MARK-005: gatilhos com estado extra + ações novas ----------

Deno.test("cadence_overdue busca o passo vencido e dispara", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "cadence_overdue",
    trigger_config: { days_overdue: 3 },
    actions: [{ type: "create_alert", config: { title: "Cadência atrasada" } }],
  };
  const { db } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { cadence_enrollments: [{ next_action_at: "2026-12-01T00:00:00.000Z" }] },
  });
  const now = new Date("2026-12-05T12:00:00.000Z");
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1", event: { now } });
  assertEquals(res.length, 1);
  assertEquals(res[0].success, true);
});

Deno.test("cadence_overdue não dispara quando o passo ainda não venceu", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "cadence_overdue",
    trigger_config: { days_overdue: 3 },
  };
  const { db } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { cadence_enrollments: [{ next_action_at: "2026-12-10T00:00:00.000Z" }] },
  });
  const now = new Date("2026-12-05T12:00:00.000Z");
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1", event: { now } });
  assertEquals(res.length, 0);
});

Deno.test("interaction_sentiment usa o sentimento da última interação", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_sentiment",
    trigger_config: { sentiment: "negative" },
    actions: [{ type: "create_alert", config: { title: "Risco" } }],
  };
  const { db } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { interactions: [{ sentiment: "negative", content: "mas está caro" }] },
  });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res.length, 1);
});

Deno.test("health_score_drop compara as duas últimas medições da empresa", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "health_score_drop",
    trigger_config: { threshold: 30 },
    actions: [{ type: "create_alert", config: { title: "Queda" } }],
  };
  const { db } = fakeDb({
    contacts: [{ ...contatoBase, company_id: "co1" }],
    rules: [regra],
    selects: { customer_health_scores: [{ health_score: 40 }, { health_score: 85 }] },
  });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res.length, 1);
});

Deno.test("disc_high_compatibility lê o perfil DISC de contacts.behavior", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "disc_high_compatibility",
    trigger_config: { min_score: 80 },
    actions: [{ type: "create_alert", config: { title: "Perfil forte" } }],
  };
  const { db } = fakeDb({
    contacts: [{ ...contatoBase, behavior: { discProfile: "D", discConfidence: 90 } }],
    rules: [regra],
  });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res.length, 1);
});

Deno.test("create_insight grava insight do contato com defaults válidos", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "create_insight", config: { category: "risk", title: "Cliente esfriando" } }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res[0].success, true);
  const i = insere(ops, "insights")[0];
  assertEquals(i.user_id, "u1");
  assertEquals(i.contact_id, "c1");
  assertEquals(i.category, "risk");
  assertEquals(i.title, "Cliente esfriando");
  // `public.insights` não tem `type` nem `content`: a origem vai em `source`
  // e o texto em `description` (colunas conferidas no banco de produção).
  assertEquals(i.source, "automation_rule");
  assertEquals(typeof i.description, "string");
  assertEquals(i.actionable, false);
  assertEquals(i.confidence, null);
});

Deno.test("create_insight rejeita categoria fora do CHECK", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{ type: "create_insight", config: { category: "invalida" } }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res[0].success, false);
  assertEquals(insere(ops, "insights").length, 0);
});

Deno.test("create_hidden_objection grava objeção oculta e não duplica", async () => {
  const regra = {
    ...regraAtiva,
    trigger_type: "interaction_created",
    trigger_config: {},
    actions: [{
      type: "create_hidden_objection",
      config: { objection_type: "preco", severity: "high", probability: 70 },
    }],
  };
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regra] });
  const res = await runAutomationRules(db, { contactId: "c1", userId: "u1" });
  assertEquals(res[0].success, true);
  const o = insere(ops, "hidden_objections")[0];
  assertEquals(o.objection_type, "preco");
  assertEquals(o.severity, "high");
  assertEquals(o.probability, 70);
  assertEquals(o.contact_id, "c1");

  const dup = fakeDb({
    contacts: [contatoBase],
    rules: [{ ...regra, actions: [regra.actions[0]] }],
    selects: { hidden_objections: [{ id: "h1" }] },
  });
  const res2 = await runAutomationRules(dup.db, { contactId: "c1", userId: "u1" });
  assertEquals(res2[0].success, true);
  assertEquals(insere(dup.ops, "hidden_objections").length, 0);
});

Deno.test("MARK-001: dryRun simula sem gravar nada (log, contador e efeitos intactos)", async () => {
  const { db, ops } = fakeDb({ contacts: [contatoBase], rules: [regraAtiva] });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 20 } },
    dryRun: true,
  });

  assertEquals(res.length, 1);
  assertEquals(res[0].success, true);
  assertEquals(res[0].outcomes.map((o) => o.type), ["update_stage", "create_alert"]);
  assertEquals(res[0].outcomes.every((o) => o.ok && o.simulated === true), true);
  assertEquals(res[0].outcomes[0].effect, 'mudaria o estágio de "prospect" para "advocate"');
  assertEquals(res[0].outcomes[1].effect, 'criaria o alerta "Subiu!"');

  const escritas = ops.filter((o) => o.kind === "insert" || o.kind === "update");
  assertEquals(escritas.length, 0);
});

Deno.test("MARK-001: dryRun aponta ação inválida e ação sem efeito sem executar", async () => {
  const regra = {
    ...regraAtiva,
    actions: [
      { type: "update_stage", config: { stage: "prospect" } },
      { type: "update_score", config: { delta: 10 } },
      { type: "add_tag", config: {} },
      { type: "enroll_in_sequence", config: { sequence_id: "s1" } },
    ],
  };
  const { db, ops } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: { sequences: { id: "s1", is_active: false, status: "inactive" } },
  });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 20 } },
    dryRun: true,
  });

  assertEquals(res[0].success, false);
  assertEquals(res[0].outcomes[0].effect, 'contato já está no estágio "prospect"');
  assertEquals(res[0].outcomes[1].effect, "mudaria o score de 40 para 50");
  assertEquals(res[0].outcomes[2].ok, false);
  assertEquals(res[0].outcomes[2].error, "config.tag ausente");
  assertEquals(res[0].outcomes[3].ok, false);
  assertEquals(res[0].outcomes[3].error, "sequência inativa");
  assertEquals(ops.filter((o) => o.kind === "insert" || o.kind === "update").length, 0);
});

Deno.test("MARK-001: dryRun reconhece inscrição existente em sequência ativa", async () => {
  const regra = {
    ...regraAtiva,
    actions: [{ type: "enroll_in_sequence", config: { sequence_id: "s1" } }],
  };
  const { db, ops } = fakeDb({
    contacts: [contatoBase],
    rules: [regra],
    selects: {
      sequences: { id: "s1", is_active: true, status: "active" },
      sequence_enrollments: { id: "e1" },
    },
  });

  const res = await runAutomationRules(db, {
    contactId: "c1",
    userId: "u1",
    event: { previous: { relationship_score: 20 } },
    dryRun: true,
  });

  assertEquals(res[0].success, true);
  assertEquals(res[0].outcomes[0].simulated, true);
  assertEquals(res[0].outcomes[0].effect, "contato já inscrito nesta sequência");
  assertEquals(ops.filter((o) => o.kind === "insert" || o.kind === "update").length, 0);
});

Deno.test("interaction_created não dispara por mudança de contato nem pela varredura", async () => {
  const regra = { ...regraAtiva, trigger_type: "interaction_created", trigger_config: {}, actions: [] };
  const casa = async (event: { interactionCreated?: boolean } | undefined) => {
    const { db } = fakeDb({ contacts: [contatoBase], rules: [regra] });
    return (await runAutomationRules(db, { contactId: "c1", userId: "u1", event })).length;
  };
  assertEquals(await casa({ interactionCreated: false }), 0);
  assertEquals(await casa({ interactionCreated: true }), 1);
  assertEquals(await casa(undefined), 1);
});

Deno.test("contact_stage_changed dispara com o estágio anterior informado", async () => {
  const regra = { ...regraAtiva, trigger_type: "contact_stage_changed", trigger_config: {}, actions: [] };
  const { db } = fakeDb({ contacts: [{ ...contatoBase, relationship_stage: "customer" }], rules: [regra] });
  const res = await runAutomationRules(db, {
    contactId: "c1", userId: "u1", event: { previous: { relationship_stage: "prospect" }, interactionCreated: false },
  });
  assertEquals(res.length, 1);
});
