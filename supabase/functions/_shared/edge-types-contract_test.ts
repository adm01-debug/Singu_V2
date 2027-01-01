import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler, withEvolutionHandler } from "./edge-test-harness.ts";

const owner = "11111111-1111-4111-8111-111111111111";
const contact = "22222222-2222-4222-8222-222222222222";
const denied = () => Response.json({ message: "Simulação de indisponibilidade", code: "42501" }, { status: 403 });

Deno.test("formulário preserva RPC válida e rejeita bodies sem objeto ou dados válidos", async () => {
  const calls: unknown[] = [];
  await withHandler("form-submit-handler", async req => {
    assertEquals(new URL(req.url).pathname, "/rest/v1/rpc/submit_public_form");
    calls.push(await req.json());
    return Response.json({ submission_id: "form-1" });
  }, async submit => {
    for (const body of [null, [], "texto", 42, {}, { slug: "teste", data: [] }]) {
      const response = await submit(body);
      assertEquals(response.status, 400);
      await response.body?.cancel();
    }
    assertEquals(calls.length, 0);
    const response = await submit({ slug: "teste", data: { name: "Maria" } });
    assertEquals(response.status, 200);
    assertEquals(await response.json(), { ok: true, submission_id: "form-1" });
    assertEquals(calls, [{ _slug: "teste", _data: { name: "Maria" }, _utms: {}, _page_url: null, _user_agent: null }]);
  });
});

Deno.test("Evolution preserva autenticação e ingestão mesmo quando log best-effort é recusado", async () => {
  const writes: string[] = [];
  await withEvolutionHandler(req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "GET" && table === "contacts") return Response.json([{ id: contact, user_id: owner, company_id: null }]);
    // #718/EDGE-053: o handler sonda whatsapp_messages antes de gravar para nao duplicar
    // no retry da Evolution. A sonda e leitura, nao escrita.
    if (req.method === "GET" && table === "whatsapp_messages") return Response.json([]);
    writes.push(table);
    if (table === "whatsapp_messages") return Response.json({ id: "message-1" });
    if (table === "whatsapp_ingestion_logs") return denied();
    if (table === "interactions") return Response.json({ id: "interaction-1" });
    // F/F15: webhook dispara crm-automation-monitor via functions.invoke (best-effort, fire-and-forget)
    if (req.method === "POST" && table === "crm-automation-monitor") return Response.json({ success: true });
    throw new Error(`Consulta inesperada: ${new URL(req.url).pathname}`);
  }, async submit => {
    const unauthorized = await submit({ event: "messages.upsert", instance: "teste" });
    assertEquals(unauthorized.status, 401);
    await unauthorized.body?.cancel();
    for (const instance of [undefined, 123, {}]) {
      const invalid = await submit({ event: "messages.upsert", instance }, { apikey: "evolution-teste" });
      assertEquals(invalid.status, 400);
      await invalid.body?.cancel();
    }
    assertEquals(writes, []);
    const response = await submit({ event: "messages.upsert", instance: "teste", data: {
      key: { remoteJid: "5511999999999@s.whatsapp.net", fromMe: false, id: "message-1" },
      message: { conversation: "Olá" }, pushName: "Maria",
    } }, { apikey: "evolution-teste" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).contactId, contact);
    assertEquals(writes, ["whatsapp_messages", "whatsapp_ingestion_logs", "interactions", "crm-automation-monitor"]);
  });
});

Deno.test("Lux usa registro pré-carregado, preserva allowlist e tolera recusa de contatos auxiliares", async () => {
  const writes: Array<{ table: string; body: unknown }> = [];
  await withHandler("lux-webhook", async req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "GET") return Response.json({ entity_type: "company", entity_id: "empresa-1", user_id: owner });
    writes.push({ table, body: await req.json() });
    return table === "contacts" ? denied() : new Response(null, { status: 204 });
  }, async submit => {
    const response = await submit({ luxRecordId: "lux-1", entityUpdates: { name: "Acme", user_id: "outro" },
      stakeholders: [{ name: "Maria Silva" }] }, { "x-lux-secret": "lux-teste" });
    assertEquals(response.status, 200);
    assertEquals(await response.json(), { success: true });
    assertEquals(writes.find(row => row.table === "companies")?.body, { name: "Acme" });
    const contacts = writes.find(row => row.table === "contacts")?.body as Array<Record<string, unknown>>;
    assertEquals(contacts[0].user_id, owner);
    assertEquals(contacts[0].company_id, "empresa-1");
  });
});

