/* eslint-disable max-lines -- casos de assinatura, replay e DLQ do webhook: dividir esconderia o contrato unico do endpoint. */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// INFR-030: o handler de incoming-webhook nunca teve teste. Estes cenarios rodam
// o index.ts de verdade contra um Supabase falso e cobrem as garantias que
// protegem a entrada de dados de terceiros: token, assinatura HMAC, janela de
// replay, idempotencia, origem, quota, mapeamento, dono do registro e DLQ.

const owner = "11111111-1111-4111-8111-111111111111";
const TOKEN = "tok-webhook-teste";
const SECRET = "segredo-hmac-teste";
const IDEM = "idem-webhook-0001";

type Row = Record<string, unknown>;

interface FixtureOptions {
  webhook?: Row | null;
  duplicateNonce?: boolean;
  quota?: { exceeded: boolean; overage_blocked: boolean };
  insertError?: string;
  dlqError?: string;
  hasRole?: boolean;
}

async function hmacHex(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const digest = await crypto.subtle.sign(
    "HMAC",
    key,
    new TextEncoder().encode(message),
  );
  return Array.from(new Uint8Array(digest)).map((b) =>
    b.toString(16).padStart(2, "0")
  ).join("");
}

async function signedHeaders(
  raw: string,
  opts: { timestamp?: number; idem?: string; secret?: string } = {},
): Promise<Record<string, string>> {
  const timestamp = String(opts.timestamp ?? Date.now());
  const idem = opts.idem ?? IDEM;
  const signature = await hmacHex(
    opts.secret ?? SECRET,
    `${timestamp}.${idem}.${raw}`,
  );
  return {
    "x-webhook-token": TOKEN,
    "x-lovable-timestamp": timestamp,
    "x-webhook-idempotency-key": idem,
    "x-lovable-signature": `sha256=${signature}`,
  };
}

function fixture(options: FixtureOptions = {}) {
  const webhook: Row | null = options.webhook === null ? null : {
    id: "wh-1",
    token: TOKEN,
    is_active: true,
    require_signature: true,
    webhook_secret: SECRET,
    replay_window_seconds: 300,
    allowed_origins: null,
    field_mapping: { first_name: "name", email: "contact.email" },
    target_entity: "contact",
    created_by: owner,
    total_calls: 7,
    total_errors: 2,
    ...(options.webhook ?? {}),
  };
  const logs: Row[] = [];
  const nonces: Row[] = [];
  const released: string[] = [];
  const written: Row[] = [];
  const dlq: Row[] = [];
  const stats: Row[] = [];
  const rpcs: string[] = [];
  const unexpected: string[] = [];

  const fail = (message: string) =>
    Response.json({ code: "23502", message }, { status: 400 });

  const backend = async (req: Request): Promise<Response> => {
    const url = new URL(req.url);
    const table = url.pathname.split("/").pop();
    const method = req.method;
    if (url.pathname.startsWith("/rest/v1/rpc/")) {
      rpcs.push(String(table));
      // has_role e SECURITY INVOKER: sob service_role (sem claim `sub`) o banco devolve
      // false para qualquer alvo. Quem responde sobre o alvo e has_role_interno.
      if (table === "has_role") return Response.json(false);
      if (table === "has_role_interno") return Response.json(options.hasRole === true);
      if (table === "increment_webhook_quota") {
        return Response.json(
          options.quota ?? { exceeded: false, overage_blocked: false },
        );
      }
      return Response.json(null);
    }
    if (method === "GET" && table === "incoming_webhooks") {
      if (!webhook) return Response.json([]);
      if (url.searchParams.get("token") !== `eq.${String(webhook.token)}`) {
        return Response.json([]);
      }
      if (
        webhook.is_active !== true ||
        url.searchParams.get("is_active") !== "eq.true"
      ) return Response.json([]);
      return Response.json([structuredClone(webhook)]);
    }
    if (method === "PATCH" && table === "incoming_webhooks") {
      stats.push(await req.json());
      return new Response(null, { status: 204 });
    }
    if (method === "POST" && table === "incoming_webhook_logs") {
      logs.push(await req.json());
      return new Response(null, { status: 201 });
    }
    if (method === "POST" && table === "incoming_webhook_nonces") {
      if (options.duplicateNonce) {
        return Response.json(
          { code: "23505", message: "duplicate key value" },
          { status: 409 },
        );
      }
      nonces.push(await req.json());
      return new Response(null, { status: 201 });
    }
    if (method === "DELETE" && table === "incoming_webhook_nonces") {
      if (url.searchParams.has("idempotency_key")) {
        released.push(
          String(url.searchParams.get("idempotency_key")).replace(/^eq\./, ""),
        );
      }
      return new Response(null, { status: 204 });
    }
    if (method === "POST" && table === "contacts") {
      if (options.insertError) return fail(options.insertError);
      const row = await req.json() as Row;
      written.push(row);
      if (!req.headers.get("prefer")?.includes("return=representation")) {
        return new Response(null, { status: 201 });
      }
      return Response.json([{ ...row, id: "contato-1" }], { status: 201 });
    }
    if (method === "POST" && table === "incoming_webhook_dlq") {
      if (options.dlqError) return fail(options.dlqError);
      dlq.push(await req.json());
      return new Response(null, { status: 201 });
    }
    unexpected.push(`${method} ${url.pathname}${url.search}`);
    return Response.json({ code: "XX000", message: "requisicao inesperada" }, {
      status: 500,
    });
  };
  return {
    webhook,
    logs,
    nonces,
    released,
    written,
    dlq,
    stats,
    rpcs,
    unexpected,
    backend,
  };
}

