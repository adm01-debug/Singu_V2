import { assertEquals, assertNotEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { assertAccessAllowed, requireCronSecretOrAuth, withAuth } from "./auth.ts";
import { withHandler } from "./edge-test-harness.ts";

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
    definir("SUPABASE_ANON_KEY", "anon-de-teste");
    definir("CRON_SECRET", "cron-de-teste");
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

/** Sessao valida do usuario `id`, com restricao por IP e a lista informada. */
const contaRestrita = (id: string, lista: string[]) => (url: string) => {
  if (url.includes("/auth/v1/user")) return { id, aud: "authenticated", role: "authenticated" };
  if (url.includes("ip_whitelist")) return lista.map((ip_address) => ({ ip_address }));
  return [{ enable_ip_restriction: true, enable_geo_blocking: false }];
};

const comSessao = (ip: string) => request({ Authorization: "Bearer sessao", "x-forwarded-for": ip });

Deno.test("withAuth recusa com 403 fora da lista e devolve o usuario dentro dela", comAmbiente("withAuth", async () => {
  const servidor = comServidor({ rest: contaRestrita("usuario-with-auth", ["198.51.100.7"]) });
  try {
    const negado = await withAuth(comSessao("203.0.113.9"));
    if (typeof negado === "string") throw new Error("withAuth deixou passar IP bloqueado");
    assertEquals(negado.status, 403);
    assertEquals((await negado.json()).code, "ACCESS_BLOCKED");
    assertEquals(await withAuth(comSessao("198.51.100.7")), "usuario-with-auth");
  } finally { servidor.restaurar(); }
}));

Deno.test("requireCronSecretOrAuth repassa o 403 ao JWT e nao aplica a politica ao cron", comAmbiente("cron ou jwt", async () => {
  const servidor = comServidor({ rest: contaRestrita("usuario-cron-ou-jwt", ["198.51.100.7"]) });
  try {
    const negado = await requireCronSecretOrAuth(comSessao("203.0.113.9"));
    if (!(negado instanceof Response)) throw new Error("JWT fora da lista passou");
    assertEquals(negado.status, 403);
    await negado.body?.cancel();
    const antes = servidor.chamadas.length;
    assertEquals(await requireCronSecretOrAuth(request({ "x-cron-secret": "cron-de-teste" })), { ok: true });
    assertEquals(servidor.chamadas.length, antes);
  } finally { servidor.restaurar(); }
}));

Deno.test("IPv6 liberado passa mesmo chegando em minusculas", comAmbiente("ipv6", async () => {
  const servidor = comServidor({ rest: contaRestrita("usuario-ipv6", ["2001:db8::abcd"]) });
  try {
    assertEquals(await assertAccessAllowed("usuario-ipv6", request({ "x-forwarded-for": "2001:db8::abcd" })), null);
  } finally { servidor.restaurar(); }
}));

Deno.test("validate-access devolve o veredito (200) em vez de 403, para o navegador encerrar a sessao", async () => {
  await withHandler("validate-access", (req) => {
    const caminho = new URL(req.url).pathname;
    if (caminho === "/rest/v1/ip_whitelist") return Response.json([{ ip_address: "198.51.100.7" }]);
    if (caminho === "/rest/v1/access_security_settings") {
      const linha = { enable_ip_restriction: true, enable_geo_blocking: false };
      return Response.json(req.headers.get("accept")?.includes("object") ? linha : [linha]);
    }
    return Response.json([], { status: req.method === "GET" ? 200 : 201 });
  }, async (submit) => {
    const resposta = await submit({}, { Authorization: "Bearer sessao", "x-forwarded-for": "203.0.113.9" });
    assertEquals(resposta.status, 200);
    const corpo = await resposta.json();
    assertEquals([corpo.allowed, corpo.reason], [false, "ip_blocked"]);
  });
});

Deno.test("pais vem do cf-ipcountry e IP forjado no X-Forwarded-For nao libera", comAmbiente("cloudflare", async () => {
  const servidor = comServidor({
    rest: (url) => {
      if (url.includes("ip_whitelist")) return [{ ip_address: "198.51.100.7" }];
      if (url.includes("geo_allowed_countries")) return [{ country_code: "BR" }];
      return [{ enable_ip_restriction: true, enable_geo_blocking: true }];
    },
  });
  try {
    const daCloudflare = { "cf-ipcountry": "BR", "cf-connecting-ip": "198.51.100.7" };
    assertEquals(await assertAccessAllowed("usuario-cloudflare", request(daCloudflare)), null);
    const forjado = await assertAccessAllowed("usuario-cloudflare", request({
      "cf-ipcountry": "BR",
      "cf-connecting-ip": "203.0.113.9",
      "x-forwarded-for": "198.51.100.7, 203.0.113.9",
    }));
    assertEquals(forjado?.status, 403);
    await forjado?.body?.cancel();
  } finally { servidor.restaurar(); }
}));
