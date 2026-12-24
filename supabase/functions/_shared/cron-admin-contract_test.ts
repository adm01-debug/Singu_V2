import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

const USUARIO = "77777777-7777-4777-8777-777777777777";

/** `sub` no token do chamador. A chave service_role nao e JWT de usuario: nao tem `sub`. */
function temSub(req: Request): boolean {
  const payload = (req.headers.get("authorization") ?? "").replace("Bearer ", "").split(".")[1];
  if (!payload) return false;
  try {
    return typeof (JSON.parse(atob(payload)) as { sub?: unknown }).sub === "string";
  } catch {
    return false;
  }
}

/**
 * As duas RPCs de papel respondem como o banco responde de verdade (migration
 * 20261204120000): `has_role` é SECURITY INVOKER e só fala sobre o dono do JWT — sem
 * claim `sub` (service_role) auth.uid() é NULL e ela devolve false para qualquer alvo;
 * `has_role_interno` é SECURITY DEFINER e responde sobre o alvo.
 */
function respostaDePapel(req: Request, pathname: string, administrador: boolean): Response | null {
  if (pathname === "/rest/v1/rpc/has_role") return Response.json(temSub(req) && administrador);
  if (pathname === "/rest/v1/rpc/has_role_interno") return Response.json(administrador);
  return null;
}

