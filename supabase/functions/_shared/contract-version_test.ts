/**
 * Testes de contrato do versionamento v1/v2 dos webhooks.
 *
 * O que estes testes travam:
 *  - integrador que não declara versão continua recebendo o contrato antigo
 *    (compatibilidade retroativa — sem isso, publicar o v2 quebra terceiros);
 *  - versão desconhecida é recusada com o mesmo envelope dos erros de payload;
 *  - enquanto o v1 está em descontinuação, a resposta carrega Deprecation,
 *    Sunset e Warning — é só por esses cabeçalhos que o integrador descobre
 *    que precisa migrar antes da data.
 *
 * Rodar: deno test --no-lock --node-modules-dir=none supabase/functions/_shared/contract-version_test.ts
 */
import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  deprecationHeaders,
  normalizeVersion,
  resolveContractVersion,
  withVersionHeaders,
  type VersionPolicy,
} from "./contract-version.ts";
import { type ContractErrorBody, UNSUPPORTED_CONTRACT_VERSION } from "./contract-error.ts";

/** Política de exemplo: v1 ainda aceito, porém em descontinuação; v2 é o novo. */
const POLITICA: VersionPolicy = {
  supported: ["v1", "v2"],
  padrao: "v1",
  depreciadas: { v1: { sunset: "2027-06-30", substituta: "v2" } },
};

const SO_V1: VersionPolicy = { supported: ["v1"], padrao: "v1" };

function pedido(init?: { header?: string; query?: string; path?: string }): Request {
  const caminho = init?.path ?? "/webhook-exemplo";
  const query = init?.query ? `?${init.query}` : "";
  const url = `https://exemplo.test${caminho}${query}`;
  return new Request(url, {
    method: "POST",
    headers: init?.header ? { "x-contract-version": init.header } : undefined,
  });
}

// --- Normalização -----------------------------------------------------------

Deno.test("normalizeVersion aceita v2, V2 e 2; recusa o resto", () => {
  assertEquals(normalizeVersion("v2"), "v2");
  assertEquals(normalizeVersion("V2"), "v2");
  assertEquals(normalizeVersion("2"), "v2");
  assertEquals(normalizeVersion(" v10 "), "v10");
  assertEquals(normalizeVersion("latest"), null);
  assertEquals(normalizeVersion("v2.1"), null);
  assertEquals(normalizeVersion(""), null);
  assertEquals(normalizeVersion(null), null);
});

// --- Compatibilidade retroativa ----------------------------------------------

Deno.test("sem versão declarada o chamador fica no contrato padrão (v1)", () => {
  const ver = resolveContractVersion(pedido(), POLITICA);
  assert(!(ver instanceof Response));
  if (ver instanceof Response) return;
  assertEquals(ver.version, "v1");
  assertEquals(ver.origem, "padrao");
});

Deno.test("publicar o v2 não muda quem não pediu v2", () => {
  const antes = resolveContractVersion(pedido(), SO_V1);
  const depois = resolveContractVersion(pedido(), POLITICA);
  assert(!(antes instanceof Response) && !(depois instanceof Response));
  if (antes instanceof Response || depois instanceof Response) return;
  assertEquals(depois.version, antes.version, "o padrão não pode pular para a versão nova");
});

// --- Origem da versão ---------------------------------------------------------

Deno.test("versão vem do cabeçalho, da query e do caminho — nessa precedência", () => {
  const porHeader = resolveContractVersion(pedido({ header: "v2", query: "contract=v1" }), POLITICA);
  const porQuery = resolveContractVersion(pedido({ query: "contract=v2" }), POLITICA);
  const porQueryCurta = resolveContractVersion(pedido({ query: "v=2" }), POLITICA);
  const porPath = resolveContractVersion(pedido({ path: "/webhook-exemplo/v2" }), POLITICA);
  for (const [nome, ver, origem] of [
    ["header", porHeader, "header"],
    ["query", porQuery, "query"],
    ["query curta", porQueryCurta, "query"],
    ["path", porPath, "path"],
  ] as const) {
    assert(!(ver instanceof Response), `${nome} deveria resolver`);
    if (ver instanceof Response) continue;
    assertEquals(ver.version, "v2", nome);
    assertEquals(ver.origem, origem, nome);
  }
});

// --- Versão não suportada ------------------------------------------------------

Deno.test("versão não suportada devolve 400 com o envelope padrão", async () => {
  const res = resolveContractVersion(pedido({ header: "v9" }), POLITICA);
  assert(res instanceof Response, "v9 deve ser recusada");
  if (!(res instanceof Response)) return;
  assertEquals(res.status, 400);
  const body = await res.json() as ContractErrorBody;
  assertEquals(body.code, UNSUPPORTED_CONTRACT_VERSION);
  assertEquals(body.error, UNSUPPORTED_CONTRACT_VERSION);
  assertEquals(body.fields.length, 1);
  assertEquals(body.fields[0].field, "x-contract-version");
  assertEquals(body.fields[0].code, "invalid_enum");
  assert(body.message.includes("v1, v2"), `mensagem lista as aceitas: ${body.message}`);
});

Deno.test("versão com formato inválido também é recusada", async () => {
  const res = resolveContractVersion(pedido({ header: "latest" }), POLITICA);
  assert(res instanceof Response);
  if (!(res instanceof Response)) return;
  assertEquals(res.status, 400);
  const body = await res.json() as ContractErrorBody;
  assert(body.fields[0].message.includes("latest"), body.fields[0].message);
});

// --- Cabeçalhos de descontinuação -------------------------------------------------

Deno.test("v1 depreciado responde com Deprecation, Sunset e Warning", () => {
  const ver = resolveContractVersion(pedido({ header: "v1" }), POLITICA);
  assert(!(ver instanceof Response));
  if (ver instanceof Response) return;
  assertEquals(ver.headers["Deprecation"], "true");
  assertEquals(ver.headers["X-Contract-Successor"], "v2");
  assert(ver.headers["Sunset"].includes("30 Jun 2027"), ver.headers["Sunset"]);
  assert(ver.headers["Warning"].includes("2027-06-30"), ver.headers["Warning"]);
});

Deno.test("v2 corrente não carrega aviso de descontinuação", () => {
  const ver = resolveContractVersion(pedido({ header: "v2" }), POLITICA);
  assert(!(ver instanceof Response));
  if (ver instanceof Response) return;
  assertEquals(ver.headers["Deprecation"], undefined);
  assertEquals(ver.headers["X-Contract-Version"], "v2");
});

Deno.test("sunset com data inválida não derruba os demais cabeçalhos", () => {
  const h = deprecationHeaders("v1", { sunset: "data-ruim", substituta: "v2" });
  assertEquals(h["Deprecation"], "true");
  assertEquals(h["Sunset"], undefined);
});

Deno.test("withVersionHeaders preserva corpo e status da resposta", async () => {
  const ver = resolveContractVersion(pedido({ header: "v1" }), POLITICA);
  assert(!(ver instanceof Response));
  if (ver instanceof Response) return;
  const original = new Response(JSON.stringify({ ok: true }), {
    status: 202,
    headers: { "Content-Type": "application/json" },
  });
  const final = withVersionHeaders(original, ver);
  assertEquals(final.status, 202);
  assertEquals(final.headers.get("Content-Type"), "application/json");
  assertEquals(final.headers.get("Deprecation"), "true");
  assertEquals(await final.json(), { ok: true });
});