Deno.test("DLQ mantém webhooks completos no Map e separa ativo, ausente e inativo", async () => {
  const inserts: unknown[] = [];
  const outcomes: Record<string, unknown> = {};
  await withHandler("process-webhook-dlq", async req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "POST" && table === "claim_webhook_dlq_batch") {
      return Response.json(["ativo", "ausente", "inativo"].map((id, i) => ({ id, webhook_id: id,
        payload: { nome: "Maria" }, attempts: i, max_attempts: 5 })));
    }
    if (req.method === "GET" && table === "incoming_webhooks") return Response.json([
      { id: "ativo", is_active: true, field_mapping: { first_name: "nome" }, target_entity: "contact", created_by: owner },
      { id: "inativo", is_active: false },
    ]);
    if (table === "incoming_webhook_dlq" && req.method === "PATCH") {
      const params = new URL(req.url).searchParams;
      const body = await req.json();
      assertEquals(params.get("status"), "eq.processing");
      const id = params.get("id")!.replace(/^eq\./, "");
      outcomes[id] = body.status;
      return Response.json([{ id }]);
    }
    if (table === "contacts") {
      inserts.push(await req.json());
      // EF-8: o handler exige que o insert devolva as linhas (select("id")).
      return req.headers.get("prefer")?.includes("return=representation")
        ? Response.json([{ id: "contato-1" }], { status: 201 })
        : new Response(null, { status: 201 });
    }
    return new Response(null, { status: 204 });
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    assertEquals(await response.json(), { processed: 3, results: [
      { id: "ausente", status: "abandoned" }, { id: "inativo", status: "abandoned" }, { id: "ativo", status: "succeeded" },
    ] });
    assertEquals(inserts, [[{ first_name: "Maria", user_id: owner }]]);
    assertEquals(outcomes, { ausente: "abandoned", inativo: "abandoned", ativo: "succeeded" });
  });
});

Deno.test("playbook opcional não ganha cenário e cenário discovery mantém pontuação", async () => {
  await withHandler("playbook-recommender", () => Response.json([
    { id: "sem-cenario", stage_target: "lead" },
    { id: "discovery", stage_target: "lead", scenario: "discovery" },
  ]), async submit => {
    const response = await submit({ current_stage: "lead" }, { Authorization: "Bearer sessao-teste" });
    assertEquals(response.status, 200);
    const body = await response.json();
    assertEquals(body.recommendations.map((row: { score: number }) => row.score), [65, 40]);
  });
});

Deno.test("win-loss mantém relação razão muitos-para-um e razão nula sem assertions forçadas", async () => {
  await withHandler("win-loss-analyzer", () => Response.json([
    { outcome: "lost", deal_value: 50, primary_reason_id: "razao-1", competitor_id: null,
      win_loss_reasons: { id: "razao-1", label: "Preço", category: "pricing" } },
    { outcome: "lost", deal_value: 75, primary_reason_id: "razao-2", competitor_id: null, win_loss_reasons: null },
    { outcome: "won", deal_value: 100, primary_reason_id: null, competitor_id: null, win_loss_reasons: null },
  ]), async submit => {
    const response = await submit({}, { Authorization: "Bearer sessao-teste" });
    assertEquals(response.status, 200);
    const { aggregate } = await response.json();
    assertEquals(aggregate.win_rate, 33.3);
    assertEquals(aggregate.avg_won_value, 100);
    assertEquals(aggregate.top_loss_reasons, [
      { id: "razao-1", label: "Preço", count: 1 }, { id: "razao-2", label: "?", count: 1 },
    ]);
  });
});

