import { assert, assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";

const userId = "11111111-1111-4111-8111-111111111111";
const otherUserId = "44444444-4444-4444-8444-444444444444";
const ownedId = "22222222-2222-4222-8222-222222222222";
const foreignId = "33333333-3333-4333-8333-333333333333";

Deno.test("não testa conexões alheias, não grava sem dono e registra erros com o usuário autenticado", async () => {
  const reads: string[] = [];
  const writes: Array<{ path: string; query: string; body: Record<string, unknown>; authorization: string | null }> = [];
  let outsideRequests = 0;
  const rateLimit = { deny: false };
  let rejectAudit = false;
  let delayAudit = false;
  let finishAudit = () => {};
  const fakeApi = Deno.serve({ hostname: "127.0.0.1", port: 0, onListen: () => {} }, async (request) => {
    const url = new URL(request.url);
    if (url.pathname === "/auth/v1/user") {
      const id = request.headers.get("Authorization") === "Bearer sessao-outro" ? otherUserId : userId;
      return Response.json({ id, aud: "authenticated", role: "authenticated" });
    }
    // Rate limit no banco (limiter.checkAsync -> RPC rate_limit_hit). Conta como
    // infra do proprio Supabase, nao como destino externo: o teste mede SSRF.
    if (url.pathname === "/rest/v1/rpc/rate_limit_hit") {
      if (rateLimit.deny) {
        return Response.json([{ hits: 999, allowed: false, retry_after_seconds: 30 }]);
      }
      return Response.json([{ hits: 1, allowed: true, retry_after_seconds: 0 }]);
    }
    if (url.pathname === "/rest/v1/connection_configs" && request.method === "GET") {
      reads.push(url.search);
      const found = url.searchParams.get("created_by") === `eq.${userId}`
        && url.searchParams.get("id") === `eq.${ownedId}`;
      return Response.json(found ? [{ id: ownedId }] : []);
    }
    // Infra do proprio Supabase (withAuth consulta a politica de acesso antes de
    // autorizar), nao destino externo: sem esta rota o GET caia no contador de SSRF.
    if (url.pathname === "/rest/v1/access_security_settings" && request.method === "GET") {
      return Response.json([]);
    }
    if (url.pathname.startsWith("/rest/v1/") && ["PATCH", "POST"].includes(request.method)) {
      const body = await request.json();
      if (delayAudit && url.pathname.endsWith("connection_test_logs")) {
        await new Promise<void>(resolve => { finishAudit = resolve; });
      }
      await new Promise((resolve) => setTimeout(resolve, 25));
      writes.push({ path: url.pathname, query: url.search, body, authorization: request.headers.get("Authorization") });
      if (rejectAudit && url.pathname.endsWith("connection_test_logs")) {
        return Response.json({ code: "PGRST", message: "auditoria indisponível" }, { status: 503 });
      }
      return new Response(null, { status: 204 });
    }
    // OPTIONS na raiz: o laco de readiness abaixo sonda http://127.0.0.1:8000/ antes do
    // handler subir e, enquanto ele nao escuta, quem atende e este fake. Nao e o destino
    // externo — contar aqui tornava o teste um flake conforme a velocidade do runner.
    if (url.pathname === "/" && request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: { "Access-Control-Allow-Origin": "*" } });
    }
    outsideRequests++;
    return new Response("Destino externo não deve ser acessado", { status: 500 });
  });
  const child = new Deno.Command(Deno.execPath(), {
    args: ["run", "--node-modules-dir=none", "--allow-net", "--allow-env", "supabase/functions/connection-tester/index.ts"],
    env: {
      HOME: Deno.env.get("HOME")!,
      SUPABASE_URL: `http://127.0.0.1:${fakeApi.addr.port}`,
      SUPABASE_ANON_KEY: "anon-teste",
      SUPABASE_SERVICE_ROLE_KEY: "servico-teste",
    },
    clearEnv: true,
    stdout: "piped",
    stderr: "piped",
  }).spawn();
  try {
    let ready = false;
    for (let attempt = 0; attempt < 100; attempt++) {
      try {
        const response = await fetch("http://127.0.0.1:8000/", { method: "OPTIONS" });
        ready = response.ok;
        if (ready) break;
      } catch { /* Inicialização do subprocesso. */ }
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    assert(ready, "Handler não iniciou");

    const submit = (connectionId?: string, token = "sessao-teste", signal?: AbortSignal) =>
      fetch("http://127.0.0.1:8000/", {
        method: "POST",
        signal,
        headers: { "Content-Type": "application/json", ...(token ? { Authorization: `Bearer ${token}` } : {}) },
        body: JSON.stringify({ connection_type: "custom", connection_id: connectionId, config: { url: `http://127.0.0.1:${fakeApi.addr.port}/outside` } }),
      });

    assertEquals((await submit(ownedId, "")).status, 401);
    assertEquals(reads.length, 0);
    assertEquals((await submit(foreignId)).status, 404);
    assertEquals((await submit(ownedId, "sessao-outro")).status, 404);
    assertEquals(writes.length, 0);
    assertEquals(outsideRequests, 0);

    // Negative control: com a RPC negando, o handler precisa cortar em 429 sem
    // tocar em nada externo (prova que o ramo do banco esta realmente ativo).
    rateLimit.deny = true;
    assertEquals((await submit(ownedId)).status, 429);
    rateLimit.deny = false;
    assertEquals(outsideRequests, 0);

    const ownerResponse = await submit(ownedId);
    assertEquals(ownerResponse.status, 200);
    const ownerBody = await ownerResponse.json();
    assertEquals(ownerBody.success, false);
    assert(ownerBody.error.includes("Destino de URL bloqueado"));
    assertEquals(reads.length, 3);
    assertEquals(writes.length, 2);
    assert(writes.some((write) => write.path.endsWith("connection_test_logs") && write.body.tested_by === userId));
    assert(writes.some((write) => write.path.endsWith("connection_configs") && write.body.last_test_status === "error" && write.query.includes(`created_by=eq.${userId}`)));
    assert(writes.every((write) => write.authorization === (write.path.endsWith("connection_test_logs") ? "Bearer servico-teste" : "Bearer sessao-teste")));
    assertEquals(outsideRequests, 0);

    const insecureResponse = await fetch("http://127.0.0.1:8000/", {
      method: "POST",
      headers: { "Content-Type": "application/json", Authorization: "Bearer sessao-teste" },
      body: JSON.stringify({
        connection_type: "supabase_external",
        connection_id: ownedId,
        config: { url: `http://127.0.0.1:${fakeApi.addr.port}/outside`, anon_key: "chave-teste" },
      }),
    });
    assertEquals(insecureResponse.status, 200);
    const insecureBody = await insecureResponse.json();
    assertEquals(insecureBody.success, false);
    assert(insecureBody.error.includes("HTTPS"));
    assertEquals(outsideRequests, 0);
    assertEquals(writes.length, 4);

    rejectAudit = true;
    const response = await submit(ownedId);
    assertEquals(response.status, 200);
    assertEquals((await response.json()).success, false);
    assertEquals(writes.length, 6);
    assertEquals(outsideRequests, 0);

    delayAudit = true;
    const delayedResponse = await submit(ownedId, "sessao-teste", AbortSignal.timeout(7_000));
    assertEquals(delayedResponse.status, 200);
    assertEquals((await delayedResponse.json()).success, false);
    assertEquals(outsideRequests, 0);
  } finally {
    finishAudit();
    child.kill("SIGTERM");
    await child.output();
    await fakeApi.shutdown();
  }
});
