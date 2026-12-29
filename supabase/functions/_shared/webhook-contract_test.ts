/**
 * Testes de contrato dos webhooks públicos — requisição HTTP real contra o
 * handler, não só contra o schema.
 *
 * O que travam, por webhook (`lux-webhook` e `form-submit-handler`):
 *  - payload válido continua aceito, no v1 e no v2;
 *  - quem não declara versão fica no contrato v1 e recebe o MESMO 400 de antes
 *    (é a prova de compatibilidade retroativa: publicar o v2 não derruba o
 *    integrador do n8n nem formulário já publicado em página de cliente);
 *  - no v2, campo ausente, tipo errado e valor vazio devolvem 422 com o mesmo
 *    envelope (`error`/`code`/`message`/`fields`) nos dois endpoints;
 *  - versão de contrato desconhecida devolve 400 `UNSUPPORTED_CONTRACT_VERSION`;
 *  - enquanto o v1 está em descontinuação, a resposta carrega `Deprecation`.
 *
 * Rodar: deno test --no-lock --node-modules-dir=none --allow-net=127.0.0.1,0.0.0.0 \
 *   --allow-run --allow-env=HOME supabase/functions/_shared/webhook-contract_test.ts
 */
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";
import {
  type ContractErrorBody,
  UNSUPPORTED_CONTRACT_VERSION,
  VALIDATION_FAILED,
} from "./contract-error.ts";

const LUX_ID = "22222222-2222-4222-8222-222222222222";
const SEGREDO_LUX = { "x-lux-secret": "lux-teste" };

/** Backend falso: responde qualquer rota REST com sucesso vazio. */
function backendOk(req: Request): Response {
  const url = new URL(req.url);
  if (url.pathname === "/rest/v1/lux_intelligence") {
    return Response.json(req.method === "GET"
      ? { entity_type: "company", entity_id: LUX_ID, user_id: LUX_ID }
      : []);
  }
  if (url.pathname === "/rest/v1/rpc/submit_public_form") {
    return Response.json({ id: "formulario-1" });
  }
  return Response.json([]);
}

/** Confere que a recusa segue o envelope único e devolve os campos citados. */
async function envelope(res: Response, status: number, code: string): Promise<ContractErrorBody> {
  assertEquals(res.status, status, `status esperado ${status}`);
  const body = await res.json() as ContractErrorBody;
  assertEquals(body.code, code);
  assertEquals(body.error, code, "campo 'error' repete o código, para o frontend reconhecer");
  assert(typeof body.message === "string" && body.message.length > 0, "envelope sem mensagem");
  assert(Array.isArray(body.fields), "envelope sem lista de campos");
  return body;
}

function campo(body: ContractErrorBody, nome: string) {
  const achado = body.fields.find((f) => f.field === nome);
  assert(achado, `campo '${nome}' ausente em ${JSON.stringify(body.fields)}`);
  return achado;
}

// ───────────────────────────── lux-webhook ─────────────────────────────

Deno.test("lux-webhook: payload válido é aceito no contrato padrão (v1)", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ luxRecordId: LUX_ID, status: "completed" }, SEGREDO_LUX);
    assertEquals(res.status, 200);
    assertEquals(await res.json(), { success: true });
  });
});

Deno.test("lux-webhook: v1 recusa luxRecordId ausente com o MESMO 400 de antes", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ status: "completed" }, SEGREDO_LUX);
    assertEquals(res.status, 400, "contrato v1 não pode virar 422 — quebraria o n8n");
    assertEquals(await res.json(), { error: "luxRecordId is required" });
  });
});

Deno.test("lux-webhook: v1 aceita luxRecordId que não é UUID (tolerância herdada)", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ luxRecordId: "registro-legado-7" }, SEGREDO_LUX);
    assertEquals(res.status, 200, "apertar o tipo no v1 derrubaria integração em produção");
    await res.body?.cancel();
  });
});

Deno.test("lux-webhook: resposta do v1 avisa que o contrato está em descontinuação", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ luxRecordId: LUX_ID }, SEGREDO_LUX);
    assertEquals(res.headers.get("Deprecation"), "true");
    assertEquals(res.headers.get("X-Contract-Successor"), "v2");
    assertEquals(res.headers.get("X-Contract-Version"), "v1");
    await res.body?.cancel();
  });
});

Deno.test("lux-webhook: v2 recusa campo obrigatório ausente com 422", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ status: "completed" }, { ...SEGREDO_LUX, "x-contract-version": "v2" });
    const body = await envelope(res, 422, VALIDATION_FAILED);
    assertEquals(campo(body, "luxRecordId").code, "required");
  });
});

Deno.test("lux-webhook: v2 recusa tipo errado com 422", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit(
      { luxRecordId: 12345, stakeholders: "não é lista" },
      { ...SEGREDO_LUX, "x-contract-version": "v2" },
    );
    const body = await envelope(res, 422, VALIDATION_FAILED);
    assertEquals(campo(body, "luxRecordId").code, "invalid_type");
    assertEquals(campo(body, "stakeholders").code, "invalid_type");
    assertEquals(body.fields.length, 2, "lista todos os campos recusados, não só o primeiro");
  });
});