Deno.test("assinatura expirada ou pendente mantém resposta quando registro auxiliar falha", async () => {
  let expired = true;
  const writes: string[] = [];
  let viewPayload: Record<string, unknown> | null = null;
  await withHandler("get-signature", async req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "GET") return Response.json({ id: "assinatura-1", user_id: "usuario-1",
      document_id: "documento-1", status: "pending",
      expires_at: expired ? "2000-01-01T00:00:00Z" : null });
    writes.push(table);
    if (table === "document_views") viewPayload = JSON.parse(await req.text());
    return expired || table === "document_views" ? denied() : new Response(null, { status: 204 });
  }, async submit => {
    let response = await submit({ token: "token-teste-assinatura" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).status, "expired");
    expired = false;
    response = await submit({ token: "token-teste-assinatura" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).status, "viewed");
    assertEquals(writes, ["document_signatures", "document_signatures", "document_views"]);
    // document_id e user_id sao NOT NULL em document_views: sem eles o insert
    // falhava silenciosamente e nenhuma visualizacao era registrada.
    assertEquals(viewPayload?.document_id, "documento-1");
    assertEquals(viewPayload?.user_id, "usuario-1");
    assertEquals(viewPayload?.signature_id, "assinatura-1");
  });
});

Deno.test("bloqueios IP e geográfico permanecem negados mesmo sem gravar log", async () => {
  let logs = 0;
  await withHandler("validate-access", req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    // withAuth consulta o limitador (rate_limit_hit) antes do handler; o que se
    // exercita aqui e o bloqueio IP/geo, nao a cota, entao responde sempre liberado.
    if (table === "rate_limit_hit") return Response.json({ allowed: true, remaining: 999 });
    if (table === "access_security_settings") return Response.json({ enable_ip_restriction: true, enable_geo_blocking: true });
    // O IP e o pais vem do servidor (x-forwarded-for / x-sb-country) desde
    // FLX-16/N-6: o corpo e so fallback e nao pode furar o bloqueio.
    if (table === "ip_whitelist") return Response.json([{ ip_address: "198.51.100.7" }]);
    if (table === "geo_allowed_countries") return Response.json([{ country_code: "BR" }]);
    if (table === "access_blocked_log") { logs++; return denied(); }
    throw new Error(`Consulta inesperada: ${new URL(req.url).pathname}`);
  }, async submit => {
    // Fail-closed (politica.ts): IP/pais fora da allowlist recusa, e dado ausente
    // tambem recusa com motivo *_indisponivel -- nunca libera por omissao.
    const liberado = { "x-forwarded-for": "198.51.100.7" };
    const casos = [
      [{ ip: "203.0.113.1" }, { "x-sb-country": "BR" }, "ip_blocked"],
      [{ country: "FR" }, { ...liberado, "x-sb-country": "FR" }, "geo_blocked"],
      [{}, liberado, "geo_indisponivel"],
    ] as const;
    for (const [body, geography, reason] of casos) {
      const response = await submit(body, {
        Authorization: "Bearer sessao-teste",
        ...geography,
      });
      assertEquals(response.status, 200);
      const result = await response.json();
      assertEquals(result.allowed, false);
      assertEquals(result.reason, reason);
    }
    assertEquals(logs, 3);
  });
});

Deno.test("insights com JSON inválido mantêm fallback e narrowing do erro de parse", async () => {
  await withHandler("generate-insights", () => new Response(null, { status: 204 }), async submit => {
    const response = await submit({}, { Authorization: "Bearer sessao-teste" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).insights, []);
  }, true);
});

Deno.test("revalidação usa os dois mapas de verificação e preserva proprietário na fila", async () => {
  const queued: unknown[] = [];
  await withHandler("bulk-revalidate", async req => {
    const url = new URL(req.url);
    const table = url.pathname.split("/").pop()!;
    if (table === "contacts") {
      assertEquals(url.searchParams.get("user_id"), `eq.${owner}`);
      return Response.json([{ id: contact, email: "maria@example.test", phone: "+5511999999999" }]);
    }
    if (table === "email_verifications") return Response.json([{ contact_id: contact, status: "invalid", verified_at: "2000-01-01" }]);
    if (table === "phone_validations") return Response.json([{ contact_id: contact, status: "invalid", validated_at: "2000-01-01" }]);
    if (table === "validation_queue") { queued.push(await req.json()); return new Response(null, { status: 204 }); }
    throw new Error(`Consulta inesperada: ${new URL(req.url).pathname}`);
  }, async submit => {
    const response = await submit({ kind: "both", statuses: ["invalid"], olderThanDays: 1, limit: 5 },
      { Authorization: "Bearer sessao-teste" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).enqueued, 2);
    assertEquals(queued, [[
      { user_id: owner, contact_id: contact, kind: "email", value: "maria@example.test", status: "pending", attempts: 0 },
      { user_id: owner, contact_id: contact, kind: "phone", value: "+5511999999999", status: "pending", attempts: 0 },
    ]]);
  });
});

