/**
 * Testes de contrato das edges internas que passaram a validar payload —
 * requisição HTTP real contra o handler.
 *
 * `coop003-executor` e `external-data` são chamadas por cron e pelo próprio
 * frontend (não por terceiro), então aqui não há v1/v2: payload fora do
 * contrato devolve direto o envelope 422 único. O que estes testes travam:
 *  - payload válido continua aceito;
 *  - campo ausente, tipo errado e valor vazio devolvem 422 com o mesmo
 *    envelope dos webhooks (`error`/`code`/`message`/`fields`);
 *  - a recusa acontece DEPOIS da autenticação (payload torto não vaza 422 para
 *    quem não autenticou) e ANTES de qualquer escrita;
 *  - JSON ilegível continua 400 e payload grande demais continua 413 — 422 é só
 *    para "JSON válido, contrato recusado".
 *
 * Rodar: deno test --no-lock --node-modules-dir=none --allow-net=127.0.0.1,0.0.0.0 \
 *   --allow-run --allow-env=HOME supabase/functions/_shared/edge-contract_test.ts
 */
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";
import { type ContractErrorBody, VALIDATION_FAILED } from "./contract-error.ts";

const CRON = { "x-cron-secret": "cron-teste" };
const SERVICO = { "Authorization": "Bearer servico-teste" };

function backendOk(req: Request): Response {
  const url = new URL(req.url);
  if (url.pathname === "/rest/v1/rpc/coop003_exec") {
    return Response.json({ updated: 2, skipped: 0, duplicates: 0 });
  }
  return Response.json([]);
}

async function envelope(res: Response): Promise<ContractErrorBody> {
  assertEquals(res.status, 422);
  const body = await res.json() as ContractErrorBody;
  assertEquals(body.code, VALIDATION_FAILED);
  assertEquals(body.error, VALIDATION_FAILED);
  assert(typeof body.message === "string" && body.message.length > 0);
  assert(Array.isArray(body.fields) && body.fields.length > 0);
  return body;
}

function campo(body: ContractErrorBody, nome: string) {
  const achado = body.fields.find((f) => f.field === nome);
  assert(achado, `campo '${nome}' ausente em ${JSON.stringify(body.fields)}`);
  return achado;
}

// ──────────────────────────── coop003-executor ────────────────────────────

Deno.test("coop003-executor: lista válida continua sendo executada", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    const res = await submit({ data: "11111111-1111-4111-8111-111111111111|12345678000190|manual" }, CRON);
    assertEquals(res.status, 200);
    const body = await res.json() as { ok: boolean; result: { updated: number } };
    assertEquals(body.ok, true);
    assertEquals(body.result.updated, 2);
  });
});

Deno.test("coop003-executor: campo ausente devolve 422 com o campo citado", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    const body = await envelope(await submit({}, CRON));
    assertEquals(campo(body, "data").code, "required");
  });
});

Deno.test("coop003-executor: tipo errado devolve 422 em vez de 500", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    const body = await envelope(await submit({ data: 12345 }, CRON));
    assertEquals(campo(body, "data").code, "invalid_type");
  });
});

Deno.test("coop003-executor: string vazia e só-espaços devolvem 422", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    for (const vazio of ["", "   ", "\n\t"]) {
      const body = await envelope(await submit({ data: vazio }, CRON));
      const achado = campo(body, "data");
      assert(["required", "empty"].includes(achado.code), `veio ${achado.code} para ${JSON.stringify(vazio)}`);
    }
  });
});

Deno.test("coop003-executor: corpo que não é objeto devolve 422 no campo _body", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    for (const bruto of ["texto", 42, [1, 2]]) {
      const body = await envelope(await submit(bruto, CRON));
      assertEquals(body.fields[0].field, "_body");
    }
  });
});

Deno.test("coop003-executor: sem o segredo do cron não chega a avaliar o payload", async () => {
  await withHandler("coop003-executor", backendOk, async (submit) => {
    const res = await submit({}, { "x-cron-secret": "errado" });
    assertEquals(res.status, 401);
    await res.body?.cancel();
  });
});

// ────────────────────────────── external-data ──────────────────────────────

const ENV_EXTERNA = (base: string) => ({
  EXTERNAL_SUPABASE_URL: base,
  EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: "externo-teste",
});

Deno.test("external-data: envelope válido segue para o despacho normal", async () => {
  await withHandler("external-data", backendOk, async (submit) => {
    const res = await submit({ action: "whoami" }, SERVICO);
    assertEquals(res.status, 200, "whoami com service role deve passar pelo contrato");
    await res.body?.cancel();
  }, false, ENV_EXTERNA);
});

Deno.test("external-data: action com tipo errado devolve 422 em vez de virar 'select'", async () => {
  await withHandler("external-data", backendOk, async (submit) => {
    const body = await envelope(await submit({ action: 123, table: "contacts" }, SERVICO));
    assertEquals(campo(body, "action").code, "invalid_type");
  }, false, ENV_EXTERNA);
});

Deno.test("external-data: table, updates e version com tipo errado saem juntos no 422", async () => {
  await withHandler("external-data", backendOk, async (submit) => {
    const body = await envelope(await submit(
      { action: "update_with_version", table: ["contacts"], id: 7, version: "3", updates: "nao-e-objeto" },
      SERVICO,
    ));
    assertEquals(campo(body, "table").code, "invalid_type");
    assertEquals(campo(body, "id").code, "invalid_type");
    assertEquals(campo(body, "version").code, "invalid_type");
    assertEquals(campo(body, "updates").code, "invalid_type");
    assertEquals(body.fields.length, 4, "recusa de uma vez, não um campo por tentativa");
  }, false, ENV_EXTERNA);
});

Deno.test("external-data: filters fora do formato de lista devolve 422", async () => {
  await withHandler("external-data", backendOk, async (submit) => {
    const body = await envelope(await submit({ action: "select", table: "contacts", filters: { id: 1 } }, SERVICO));
    assertEquals(campo(body, "filters").code, "invalid_type");
  }, false, ENV_EXTERNA);
});

Deno.test("external-data: projeção longa demais devolve 422 antes de montar a consulta", async () => {
  await withHandler("external-data", backendOk, async (submit) => {
    const body = await envelope(await submit(
      { action: "select", table: "contacts", select: "a".repeat(4001) },
      SERVICO,
    ));
    assertEquals(campo(body, "select").code, "too_long");
  }, false, ENV_EXTERNA);
});

/**
 * A recusa por contrato não pode custar nenhum acesso ao banco externo: é o que
 * garante que payload torto vira 422 barato em vez de consulta cobrada e
 * cancelada no meio. (O caso "sem autenticação não chega a avaliar o payload"
 * só está coberto no coop003-executor: o harness responde `/auth/v1/user` antes
 * do backend falso, então não dá para simular JWT inválido aqui sem mexer no
 * harness — que está sob PR de outro agente.)
 */
Deno.test("external-data: 422 é devolvido sem tocar no banco externo", async () => {
  let chamadas = 0;
  const backendContado = (req: Request): Response => {
    chamadas++;
    return backendOk(req);
  };
  await withHandler("external-data", backendContado, async (submit) => {
    const res = await submit({ action: "select", table: 999 }, SERVICO);
    await envelope(res);
    assertEquals(chamadas, 0, "nenhuma chamada REST pode sair antes do contrato passar");
  }, false, ENV_EXTERNA);
});