async function startHandler(
  name: string,
  handler: (req: Request) => Response | Promise<Response>,
) {
  const api = Deno.serve({ hostname: "127.0.0.1", port: 0, onListen: () => {} }, handler);
  const child = new Deno.Command(Deno.execPath(), {
    args: ["run", "--node-modules-dir=none", "--allow-net", "--allow-env",
      `supabase/functions/${name}/index.ts`],
    env: {
      HOME: Deno.env.get("HOME")!,
      SUPABASE_URL: `http://127.0.0.1:${api.addr.port}`,
      SUPABASE_ANON_KEY: "anon-teste",
      SUPABASE_SERVICE_ROLE_KEY: "servico-teste",
      CRON_SECRET: "cron-teste",
      ZAPP_MENSAGENS_URL: `http://127.0.0.1:${api.addr.port}`,
      ZAPP_MENSAGENS_SECRET: "segredo-do-zapp-para-teste",
    },
    clearEnv: true,
    stdout: "piped",
    stderr: "piped",
  }).spawn();
  const close = async () => {
    child.kill("SIGTERM");
    await child.output();
    await api.shutdown();
  };
  for (let attempt = 0; attempt < 100; attempt++) {
    try {
      const response = await fetch("http://127.0.0.1:8000/", { method: "OPTIONS" });
      if (response.ok) return close;
    } catch { /* Aguarda o handler isolado. */ }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
  await close();
  throw new Error("Handler não iniciou");
}

Deno.test("fila de validacao recusa JWT comum e aceita cron e admin", async () => {
  const caminhos: string[] = [];
  let administrador = true;
  const close = await startHandler("validation-queue-worker", (req) => {
    const url = new URL(req.url);
    caminhos.push(url.pathname);
    if (url.pathname === "/auth/v1/user") return Response.json({ id: USUARIO });
    const papel = respostaDePapel(req, url.pathname, administrador);
    if (papel) return papel;
    if (url.pathname === "/rest/v1/rpc/claim_validation_batch") return Response.json([]);
    return new Response(null, { status: 404 });
  });
  try {
    administrador = false;
    const comum = await fetch("http://127.0.0.1:8000/", { method: "POST", headers: { Authorization: "Bearer jwt-comum" } });
    assertEquals(comum.status, 403);
    assertEquals(caminhos.includes("/rest/v1/rpc/claim_validation_batch"), false);
    administrador = true;

    const semCredencial = await fetch("http://127.0.0.1:8000/", { method: "POST" });
    assertEquals(semCredencial.status, 401);

    const cron = await fetch("http://127.0.0.1:8000/", { method: "POST", headers: { "x-cron-secret": "cron-teste" } });
    assertEquals(cron.status, 200);
    assertEquals(await cron.json(), { processed: 0, message: "Fila vazia" });
  } finally {
    await close();
  }
});

Deno.test("smart-notify recusa JWT comum no lote e aceita cron", async () => {
  const caminhos: string[] = [];
  const administrador = false;
  const close = await startHandler("smart-notify", (req) => {
    const url = new URL(req.url);
    caminhos.push(url.pathname);
    if (url.pathname === "/auth/v1/user") return Response.json({ id: USUARIO });
    const papel = respostaDePapel(req, url.pathname, administrador);
    if (papel) return papel;
    return new Response("[]", { status: 200, headers: { "Content-Type": "application/json", "Content-Range": "0-0/0" } });
  });
  try {
    const comum = await fetch("http://127.0.0.1:8000/", { method: "POST", headers: { Authorization: "Bearer jwt-comum" } });
    assertEquals(comum.status, 403);

    const semCredencial = await fetch("http://127.0.0.1:8000/", { method: "POST" });
    assertEquals(semCredencial.status, 401);

    const cron = await fetch("http://127.0.0.1:8000/", { method: "POST", headers: { "x-cron-secret": "cron-teste" } });
    assertEquals(cron.status, 200);
    assert(caminhos.includes("/rest/v1/notification_logs"));
    assert(caminhos.includes("/rest/v1/profiles"));
  } finally {
    await close();
  }
});

Deno.test("smart-notify enfileira a notificacao do proprio usuario sem rodar o lote global", async () => {
  const inserts: Array<Record<string, unknown>> = [];
  let existente: { id: string; urgency: string; bundle_count: number } | null = null;
  let insercaoRecusada = false;
  let loteGlobal = false;
  const close = await startHandler("smart-notify", async (req) => {
    const url = new URL(req.url);
    if (url.pathname === "/rest/v1/profiles" || url.pathname === "/rest/v1/notification_logs") loteGlobal = true;
    if (url.pathname === "/auth/v1/user") return Response.json({ id: USUARIO });
    if (url.pathname === "/rest/v1/smart_notifications") {
      if (req.method === "GET") {
        return existente
          ? Response.json(existente)
          : new Response(null, { status: 200, headers: { "Content-Type": "application/json" } });
      }
      if (req.method === "POST") {
        inserts.push(await req.json() as Record<string, unknown>);
        if (insercaoRecusada) return Response.json({ message: "banco fora" }, { status: 500 });
        return Response.json([{ id: "99999999-9999-4999-8999-999999999999" }], { status: 201 });
      }
      if (req.method === "PATCH") return Response.json([{ id: existente?.id }]);
    }
    return new Response("[]", { status: 200, headers: { "Content-Type": "application/json", "Content-Range": "0-0/0" } });
  });
  const enviar = (corpo: Record<string, unknown>) => fetch("http://127.0.0.1:8000/", {
    method: "POST",
    headers: { Authorization: "Bearer jwt-comum", "Content-Type": "application/json" },
    body: JSON.stringify(corpo),
  });
  try {
    const semAuth = await fetch("http://127.0.0.1:8000/", {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ action: "enqueue", notification: { event_type: "manual", title: "Oi" } }),
    });
    assertEquals(semAuth.status, 401);

    const resposta = await enviar({ action: "enqueue", notification: { event_type: "manual", title: "Contato respondeu", urgency: "high" } });
    assertEquals(resposta.status, 200);
    assertEquals(await resposta.json(), { success: true, id: "99999999-9999-4999-8999-999999999999", stats: { notificationsSent: 0 } });
    assertEquals(inserts.length, 1);
    assertEquals(inserts[0].user_id, USUARIO);
    assertEquals(inserts[0].title, "Contato respondeu");
    assertEquals(inserts[0].urgency, "high");
    assertEquals(inserts[0].decided_channel, "in_app");

    existente = { id: "88888888-8888-4888-8888-888888888888", urgency: "normal", bundle_count: 2 };
    const agrupada = await enviar({ action: "enqueue", notification: { event_type: "manual", title: "Outro", urgency: "critical", bundle_key: "contato-1" } });
    assertEquals(agrupada.status, 200);
    assertEquals((await agrupada.json() as { id: string }).id, existente.id);
    assertEquals(inserts.length, 1);

    existente = null;
    insercaoRecusada = true;
    const falha = await enviar({ action: "enqueue", notification: { event_type: "manual", title: "Sem banco" } });
    assertEquals(falha.status, 500);

    assertEquals(loteGlobal, false);
  } finally {
    await close();
  }
});
