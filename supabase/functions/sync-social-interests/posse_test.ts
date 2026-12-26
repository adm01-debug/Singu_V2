/**
 * A edge roda com service_role (ignora RLS) e recebia contactId/queueId do corpo
 * sem conferir posse: qualquer usuario logado lia e sobrescrevia dado alheio.
 * A conferencia agora e uma leitura com o JWT do chamador — quem diz se o contato
 * aparece e a RLS, que tambem libera carteira, gestor e admin.
 *
 * Os casos "detector:" ao fim cobrem o mesmo contrato no social-events-detector.
 *
 * Roda com:
 *   deno test --allow-net --allow-env --allow-run --allow-read \
 *     supabase/functions/sync-social-interests/posse_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const CONTATO = "33333333-3333-4333-8333-333333333333";
const FILA = "44444444-4444-4444-8444-444444444444";
const OUTRO_CONTATO = "55555555-5555-4555-8555-555555555555";
const DONO_DA_EMPRESA = "22222222-2222-4222-8222-222222222222";

/** A conferencia usa a chave anon; o resto do handler usa service_role. */
function leituraDoChamador(req: Request): boolean {
  return req.headers.get("apikey") === "anon-teste";
}

Deno.test("RLS nao devolve o contato: recusa com 403 e nao mexe na fila", async () => {
  const escritas: string[] = [];
  const conferencias: string[] = [];
  await withHandler("sync-social-interests", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") {
      escritas.push(`${req.method} ${url.pathname}`);
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/rest/v1/contacts") {
      conferencias.push(req.headers.get("apikey") ?? "");
      if (leituraDoChamador(req)) return Response.json([]);
    }
    if (url.pathname === "/rest/v1/social_sync_queue") return Response.json([{ contact_id: CONTATO }]);
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ contactId: CONTATO, queueId: FILA }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 403);
    assertEquals(corpo.error, "Contato ou fila de outro usuario");
    assertEquals(escritas, []);
    // A conferencia tem de passar pela RLS: so a chave anon e usada aqui.
    assertEquals(conferencias, ["anon-teste"]);
  });
});

Deno.test("contato visivel pela RLS (carteira) segue o fluxo mesmo sem ser o dono", async () => {
  const escritas: string[] = [];
  await withHandler("sync-social-interests", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") {
      escritas.push(`${req.method} ${url.pathname}`);
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/rest/v1/contacts") {
      return leituraDoChamador(req)
        ? Response.json([{ id: CONTATO }])
        : Response.json([{ id: CONTATO, user_id: DONO_DA_EMPRESA }]);
    }
    if (url.pathname === "/rest/v1/social_sync_queue") return Response.json([{ contact_id: CONTATO }]);
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ contactId: CONTATO, queueId: FILA }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 200);
    assertEquals(corpo.success, true);
    assertEquals(escritas.includes("PATCH /rest/v1/social_sync_queue"), true);
  });
});

Deno.test("recusa a fila que aponta para outro contato", async () => {
  const escritas: string[] = [];
  await withHandler("sync-social-interests", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") {
      escritas.push(`${req.method} ${url.pathname}`);
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/rest/v1/contacts") return Response.json([{ id: CONTATO }]);
    if (url.pathname === "/rest/v1/social_sync_queue") return Response.json([{ contact_id: OUTRO_CONTATO }]);
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ contactId: CONTATO, queueId: FILA }, { Authorization: "Bearer sessao" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 403);
    assertEquals(corpo.error, "Contato ou fila de outro usuario");
    assertEquals(escritas, []);
  });
});

// A15: social-events-detector usa o mesmo tipo de conferencia. O lote global (service_role,
// credito do Firecrawl) e do agendador e do admin; usuario comum so o contato que a RLS mostra.
function detector(leituras: string[], opcoes: { admin?: boolean; visivel?: boolean } = {}) {
  return (req: Request) => {
    const url = new URL(req.url);
    if (url.pathname === "/rest/v1/access_security_settings") return Response.json([]);
    if (url.pathname === "/rest/v1/rpc/has_role_interno") return Response.json(opcoes.admin === true);
    leituras.push(`${url.pathname}${url.search}`);
    if (url.pathname === "/rest/v1/contacts") {
      return Response.json(leituraDoChamador(req) && opcoes.visivel ? [{ id: CONTATO }] : []);
    }
    return Response.json([]);
  };
}

const comFirecrawl = () => ({ FIRECRAWL_API_KEY: "firecrawl-teste" });
const agenda = (leituras: string[]) => leituras.filter((l) => l.includes("social_scraping_schedule"));

Deno.test("detector: usuario comum sem contactId recebe 400 e nao le a agenda", async () => {
  const leituras: string[] = [];
  await withHandler("social-events-detector", detector(leituras), async (submit) => {
    const resposta = await submit({}, { Authorization: "Bearer sessao" });
    await resposta.body?.cancel();
    assertEquals(resposta.status, 400);
    assertEquals(leituras, []);
  }, false, comFirecrawl);
});

Deno.test("detector: contato que a RLS nao mostra recebe 403 e nao le a agenda", async () => {
  const leituras: string[] = [];
  await withHandler("social-events-detector", detector(leituras), async (submit) => {
    const resposta = await submit({ contactId: CONTATO }, { Authorization: "Bearer sessao" });
    await resposta.body?.cancel();
    assertEquals(resposta.status, 403);
    assertEquals(agenda(leituras), []);
  }, false, comFirecrawl);
});

Deno.test("detector: usuario comum com contato visivel processa so a agenda dele", async () => {
  const leituras: string[] = [];
  await withHandler("social-events-detector", detector(leituras, { visivel: true }), async (submit) => {
    const resposta = await submit({ contactId: CONTATO }, { Authorization: "Bearer sessao" });
    assertEquals(resposta.status, 200);
    assertEquals((await resposta.json()).processed, 0);
    assertEquals(agenda(leituras).length, 1);
    assertEquals(new URL(`http://x${agenda(leituras)[0]}`).searchParams.get("contact_id"), `eq.${CONTATO}`);
  }, false, comFirecrawl);
});

Deno.test("detector: agendador e admin seguem no lote global", async () => {
  for (const headers of [{ "x-cron-secret": "cron-teste" }, { Authorization: "Bearer sessao" }] as Record<string, string>[]) {
    const leituras: string[] = [];
    await withHandler("social-events-detector", detector(leituras, { admin: true }), async (submit) => {
      const resposta = await submit({}, headers);
      await resposta.body?.cancel();
      assertEquals(resposta.status, 200);
      assertEquals(agenda(leituras).length, 1);
      assertEquals(new URL(`http://x${agenda(leituras)[0]}`).searchParams.has("contact_id"), false);
    }, false, comFirecrawl);
  }
});