Deno.test("error budget persiste os três limiares uma única vez", async () => {
  const alerts = new Map<string, Record<string, unknown>>();
  let alertWrites = 0;
  await withHandler("error-budget", async req => {
    const url = new URL(req.url);
    if (url.pathname.endsWith("system_health_snapshots")) {
      return Response.json(Array.from({ length: 50 }, () => ({ timestamp: new Date().toISOString(), status: "unhealthy" })));
    }
    if (req.method === "POST") {
      alertWrites++;
      const body = await req.json();
      alerts.set(body.alert_type, body);
      return new Response(null, { status: 201 });
    }
    const type = url.searchParams.get("alert_type")?.replace("eq.", "");
    return Response.json(type ? (alerts.has(type) ? [{ id: type }] : []) : []);
  }, async submit => {
    for (let attempt = 0; attempt < 2; attempt++) {
      const response = await submit({}, { Authorization: "Bearer sessao-teste" });
      assertEquals(response.status, 200);
      assertEquals((await response.json()).freeze_active, true);
    }
    assertEquals([...alerts.keys()], ["error_budget_50", "error_budget_75", "error_budget_100"]);
    assertEquals(alertWrites, 3);
    assertEquals([...alerts.values()].map(alert => alert.threshold_pct), [50, 75, 100]);
  });
});

// O claim atomico (queue-claim.ts) faz PATCH com select("id") e espera a linha
// devolvida; 204 sem corpo faria o processor achar que perdeu a corrida.
const claimOk = (id: string) => Response.json([{ id }]);

Deno.test("nurturing envia email real e aguarda builders e RPC mesmo com falhas best-effort", async () => {
  const writes: string[] = [];
  await withHandler("nurturing-runner", req => {
    const table = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "GET" && table === "nurturing_executions") return Response.json([
      { id: "exec-tarefa", user_id: owner, contact_id: contact, workflow_id: "tarefa", current_step: 0 },
      { id: "exec-interacao", user_id: owner, contact_id: contact, workflow_id: "interacao", current_step: 0 },
      { id: "exec-concluida", user_id: owner, contact_id: contact, workflow_id: "concluida", current_step: 0 },
    ]);
    if (req.method === "GET" && table === "nurturing_workflows") return Response.json([
      { id: "tarefa", steps: [{ type: "task" }] }, { id: "interacao", steps: [{ type: "email" }] }, { id: "concluida", steps: [] },
    ]);
    if (req.method === "GET" && table === "contacts") return Response.json([{ id: contact, first_name: "Maria", last_name: null, email: "maria@example.test" }]);
    if (req.method === "POST" && table === "send-transactional-email") { writes.push(table); return Response.json({ ok: true, messageId: "message-nurturing-1" }); }
    writes.push(table);
    if (table === "nurturing_executions" && req.method === "PATCH") return claimOk("exec-claim");
    return table === "nurturing_executions" ? new Response(null, { status: 204 }) : denied();
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    assertEquals((await response.json()).stats, { processed: 3, advanced: 2, completed: 3, failed: 0 });
    assertEquals(writes.filter(table => ["tasks", "interactions", "increment_workflow_completed", "send-transactional-email"].includes(table)).sort(),
      ["increment_workflow_completed", "increment_workflow_completed", "increment_workflow_completed", "interactions", "send-transactional-email", "tasks"]);
  });
});

