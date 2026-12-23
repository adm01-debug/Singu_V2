import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

const auth = { apikey: "evolution-teste" };
const cron = { "x-cron-secret": "cron-teste" };
const owner = "11111111-1111-4111-8111-111111111111";
const contact = "33333333-3333-4333-8333-333333333333";
const message = { key: { id: "mensagem-1", remoteJid: "5511999999999@s.whatsapp.net" }, message: { conversation: "Olá" } };
const evento = { event: "messages.upsert", instance: "teste", data: message };

function backendWebhook(opcoes: { falharMensagem?: boolean; falharContatos?: boolean; falharFila?: boolean; jaNaFila?: boolean; falharDono?: boolean } = {}) {
  const fila: Array<Record<string, unknown>> = [];
  const requests: Array<{ table: string; method: string; body?: Record<string, unknown> }> = [];
  const backend = async (req: Request) => {
    const url = new URL(req.url);
    const table = url.pathname.startsWith("/functions/") ? "invoke" : url.pathname.split("/").pop()!;
    const body = req.method === "GET" || req.method === "HEAD" ? undefined : await req.json().catch(() => undefined);
    requests.push({ table, method: req.method, body });
    if (table === "invoke") return Response.json({ ok: true });
    if (table === "whatsapp_instances" && req.method === "GET") {
      if (opcoes.falharDono) return Response.json({ code: "XX000", message: "falha simulada" }, { status: 500 });
      return Response.json([{ user_id: owner }]);
    }
    if (table === "contacts" && req.method === "GET") {
      if (opcoes.falharContatos) return Response.json({ code: "XX000", message: "falha simulada" }, { status: 500 });
      return Response.json([{ id: contact, user_id: owner, company_id: null }]);
    }
    if (table === "whatsapp_messages" && req.method === "GET") return Response.json([]);
    if (table === "whatsapp_messages" && req.method === "POST") {
      if (opcoes.falharMensagem) return Response.json({ code: "XX000", message: "gravacao falhou" }, { status: 500 });
      return Response.json({ id: "db-mensagem-1", ...body });
    }
    if (table === "interactions" && req.method === "POST") return Response.json({ id: "interacao-1", ...body });
    if (table === "evolution_webhook_dlq" && req.method === "GET") {
      return Response.json(opcoes.jaNaFila ? [{ id: "99999999-9999-4999-8999-999999999999" }] : []);
    }
    if (table === "evolution_webhook_dlq" && req.method === "POST") {
      if (opcoes.falharFila) return Response.json({ message: "fila indisponivel" }, { status: 500 });
      const linhas = Array.isArray(body) ? body as Array<Record<string, unknown>> : [body as Record<string, unknown>];
      fila.push(...linhas);
      return Response.json(linhas, { status: 201 });
    }
    return Response.json({ id: "ok" });
  };
  return { backend, fila, requests };
}

Deno.test("EDGE-190: falha ao gravar mensagem responde 500 e guarda o evento na fila", async () => {
  const f = backendWebhook({ falharMensagem: true });
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 500);
    await response.body?.cancel();
    assertEquals(f.fila.length, 1);
    const linha = f.fila[0];
    assertEquals(linha.event, "messages.upsert");
    assertEquals(linha.instance_name, "teste");
    assertEquals(linha.user_id, owner);
    assertEquals(linha.dedupe_key, "messages.upsert:teste:mensagem-1");
    assertEquals(linha.payload, evento);
    assertEquals(String(linha.last_error).includes("Não foi possível confirmar a mensagem"), true);
  });
});

Deno.test("EDGE-190: excecao no handler (consulta de contato fora) tambem vai para a fila", async () => {
  const f = backendWebhook({ falharContatos: true });
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 500);
    await response.body?.cancel();
    assertEquals(f.fila.length, 1);
    assertEquals(String(f.fila[0].last_error).includes("Não foi possível consultar os contatos locais"), true);
    assertEquals(f.fila[0].dedupe_key, "messages.upsert:teste:mensagem-1");
  });
});

Deno.test("EDGE-190: falha ao confirmar o dono da instancia tambem vai para a fila", async () => {
  const f = backendWebhook({ falharDono: true });
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 500);
    await response.body?.cancel();
    assertEquals(f.fila.length, 1);
    assertEquals(f.fila[0].user_id, null);
    assertEquals(f.fila[0].event, "messages.upsert");
    assertEquals(f.fila[0].dedupe_key, "messages.upsert:teste:mensagem-1");
    assertEquals(String(f.fila[0].last_error).includes("Não foi possível confirmar o proprietário"), true);
  });
});