const payload = { name: "Ana", contact: { email: "ana@exemplo.com" } };
const mapped = { first_name: "Ana", email: "ana@exemplo.com" };

Deno.test("incoming-webhook recusa POST sem token antes de consultar o webhook", async () => {
  const f = fixture();
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(payload);
    assertEquals(response.status, 401);
    assertEquals(await response.json(), { error: "Token obrigatório" });
    assertEquals(f.logs.length, 0);
    assertEquals(f.written.length, 0);
    assertEquals(f.rpcs.length, 0);
    assertEquals(f.unexpected, []);
  });
});

Deno.test("incoming-webhook responde 404 para token desconhecido ou webhook inativo", async () => {
  const cenarios: (Row | null)[] = [null, { token: "outro-token" }, {
    is_active: false,
  }];
  for (const webhook of cenarios) {
    const f = fixture({ webhook });
    await withHandler("incoming-webhook", f.backend, async (submit) => {
      const response = await submit(payload, { "x-webhook-token": TOKEN });
      assertEquals(response.status, 404, JSON.stringify(webhook));
      assertEquals(await response.json(), {
        error: "Webhook inválido ou inativo",
      });
      assertEquals(f.logs.length, 0);
      assertEquals(f.written.length, 0);
      assertEquals(f.rpcs.length, 0);
    });
  }
});

Deno.test("incoming-webhook recusa webhook sem assinatura HMAC obrigatória configurada", async () => {
  const cenarios: Row[] = [
    { require_signature: false },
    { webhook_secret: "" },
    { webhook_secret: null },
  ];
  for (const webhook of cenarios) {
    const f = fixture({ webhook });
    await withHandler("incoming-webhook", f.backend, async (submit) => {
      const response = await submit(payload, { "x-webhook-token": TOKEN });
      assertEquals(response.status, 503, JSON.stringify(webhook));
      assertEquals(await response.json(), {
        error: "Webhook desativado até configurar assinatura HMAC",
      });
      assertEquals(f.written.length, 0);
      assertEquals(f.nonces.length, 0);
      assertEquals(f.rpcs.length, 0);
    });
  }
});