Deno.test("nurturing so avanca passo de WhatsApp com id de mensagem devolvido pelo provedor", async () => {
  const escritas: string[] = [];
  const envios: unknown[] = [];
  await withHandler("nurturing-runner", async req => {
    const url = new URL(req.url);
    const table = url.pathname.split("/").pop()!;
    if (url.pathname.startsWith("/message/sendText/")) {
      envios.push(await req.json());
      return Response.json({ key: { id: "zap-msg-1" } });
    }
    if (req.method === "GET" && table === "nurturing_executions") return Response.json([
      { id: "exec-zap", user_id: owner, contact_id: contact, workflow_id: "zap", current_step: 0 },
    ]);
    if (req.method === "GET" && table === "nurturing_workflows") return Response.json([
      { id: "zap", steps: [{ type: "whatsapp", content: "Ola, tudo bem?" }, { type: "wait", delay_days: 2 }] },
    ]);
    if (req.method === "GET" && table === "contacts") return Response.json([
      { id: contact, first_name: "Maria", last_name: null, email: "maria@example.test" },
    ]);
    if (req.method === "GET" && table === "contact_phones") return Response.json([
      { contact_id: contact, numero_normalizado: "+55 11 99999-0000", is_primary: true, is_whatsapp: true },
    ]);
    escritas.push(table);
    if (table === "nurturing_executions" && req.method === "PATCH") return claimOk("exec-claim");
    return table === "nurturing_executions" || table === "interactions"
      ? new Response(null, { status: 204 })
      : denied();
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    const stats = (await response.json()).stats;
    assertEquals(stats.processed, 1);
    assertEquals(stats.advanced, 1);
    assertEquals(envios, [{ number: "5511999990000", text: "Ola, tudo bem?" }]);
    assertEquals(escritas.includes("interactions"), true);
    assertEquals(escritas.includes("nurturing_executions"), true);
  }, false, base => ({ EVOLUTION_API_URL: base, EVOLUTION_API_KEY: "evolution-teste", EVOLUTION_INSTANCE_NAME: "teste" }));
});

Deno.test("nurturing nao avanca passo de WhatsApp quando o provedor nao confirma", async () => {
  const pausas: string[] = [];
  await withHandler("nurturing-runner", async req => {
    const url = new URL(req.url);
    const table = url.pathname.split("/").pop()!;
    if (req.method === "GET" && table === "nurturing_executions") return Response.json([
      { id: "exec-zap", user_id: owner, contact_id: contact, workflow_id: "zap", current_step: 0 },
    ]);
    if (req.method === "GET" && table === "nurturing_workflows") return Response.json([
      { id: "zap", steps: [{ type: "whatsapp", content: "Ola" }, { type: "wait", delay_days: 2 }] },
    ]);
    if (req.method === "GET" && table === "contacts") return Response.json([
      { id: contact, first_name: "Maria", last_name: null, email: "maria@example.test" },
    ]);
    if (req.method === "GET" && table === "contact_phones") return Response.json([
      { contact_id: contact, numero_normalizado: "5511999990000", is_primary: true, is_whatsapp: true },
    ]);
    if (req.method === "POST" && url.pathname.startsWith("/message/sendText/")) {
      return Response.json({ status: "PENDING" });
    }
    if (req.method === "POST") pausas.push(await req.text());
    if (table === "nurturing_executions" && req.method === "PATCH") {
      // A pausa virou UPDATE por id (MARK-028); o claim carrega o filtro de status.
      if (url.searchParams.has("status")) return claimOk("exec-claim");
      pausas.push(await req.text());
      return new Response(null, { status: 204 });
    }
    return url.pathname.endsWith("/nurturing_executions") ? new Response(null, { status: 204 }) : denied();
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    const stats = (await response.json()).stats;
    assertEquals(stats.failed, 1);
    assertEquals(stats.advanced, 0);
    assertEquals(pausas.length, 1, JSON.stringify(pausas));
    assertEquals(pausas[0].includes("WhatsApp nao confirmado"), true, JSON.stringify(pausas));
  }, false, base => ({ EVOLUTION_API_URL: base, EVOLUTION_API_KEY: "evolution-teste", EVOLUTION_INSTANCE_NAME: "teste" }));
});