Deno.test("EDGE-190: sucesso nao grava nada na fila", async () => {
  const f = backendWebhook();
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 200);
    await response.body?.cancel();
    assertEquals(f.fila.length, 0);
    assertEquals(f.requests.some(r => r.table === "evolution_webhook_dlq"), false);
  });
});

Deno.test("EDGE-190: fila indisponivel nao esconde o 500 original", async () => {
  const f = backendWebhook({ falharMensagem: true, falharFila: true });
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 500);
    assertEquals((await response.json()).error, "Não foi possível confirmar a mensagem no escopo da instância");
  });
});

Deno.test("EDGE-190: retry com evento ainda na fila nao duplica a linha", async () => {
  const f = backendWebhook({ falharMensagem: true, jaNaFila: true });
  await withHandler("evolution-webhook", f.backend, async submit => {
    const response = await submit(evento, auth);
    assertEquals(response.status, 500);
    await response.body?.cancel();
    assertEquals(f.fila.length, 0);
    assertEquals(f.requests.some(r => r.table === "evolution_webhook_dlq" && r.method === "POST"), false);
  });
});

Deno.test("EDGE-190: chave de idempotencia difere por evento/instancia e nao depende de relogio", async () => {
  const { chaveDeIdempotencia } = await import("../evolution-webhook/dlq.ts");
  const a = chaveDeIdempotencia("messages.upsert", "teste", evento);
  assertEquals(a, "messages.upsert:teste:mensagem-1");
  assertEquals(chaveDeIdempotencia("messages.upsert", "outra", evento), "messages.upsert:outra:mensagem-1");
  const lido = { event: "messages.update", instance: "teste", data: { key: message.key, update: { status: "READ" } } };
  const entregue = { event: "messages.update", instance: "teste", data: { key: message.key, update: { status: "DELIVERY_ACK" } } };
  assertEquals(chaveDeIdempotencia("messages.update", "teste", lido), "messages.update:teste:mensagem-1:READ");
  assertEquals(chaveDeIdempotencia("messages.update", "teste", entregue), "messages.update:teste:mensagem-1:DELIVERY_ACK");
  const chamada = { event: "call", instance: "teste", data: { from: "5511999999999@s.whatsapp.net", status: "ringing" } };
  assertEquals(chaveDeIdempotencia("call", "teste", chamada), "call:teste:in:5511999999999@s.whatsapp.net:ringing");
  const conexao = { event: "connection.update", instance: "teste", data: { state: "open" } };
  assertEquals(chaveDeIdempotencia("connection.update", "teste", conexao), "connection.update:teste:open");
  assertEquals(chaveDeIdempotencia("presence.update", "teste", { event: "presence.update", instance: "teste", data: { id: "presenca-1" } }), chaveDeIdempotencia("presence.update", "teste", { event: "presence.update", instance: "teste", data: { id: "presenca-1" } }));
});

function backendWorker(linha: Record<string, unknown>, opcoes: { falharMensagem?: boolean; donoDaInstancia?: string | null } = {}) {
  const updates: Array<{ id: string; body: Record<string, unknown> }> = [];
  const requests: string[] = [];
  const backend = async (req: Request) => {
    const url = new URL(req.url);
    const table = url.pathname.startsWith("/functions/") ? "invoke" : url.pathname.split("/").pop()!;
    requests.push(`${req.method} ${table}`);
    const body = req.method === "GET" || req.method === "HEAD" ? undefined : await req.json().catch(() => undefined);
    if (table === "invoke") return Response.json({ ok: true });
    if (table === "claim_evolution_webhook_dlq_batch") return Response.json([linha]);
    if (table === "whatsapp_instances" && req.method === "GET") {
      return Response.json(opcoes.donoDaInstancia ? [{ user_id: opcoes.donoDaInstancia }] : []);
    }
    if (table === "contacts" && req.method === "GET") return Response.json([{ id: contact, user_id: owner, company_id: null }]);
    if (table === "whatsapp_messages" && req.method === "GET") return Response.json([]);
    if (table === "whatsapp_messages" && req.method === "POST") {
      if (opcoes.falharMensagem) return Response.json({ code: "XX000", message: "gravacao falhou" }, { status: 500 });
      return Response.json({ id: "db-mensagem-1", ...(body as Record<string, unknown>) });
    }
    if (table === "interactions" && req.method === "POST") return Response.json({ id: "interacao-1", ...(body as Record<string, unknown>) });
    if (table === "evolution_webhook_dlq" && req.method === "PATCH") {
      const id = (url.searchParams.get("id") ?? "").replace("eq.", "");
      const okDono = url.searchParams.get("claimed_by") === `eq.${linha.claimed_by}`;
      const okStatus = url.searchParams.get("status") === "eq.processing";
      if (!okDono || !okStatus) return Response.json([], { status: 200 });
      updates.push({ id, body: body as Record<string, unknown> });
      return Response.json([{ id }]);
    }
    return Response.json({ id: "ok" });
  };
  return { backend, updates, requests };
}