Deno.test("incoming-webhook rejeita assinatura ausente, errada, expirada ou chave de idempotência inválida", async () => {
  const raw = JSON.stringify(payload);
  for (
    const cenario of ["ausente", "errada", "expirada", "idem-curta"] as const
  ) {
    const f = fixture();
    await withHandler("incoming-webhook", f.backend, async (submit) => {
      let headers: Record<string, string>;
      if (cenario === "ausente") headers = { "x-webhook-token": TOKEN };
      else if (cenario === "errada") {
        headers = {
          ...(await signedHeaders(raw)),
          "x-lovable-signature": `sha256=${"0".repeat(64)}`,
        };
      } else if (cenario === "expirada") {
        headers = await signedHeaders(raw, { timestamp: Date.now() - 301_000 });
      } else headers = await signedHeaders(raw, { idem: "curta" });
      const response = await submit(payload, headers);
      assertEquals(response.status, 401, cenario);
      assertEquals(
        (await response.json()).error,
        "Headers ou assinatura inválidos",
        cenario,
      );
      assertEquals(f.logs.length, 1, cenario);
      assertEquals(f.logs[0].status, "error", cenario);
      assertEquals(f.logs[0].http_status, 401, cenario);
      assertEquals(f.nonces.length, 0, cenario);
      assertEquals(f.written.length, 0, cenario);
      assertEquals(f.rpcs.includes("increment_webhook_quota"), false, cenario);
    });
  }
});

Deno.test("incoming-webhook recusa origem fora da allowlist do webhook", async () => {
  const f = fixture({
    webhook: { allowed_origins: ["https://app.exemplo.com"] },
  });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const raw = JSON.stringify(payload);
    const headers = {
      ...(await signedHeaders(raw)),
      origin: "https://outro.exemplo.com",
    };
    const response = await submit(payload, headers);
    assertEquals(response.status, 403);
    assertEquals(await response.json(), { error: "Origem não permitida" });
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].http_status, 403);
    assertEquals(f.nonces.length, 0);
    assertEquals(f.written.length, 0);
    assertEquals(f.rpcs.includes("increment_webhook_quota"), false);
  });
});

Deno.test("incoming-webhook em dry-run devolve o mapeamento sem gravar, sem cota e sem estatística", async () => {
  const f = fixture();
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const raw = JSON.stringify(payload);
    const ts = Date.now();
    const response = await submit(
      payload,
      await signedHeaders(raw, { timestamp: ts }),
      "dry_run=true",
    );
    assertEquals(response.status, 200);
    assertEquals(await response.json(), {
      success: true,
      queued: false,
      data: { dry_run: true, mapped_row: mapped, target_table: "contacts" },
      error: null,
      message: null,
      dry_run: true,
    });
    assertEquals(f.written.length, 0);
    assertEquals(f.stats.length, 0);
    assertEquals(f.rpcs.includes("increment_webhook_quota"), false);
    assertEquals(f.nonces, [{
      webhook_id: "wh-1",
      idempotency_key: IDEM,
      expires_at: new Date(ts + 300_000).toISOString(),
    }]);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "success");
    assertEquals(f.logs[0].http_status, 200);
  });
});

Deno.test("incoming-webhook grava o contato no dono do webhook e contabiliza a chamada", async () => {
  const f = fixture();
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 200);
    assertEquals(await response.json(), {
      success: true,
      queued: false,
      data: { ...mapped, user_id: owner, id: "contato-1" },
      error: null,
      message: null,
      dry_run: false,
    });
    assertEquals(f.written, [{ ...mapped, user_id: owner }]);
    assertEquals(f.rpcs.includes("increment_webhook_quota"), true);
    assertEquals(f.stats.length, 1);
    assertEquals(f.stats[0].total_calls, 8);
    assertEquals(f.stats[0].total_errors, 2);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "success");
    assertEquals(f.logs[0].http_status, 200);
    assertEquals(f.unexpected, []);
  });
});

