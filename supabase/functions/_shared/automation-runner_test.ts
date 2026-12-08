import { assertEquals, assert } from "jsr:@std/assert@1";
import { runAutomationRules } from "./automation-runner.ts";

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
  single?: boolean;
}

function fakeDb(opts: {
  contacts: Record<string, unknown>[];
  rules: Record<string, unknown>[];
  selects?: Record<string, unknown>;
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
      limit: () => api,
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