function linhaNaFila(extra: Record<string, unknown> = {}) {
  return {
    id: "99999999-9999-4999-8999-999999999999", event: "messages.upsert", instance_name: "teste",
    user_id: owner, payload: evento, attempts: 1, max_attempts: 5,
    claimed_by: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa", ...extra,
  };
}

Deno.test("EDGE-190: worker reprocessa a linha e confirma sucesso", async () => {
  const f = backendWorker(linhaNaFila());
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({}, cron);
    assertEquals(response.status, 200);
    const json = await response.json();
    assertEquals(json.processed, 1);
    assertEquals(json.results[0].status, "succeeded");
    assertEquals(f.requests.includes("POST whatsapp_messages"), true);
    assertEquals(f.requests.includes("POST interactions"), true);
    assertEquals(f.updates.length, 1);
    const body = f.updates[0].body;
    assertEquals(f.updates[0].id, "99999999-9999-4999-8999-999999999999");
    assertEquals(body.status, "succeeded");
    assertEquals(body.attempts, 1);
    assertEquals(body.last_error, null);
    assertEquals(body.claimed_by, null);
    assertEquals(body.lease_expires_at, null);
    assertEquals(typeof body.resolved_at, "string");
  });
});

Deno.test("EDGE-190: nova falha no reprocessamento reagenda com backoff exponencial", async () => {
  const f = backendWorker(linhaNaFila({ attempts: 2 }), { falharMensagem: true });
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({}, cron);
    assertEquals(response.status, 200);
    assertEquals((await response.json()).results[0].status, "pending");
    const body = f.updates[0].body;
    assertEquals(body.status, "pending");
    assertEquals(body.attempts, 2);
    const atrasoMs = new Date(body.next_retry_at as string).getTime() - Date.now();
    assertEquals(atrasoMs > 3 * 60_000 && atrasoMs <= 4 * 60_000, true);
    assertEquals(String(body.last_error).includes("Não foi possível confirmar a mensagem"), true);
  });
});

Deno.test("EDGE-190: ultima tentativa sem sucesso vira failed (quarentena)", async () => {
  const f = backendWorker(linhaNaFila({ attempts: 5, max_attempts: 5 }), { falharMensagem: true });
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({}, cron);
    assertEquals(response.status, 200);
    assertEquals((await response.json()).results[0].status, "failed");
    const body = f.updates[0].body;
    assertEquals(body.status, "failed");
    assertEquals(typeof body.resolved_at, "string");
    assertEquals(typeof body.next_retry_at, "undefined");
  });
});

Deno.test("EDGE-190: linha sem dono e abandonada se a instancia continua sem proprietario", async () => {
  const f = backendWorker(linhaNaFila({ user_id: null }), { donoDaInstancia: null });
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({}, cron);
    assertEquals(response.status, 200);
    assertEquals((await response.json()).results[0].status, "abandoned");
    assertEquals(f.updates[0].body.status, "abandoned");
    assertEquals(f.requests.includes("GET whatsapp_instances"), true);
    assertEquals(f.requests.includes("POST whatsapp_messages"), false);
  });
});

Deno.test("EDGE-190: linha sem dono se recupera quando a instancia ainda tem proprietario", async () => {
  const f = backendWorker(linhaNaFila({ user_id: null }), { donoDaInstancia: owner });
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({}, cron);
    assertEquals(response.status, 200);
    assertEquals((await response.json()).results[0].status, "succeeded");
    assertEquals(f.updates[0].body.status, "succeeded");
    assertEquals(f.requests.includes("POST whatsapp_messages"), true);
  });
});

Deno.test("EDGE-190: worker recusa execucao sem segredo de cron", async () => {
  const f = backendWorker(linhaNaFila());
  await withHandler("process-evolution-dlq", f.backend, async submit => {
    const response = await submit({});
    assertEquals(response.status, 401);
    await response.body?.cancel();
    assertEquals(f.requests.length, 0);
  });
});