// Caminho feliz: os mapeamentos dos modelos da tela, o padrão do formulário e
// uma linha com tipos variados de cada entidade continuam aceitos.
Deno.test("incoming-webhook aceita os campos legítimos de cada entidade", async () => {
  const cenarios: [string, Row][] = [
    ["contact", { first_name: "Maria", last_name: "Souza", email: "m@exemplo.com", phone: 5511988887777 }],
    ["contact", { first_name: "Ana", email: null, role_title: "Compras", linkedin: "in/ana", notes: "ok", tags: ["vip"], user_id: "outro-dono" }],
    ["company", { nome_crm: "Acme", cnpj: "00000000000191", capital_social: "1500.50", is_customer: true }],
    ["deal", { titulo: "Pedido", valor: 1500, probabilidade: "40", metadata: { origem: "site" } }],
    ["interaction", { contact_id: owner, channel: "email", direction: "inbound", assunto: "Oi", duration: 60 }],
    ["note", { contact_id: owner, content: "Anotação", is_pinned: false }],
  ];
  for (const [target_entity, linha] of cenarios) {
    const f = fixture({ webhook: { target_entity, field_mapping: {} } });
    await withHandler("incoming-webhook", f.backend, async (submit) => {
      const headers = await signedHeaders(JSON.stringify(linha));
      const response = await submit(linha, headers, "dry_run=true");
      const corpo = await response.json();
      assertEquals(response.status, 200, JSON.stringify(corpo));
      assertEquals(corpo.data.mapped_row, linha);
    });
  }
});

Deno.test("incoming-webhook recusa com 400 campo protegido, desconhecido ou inválido sem gravar", async () => {
  const cenarios: [string, Row, string[]][] = [
    ["contact", { first_name: "Ana", id: "x", created_at: "2020-01-01", deleted_at: null, relationship_score: 100 }, ["id", "created_at", "deleted_at", "relationship_score"]],
    ["contact", { first_name: { a: 1 }, email: "a".repeat(2_001) }, ["first_name", "email"]],
    ["company", { nome_crm: "Acme", lead_score: 99, bitrix_company_id: 1 }, ["lead_score", "bitrix_company_id"]],
    ["deal", { titulo: "Pedido", valor: "muito" }, ["valor"]],
    ["note", { title: "Bug", body: "Erro" }, ["title", "body"]],
  ];
  for (const [target_entity, linha, campos] of cenarios) {
    const f = fixture({ webhook: { target_entity, field_mapping: {} } });
    await withHandler("incoming-webhook", f.backend, async (submit) => {
      const response = await submit(linha, await signedHeaders(JSON.stringify(linha)));
      assertEquals(response.status, 400, target_entity);
      const corpo = await response.json();
      assertEquals(corpo.error, "Campos recusados");
      assertEquals([...corpo.campos].sort(), [...campos].sort());
      assertEquals(f.written.length, 0);
      assertEquals(f.dlq.length, 0);
      assertEquals(f.nonces.length, 0);
      assertEquals(f.rpcs.includes("increment_webhook_quota"), false);
      assertEquals(f.logs.length, 1);
      assertEquals(f.logs[0].http_status, 400);
      assertEquals(f.unexpected, []);
    });
  }
});

Deno.test("incoming-webhook rejeita replay da mesma chave de idempotência com 409 sem gravar", async () => {
  const f = fixture({ duplicateNonce: true });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 409);
    assertEquals(await response.json(), { error: "Requisição duplicada" });
    assertEquals(f.written.length, 0);
    assertEquals(f.rpcs.length, 0);
    assertEquals(f.stats.length, 0);
    assertEquals(f.logs.length, 0);
  });
});

Deno.test("incoming-webhook barra quota mensal excedida com 429 e devolve o nonce", async () => {
  const f = fixture({ quota: { exceeded: true, overage_blocked: true } });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 429);
    assertEquals((await response.json()).error, "Quota mensal excedida");
    assertEquals(f.written.length, 0);
    assertEquals(f.released, [IDEM]);
    assertEquals(f.stats.length, 0);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "error");
    assertEquals(f.logs[0].http_status, 429);
    assertEquals(f.logs[0].error_message, "Quota mensal excedida");
  });
});