Deno.test("lux-webhook: v2 recusa valor vazio e formato inválido com 422", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    for (const vazio of ["", "   "]) {
      const res = await submit({ luxRecordId: vazio }, { ...SEGREDO_LUX, "x-contract-version": "v2" });
      const body = await envelope(res, 422, VALIDATION_FAILED);
      const achado = campo(body, "luxRecordId");
      assert(
        ["required", "empty", "invalid_format"].includes(achado.code),
        `código inesperado para vazio: ${achado.code}`,
      );
    }
  });
});

Deno.test("lux-webhook: v2 recusa status fora da lista prevista", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit(
      { luxRecordId: LUX_ID, status: "concluido" },
      { ...SEGREDO_LUX, "x-contract-version": "v2" },
    );
    const body = await envelope(res, 422, VALIDATION_FAILED);
    assertEquals(campo(body, "status").code, "invalid_enum");
  });
});

Deno.test("lux-webhook: v2 aceita payload completo e não marca descontinuação", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({
      luxRecordId: LUX_ID,
      status: "completed",
      aiSummary: "resumo",
      fieldsUpdated: ["cnpj"],
      socialAnalysis: { seguidores: 10 },
    }, { ...SEGREDO_LUX, "x-contract-version": "v2" });
    assertEquals(res.status, 200);
    assertEquals(res.headers.get("Deprecation"), null);
    assertEquals(res.headers.get("X-Contract-Version"), "v2");
    await res.body?.cancel();
  });
});

Deno.test("lux-webhook: versão de contrato desconhecida devolve 400 com código próprio", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({ luxRecordId: LUX_ID }, { ...SEGREDO_LUX, "x-contract-version": "v9" });
    const body = await envelope(res, 400, UNSUPPORTED_CONTRACT_VERSION);
    assertEquals(campo(body, "x-contract-version").code, "invalid_enum");
  });
});

Deno.test("lux-webhook: contrato só é aplicado depois do segredo do webhook", async () => {
  await withHandler("lux-webhook", backendOk, async (submit) => {
    const res = await submit({}, { "x-lux-secret": "errado", "x-contract-version": "v2" });
    assertEquals(res.status, 401, "payload inválido não pode vazar 422 para quem não autenticou");
    await res.body?.cancel();
  });
});

// ────────────────────────── form-submit-handler ──────────────────────────

Deno.test("form-submit-handler: payload válido é aceito no contrato padrão (v1)", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const res = await submit({ slug: "contato", data: { nome: "Ana" } });
    assertEquals(res.status, 200);
    assertEquals(await res.json(), { ok: true, id: "formulario-1" });
  });
});

Deno.test("form-submit-handler: v1 mantém as mensagens de erro herdadas", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const semSlug = await submit({ data: { nome: "Ana" } });
    assertEquals(semSlug.status, 400);
    assertEquals(await semSlug.json(), { error: "slug required (string ≤128 chars)" });

    const semData = await submit({ slug: "contato" });
    assertEquals(semData.status, 400);
    assertEquals(await semData.json(), { error: "data must be a plain object" });
  });
});

Deno.test("form-submit-handler: v2 devolve o mesmo envelope 422 do outro webhook", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const res = await submit({ data: { nome: "Ana" } }, { "x-contract-version": "v2" });
    const body = await envelope(res, 422, VALIDATION_FAILED);
    assertEquals(campo(body, "slug").code, "required");
  });
});

Deno.test("form-submit-handler: v2 recusa tipo errado e valor vazio", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const tipoErrado = await submit({ slug: 7, data: [] }, { "x-contract-version": "v2" });
    const b1 = await envelope(tipoErrado, 422, VALIDATION_FAILED);
    assertEquals(campo(b1, "slug").code, "invalid_type");
    assertEquals(campo(b1, "data").code, "invalid_type");

    const vazio = await submit({ slug: "", data: {} }, { "x-contract-version": "v2" });
    const b2 = await envelope(vazio, 422, VALIDATION_FAILED);
    assertEquals(campo(b2, "slug").code, "empty");
  });
});

Deno.test("form-submit-handler: v2 recusa slug com caractere fora do formato", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const res = await submit({ slug: "contato/../admin", data: {} }, { "x-contract-version": "v2" });
    const body = await envelope(res, 422, VALIDATION_FAILED);
    assertEquals(campo(body, "slug").code, "invalid_format");
  });
});

Deno.test("form-submit-handler: honeypot continua respondendo 200 antes do contrato", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    // Sem slug nem data: no v2 isso daria 422, mas a armadilha vem antes de propósito.
    const versoes: Record<string, string>[] = [{}, { "x-contract-version": "v2" }];
    for (const versao of versoes) {
      const res = await submit({ _hp: "robô preencheu" }, versao);
      assertEquals(res.status, 200, "robô não pode descobrir a armadilha pelo 422");
      assertEquals(await res.json(), { ok: true });
    }
  });
});

Deno.test("form-submit-handler: query ?contract=v2 vale tanto quanto o cabeçalho", async () => {
  await withHandler("form-submit-handler", backendOk, async (submit) => {
    const res = await submit({ data: {} }, {}, "contract=v2");
    await envelope(res, 422, VALIDATION_FAILED);
  });
});
