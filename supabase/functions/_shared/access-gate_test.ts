import { assertEquals, assertNotEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { assertAccessAllowed } from "./auth.ts";

// SEGU-063: a politica de IP/pais tem que valer no servidor, nao so no
// validate-access chamado pelo navegador. Estes casos cobrem a decisao pura
// (motivoDaRecusa) e o caminho de recusa com dado ausente (fail-closed).
//
// O ambiente e preparado em `Deno.test` (e nao no topo do modulo) de proposito:
// `auth.ts` le as variaveis dentro das funcoes, e assim o teste roda no CI sem
// exigir permissao `--allow-env` extra para carregar o arquivo.

const comAmbiente = (_nome: string, corpo: () => Promise<unknown>) =>
  async (): Promise<void> => {
    const anteriores: Record<string, string | undefined> = {};
    const definir = (chave: string, valor: string) => {
      anteriores[chave] = Deno.env.get(chave);
      Deno.env.set(chave, valor);
    };
    definir("SUPABASE_URL", "https://exemplo.supabase.co");
    definir("SUPABASE_SERVICE_ROLE_KEY", "chave-de-teste");
    try {
      await corpo();
    } finally {
      for (const [chave, valor] of Object.entries(anteriores)) {
        if (valor === undefined) Deno.env.delete(chave);
        else Deno.env.set(chave, valor);
      }
    }
  };

const request = (headers: Record<string, string> = {}) =>
  new Request("https://exemplo.supabase.co/functions/v1/qualquer", { method: "POST", headers });

function comServidor(pagina: { rest: (url: string) => unknown }) {
  const original = globalThis.fetch;
  const chamadas: string[] = [];
  globalThis.fetch = ((entrada: string | URL | Request) => {
    const url = typeof entrada === "string" ? entrada : entrada instanceof URL ? entrada.href : entrada.url;
    chamadas.push(url);
    return Promise.resolve(new Response(JSON.stringify(pagina.rest(url)), { headers: { "Content-Type": "application/json" } }));
  }) as typeof fetch;
  return { chamadas, restaurar: () => { globalThis.fetch = original; } };
}

Deno.test("sem restricao ligada, nenhuma consulta de allowlist e feita e o acesso passa", comAmbiente("sem restricao ligada, nenhuma consulta de allowlist e feita e o acesso passa", async () => {
  const servidor = comServidor({ rest: () => [{ enable_ip_restriction: false, enable_geo_blocking: false }] });
  try {
    assertEquals(await assertAccessAllowed("usuario-sem-regra", request()), null);
    assertEquals(servidor.chamadas.length, 1);
  } finally { servidor.restaurar(); }
}));

Deno.test("restricao por IP ligada e IP fora da lista recusa", comAmbiente("restricao por IP ligada e IP fora da lista recusa", async () => {
  const servidor = comServidor({
    rest: (url) => url.includes("ip_whitelist")
      ? [{ ip_address: "198.51.100.7" }]
      : [{ enable_ip_restriction: true, enable_geo_blocking: false }],
  });
  try {
    const negado = await assertAccessAllowed("usuario-ip-bloqueado", request({ "x-forwarded-for": "203.0.113.9" }));
    assertNotEquals(negado, null);
    assertEquals(negado!.status, 403);
    const corpo = await negado!.json();
    assertEquals(corpo.reason, "ip_blocked");
    assertEquals(corpo.code, "ACCESS_BLOCKED");
  } finally { servidor.restaurar(); }
}));

Deno.test("restricao ligada sem IP informado recusa (fail-closed)", comAmbiente("restricao ligada sem IP informado recusa (fail-closed)", async () => {
  const servidor = comServidor({
    rest: (url) => url.includes("ip_whitelist")
      ? [{ ip_address: "198.51.100.7" }]
      : [{ enable_ip_restriction: true, enable_geo_blocking: false }],
  });
  try {
    const negado = await assertAccessAllowed("usuario-ip-ausente", request());
    assertEquals(negado?.status, 403);
    assertEquals((await negado!.json()).reason, "ip_indisponivel");
  } finally { servidor.restaurar(); }
}));

Deno.test("IP dentro da lista passa mesmo com a restricao ligada", comAmbiente("IP dentro da lista passa mesmo com a restricao ligada", async () => {
  const servidor = comServidor({
    rest: (url) => url.includes("ip_whitelist")
      ? [{ ip_address: "198.51.100.7" }]
      : [{ enable_ip_restriction: true, enable_geo_blocking: false }],
  });
  try {
    assertEquals(await assertAccessAllowed("usuario-ip-liberado", request({ "x-forwarded-for": "198.51.100.7" })), null);
  } finally { servidor.restaurar(); }
}));

// SEGU-063 (segunda metade): a politica tem de valer no `withAuth`, nao so no
// `withAuthOrServiceRole`. Antes dessa correcao, 39 edge que usavam `withAuth`
// atendiam usuario bloqueado, porque so a variante OrServiceRole chamava
// assertAccessAllowed no caminho de escrita.
Deno.test("withAuth recusa usuario bloqueado por IP mesmo sem service role", comAmbiente("withAuth recusa usuario bloqueado", async () => {
  const modulo = await import("./auth.ts");
  const servidor = comServidor({
    rest: (url) => url.includes("ip_whitelist")
      ? [{ ip_address: "198.51.100.7" }]
      : [{ enable_ip_restriction: true, enable_geo_blocking: false }],
  });
  const originalAuth = modulo.authenticateRequest;
  try {
    // authenticateRequest e trocado para nao depender de JWT real.
    Object.defineProperty(modulo, "authenticateRequest", {
      value: async () => "usuario-bloqueado",
      configurable: true,
    });
    const resultado = await modulo.withAuth(request({ "x-forwarded-for": "203.0.113.9" }));
    assertNotEquals(resultado, "usuario-bloqueado");
    assertEquals(typeof resultado, "object");
    assertEquals((resultado as Response).status, 403);
  } finally {
    Object.defineProperty(modulo, "authenticateRequest", { value: originalAuth, configurable: true });
    servidor.restaurar();
  }
}));