Deno.test("incoming-webhook enfileira na DLQ quando o destino recusa a gravação e responde 202", async () => {
  const f = fixture({ insertError: "null value in column first_name" });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const before = Date.now();
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 202);
    assertEquals(await response.json(), {
      success: true,
      queued: true,
      data: { queued: true },
      error: null,
      message: "Webhook aceito e enfileirado para nova tentativa",
      dry_run: false,
    });
    assertEquals(f.written.length, 0);
    assertEquals(f.dlq.length, 1);
    assertEquals(f.dlq[0].webhook_id, "wh-1");
    assertEquals(f.dlq[0].payload, payload);
    assertEquals(f.dlq[0].last_error, "null value in column first_name");
    const retry = Date.parse(String(f.dlq[0].next_retry_at));
    assertEquals(
      retry >= before + 120_000 && retry <= Date.now() + 120_000,
      true,
    );
    assertEquals(f.nonces.length, 1);
    assertEquals(f.released, []);
    assertEquals(f.stats[0].total_calls, 8);
    assertEquals(f.stats[0].total_errors, 2);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "queued");
    assertEquals(f.logs[0].http_status, 202);
  });
});

Deno.test("incoming-webhook responde 500 e libera o nonce quando destino e DLQ falham", async () => {
  const f = fixture({ insertError: "boom", dlqError: "dlq fora do ar" });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 500);
    assertEquals(await response.json(), {
      success: false,
      queued: false,
      data: null,
      error: "Falha ao processar webhook",
      message: null,
      dry_run: false,
    });
    assertEquals(f.released, [IDEM]);
    assertEquals(f.stats[0].total_calls, 8);
    assertEquals(f.stats[0].total_errors, 3);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "error");
    assertEquals(f.logs[0].http_status, 500);
  });
});

Deno.test("incoming-webhook com entidade sem tabela mapeada só confirma o recebimento", async () => {
  const f = fixture({ webhook: { target_entity: "custom" } });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      await signedHeaders(JSON.stringify(payload)),
    );
    assertEquals(response.status, 200);
    assertEquals(await response.json(), {
      success: true,
      queued: false,
      data: { received: true, payload: mapped },
      error: null,
      message: null,
      dry_run: false,
    });
    assertEquals(f.written.length, 0);
    assertEquals(f.dlq.length, 0);
    assertEquals(f.logs.length, 1);
    assertEquals(f.logs[0].status, "success");
  });
});

Deno.test("incoming-webhook só aceita replay administrativo com Bearer de admin", async () => {
  const f = fixture({ hasRole: false });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      { "x-webhook-token": TOKEN },
      "admin_replay=true",
    );
    assertEquals(response.status, 403);
    assertEquals(await response.json(), {
      error: "Replay restrito a administradores",
    });
    assertEquals(f.written.length, 0);
    assertEquals(f.nonces.length, 0);
    assertEquals(f.logs.length, 0);
  });
});

Deno.test("incoming-webhook admin replay grava com chave própria sem exigir assinatura", async () => {
  const f = fixture({ hasRole: true });
  await withHandler("incoming-webhook", f.backend, async (submit) => {
    const response = await submit(
      payload,
      { "x-webhook-token": TOKEN, authorization: "Bearer jwt-admin" },
      "admin_replay=true",
    );
    assertEquals(response.status, 200);
    assertEquals((await response.json()).success, true);
    assertEquals(f.rpcs.includes("has_role_interno"), true);
    assertEquals(f.written.length, 1);
    assertEquals(f.written[0].user_id, owner);
    assertEquals(f.nonces.length, 1);
    assertEquals(
      String(f.nonces[0].idempotency_key).startsWith("admin-replay-"),
      true,
    );
  });
});
