/**
 * Edge-case tests for fetchWithTimeout — ensures deadlines abort the request.
 * Uses a local Deno.serve that intentionally stalls.
 * Run with: deno test --allow-net supabase/functions/_shared/fetch-utils_test.ts
 */
import { assert, assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { fetchWithTimeout, AI_CHAT_URL, DEFAULT_AI_MODEL, aiModel, applyAiAuth, routeToAi, detectFunctionName, fetchAI, withRetry } from "./fetch-utils.ts";

Deno.test("fetchWithTimeout: aborts with TimeoutError when deadline elapses", async () => {
  const ac = new AbortController();
  const server = Deno.serve(
    { port: 0, signal: ac.signal, onListen: () => {} },
    () => new Promise<Response>(() => {}),
  );
  const addr = server.addr as Deno.NetAddr;
  const url = `http://127.0.0.1:${addr.port}/stall`;

  await assertRejects(() => fetchWithTimeout(url, {}, 50), Error);

  ac.abort();
  await server.finished.catch(() => {});
});

Deno.test("fetchWithTimeout: succeeds when server responds under deadline", async () => {
  const ac = new AbortController();
  const server = Deno.serve(
    { port: 0, signal: ac.signal, onListen: () => {} },
    () => new Response("ok"),
  );
  const addr = server.addr as Deno.NetAddr;
  const res = await fetchWithTimeout(`http://127.0.0.1:${addr.port}/`, {}, 2000);
  const body = await res.text();
  assert(body === "ok");
  ac.abort();
  await server.finished.catch(() => {});
});

Deno.test("roteamento de IA: o endereco antigo do gateway vai para o DeepSeek", () => {
  const body = JSON.stringify({ model: "google/gemini-3-flash-preview", messages: [] });
  const [url, init] = routeToAi("https://ai.gateway.lovable.dev/v1/chat/completions", { body });
  assertEquals(url, AI_CHAT_URL);
  assertEquals(JSON.parse(init.body as string).model, DEFAULT_AI_MODEL);
  assertEquals(JSON.parse(init.body as string).thinking, { type: "disabled" });
});

Deno.test("modelo padrao nao usa modelo retirado do catalogo", () => {
  // `google/gemini-2.5-flash` saiu do ar em nov/2026 e derrubou toda a IA do sistema.
  assert(!DEFAULT_AI_MODEL.includes("2.5-flash"));
  assertEquals(aiModel(), DEFAULT_AI_MODEL);
});

Deno.test("roteamento de IA: host divergente e demais campos do corpo sao preservados", () => {
  const body = JSON.stringify({ model: "x", messages: [{ role: "user", content: "oi" }], tool_choice: "auto" });
  const [url, init] = routeToAi("https://api.lovable.dev/v1/chat/completions", { body, method: "POST" });
  assertEquals(url, AI_CHAT_URL);
  assertEquals(init.method, "POST");
  const parsed = JSON.parse(init.body as string);
  assertEquals(parsed.messages.length, 1);
  assertEquals(parsed.tool_choice, "auto");
});

Deno.test("roteamento de IA: URL que nao e do gateway passa intacta", () => {
  const opts = { method: "POST", body: "{}" };
  const [url, init] = routeToAi("https://api.elevenlabs.io/v1/text-to-speech/x", opts);
  assertEquals(url, "https://api.elevenlabs.io/v1/text-to-speech/x");
  assertEquals(init, opts);
});

Deno.test("chave de IA: o Bearer legado e trocado pela chave do provedor", () => {
  const opts = {
    method: "POST",
    headers: { Authorization: "Bearer chave-legada", "Content-Type": "application/json" },
    body: "{}",
  };
  const out = applyAiAuth(opts, "chave-nova");
  const headers = new Headers(out.headers as HeadersInit);
  assertEquals(headers.get("authorization"), "Bearer chave-nova");
  assertEquals(headers.get("content-type"), "application/json");
});

Deno.test("chave de IA: Headers instanciado tambem e reescrito", () => {
  const headers = new Headers([["authorization", "Bearer legado"]]);
  const out = applyAiAuth({ headers }, "chave-nova");
  assertEquals(new Headers(out.headers as HeadersInit).get("authorization"), "Bearer chave-nova");
});

Deno.test("chave de IA: sem chave configurada nada e alterado", () => {
  const opts = { headers: { Authorization: "Bearer legado" } };
  assertEquals(applyAiAuth(opts, undefined), opts);
});

Deno.test("chave de IA: chamada sem Authorization nao ganha chave", () => {
  const opts = { headers: { "Content-Type": "application/json" } };
  assertEquals(applyAiAuth(opts, "chave-nova"), opts);
});

Deno.test("detectFunctionName: ignora o frame de _shared e devolve a edge chamadora", () => {
  const stack = [
    "Error",
    "    at detectFunctionName (file:///home/deno/functions/_shared/fetch-utils.ts:150:18)",
    "    at fetchAI (file:///home/deno/functions/_shared/fetch-utils.ts:60:24)",
    "    at handle (file:///home/deno/functions/ask-crm/index.ts:83:24)",
  ].join("\n");
  assertEquals(detectFunctionName(stack), "ask-crm");
});

Deno.test("detectFunctionName: caminho com barras invertidas tambem resolve a edge", () => {
  const stack = "at fetchAI (C:\\edge\\functions\\_shared\\fetch-utils.ts:60:24)\n at handler (C:\\edge\\functions\\visual-search\\index.ts:25:14)";
  assertEquals(detectFunctionName(stack), "visual-search");
});

Deno.test("detectFunctionName: so _shared no stack devolve unknown (nao inventa nome)", () => {
  const stack = "at fetchAI (file:///home/deno/functions/_shared/fetch-utils.ts:60:24)";
  assertEquals(detectFunctionName(stack), "unknown");
});

Deno.test("detectFunctionName: stack vazio devolve unknown", () => {
  assertEquals(detectFunctionName(""), "unknown");
});

const OPTS_STUB = { sanitizeOps: false, sanitizeResources: false };

function jwtTeste(payload: Record<string, unknown>): string {
  const enc = (o: unknown) =>
    btoa(JSON.stringify(o)).split("+").join("-").split("/").join("_").split("=").join("");
  return `${enc({ alg: "HS256" })}.${enc(payload)}.assinatura`;
}

async function esperar(cond: () => boolean, ms = 1500): Promise<void> {
  const fim = Date.now() + ms;
  while (!cond() && Date.now() < fim) await new Promise((r) => setTimeout(r, 10));
}

interface RegistroStub {
  rpc: Record<string, unknown>[];
  metrics: Record<string, unknown>[];
  provider: number;
}

async function comStubIa(
  rpc: (corpo: Record<string, unknown>) => Response,
  run: (base: string, registro: RegistroStub) => Promise<void>,
) {
  const registro: RegistroStub = { rpc: [], metrics: [], provider: 0 };
  const server = Deno.serve({ port: 0, hostname: "127.0.0.1", onListen() {} }, async (req) => {
    const url = new URL(req.url);
    if (url.pathname.endsWith("/rpc/check_ai_gateway_budget")) {
      const corpo = await req.json();
      registro.rpc.push(corpo);
      return rpc(corpo);
    }
    if (url.pathname.endsWith("/rest/v1/ai_gateway_metrics")) {
      registro.metrics.push(await req.json());
      return new Response(null, { status: 201 });
    }
    registro.provider++;
    await req.body?.cancel();
    return Response.json({ usage: { prompt_tokens: 3, completion_tokens: 4 } });
  });
  const urlAntes = Deno.env.get("SUPABASE_URL");
  const keyAntes = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_URL", `http://127.0.0.1:${server.addr.port}`);
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "chave-de-teste");
  try {
    await run(`http://127.0.0.1:${server.addr.port}`, registro);
  } finally {
    if (urlAntes === undefined) Deno.env.delete("SUPABASE_URL");
    else Deno.env.set("SUPABASE_URL", urlAntes);
    if (keyAntes === undefined) Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    else Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", keyAntes);
    await server.shutdown();
  }
}

Deno.test("fetchAI: teto por usuario/dia bloqueia com 429 sem chamar o provedor", OPTS_STUB, async () => {
  const uid = "33333333-3333-4333-8333-333333333333";
  await comStubIa(
    () =>
      Response.json([{
        allowed: false,
        used: 0,
        max_calls: null,
        window_minutes: null,
        user_used: 500,
        max_calls_per_user_day: 500,
        blocked_by: "user",
      }]),
    async (base, registro) => {
      const res = await fetchAI(`${base}/chat`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${jwtTeste({ sub: uid, role: "authenticated" })}`,
        },
        body: JSON.stringify({ model: "x", messages: [] }),
      }, { functionName: "ask-crm" });
      assertEquals(res.status, 429);
      const corpo = await res.json();
      assertEquals(corpo.error.code, "ai_budget_exceeded");
      assertEquals(registro.provider, 0);
      assertEquals(registro.rpc[0]._function_name, "ask-crm");
      assertEquals(registro.rpc[0]._user_id, uid);
      await esperar(() => registro.metrics.length > 0);
      assertEquals(registro.metrics[0].user_id, uid);
      assertEquals(registro.metrics[0].status, "rate_limited");
      assertEquals(registro.metrics[0].http_status, 429);
      assertEquals(registro.metrics[0].function_name, "ask-crm");
    },
  );
});

Deno.test("fetchAI: chamada liberada grava function_name e user_id na telemetria", OPTS_STUB, async () => {
  const uid = "44444444-4444-4444-8444-444444444444";
  await comStubIa(
    () =>
      Response.json([{
        allowed: true,
        used: 1,
        max_calls: 100,
        window_minutes: 60,
        user_used: 1,
        max_calls_per_user_day: 500,
        blocked_by: null,
      }]),
    async (base, registro) => {
      const res = await fetchAI(`${base}/chat`, {
        method: "POST",
        headers: { Authorization: `Bearer ${jwtTeste({ sub: uid, role: "authenticated" })}` },
        body: JSON.stringify({ model: "x" }),
      }, { functionName: "ask-crm" });
      assertEquals(res.status, 200);
      await res.json();
      assertEquals(registro.provider, 1);
      assertEquals(registro.rpc[0]._function_name, "ask-crm");
      assertEquals(registro.rpc[0]._user_id, uid);
      await esperar(() => registro.metrics.length > 0);
      assertEquals(registro.metrics[0].function_name, "ask-crm");
      assertEquals(registro.metrics[0].user_id, uid);
      assertEquals(registro.metrics[0].status, "success");
    },
  );
});

Deno.test("fetchAI: RPC antiga sem _user_id mantem a chamada e a telemetria", OPTS_STUB, async () => {
  const uid = "55555555-5555-4555-8555-555555555555";
  await comStubIa(
    (corpo) =>
      "_user_id" in corpo
        ? Response.json({ code: "PGRST202", message: "Could not find the function" }, { status: 404 })
        : Response.json([{ allowed: true, used: 0, max_calls: 10, window_minutes: 60 }]),
    async (base, registro) => {
      const res = await fetchAI(`${base}/chat`, {
        method: "POST",
        headers: { Authorization: `Bearer ${jwtTeste({ sub: uid, role: "authenticated" })}` },
      }, { functionName: "ask-crm" });
      assertEquals(res.status, 200);
      await res.json();
      assertEquals(registro.provider, 1);
      assertEquals(registro.rpc.length, 2);
      assertEquals("_user_id" in registro.rpc[1], false);
      await esperar(() => registro.metrics.length > 0);
      assertEquals(registro.metrics[0].user_id, uid);
    },
  );
});

function sequencia(...passos: Array<Response | Error>) {
  const registro = { chamadas: 0 };
  const chamar = () => {
    const passo = passos[Math.min(registro.chamadas++, passos.length - 1)];
    return passo instanceof Error ? Promise.reject(passo) : Promise.resolve(passo.clone());
  };
  return { registro, chamar };
}

Deno.test("withRetry: 5xx, 408, 429 e erro de rede sao repetidos ate dar certo", async () => {
  for (const falha of [500, 502, 503, 408, 429].map((status) => new Response("x", { status }))) {
    const { registro, chamar } = sequencia(falha, new Response("ok"));
    const res = await withRetry(chamar, { baseMs: 1 });
    assertEquals(await res.text(), "ok");
    assertEquals(registro.chamadas, 2);
  }
  const { registro, chamar } = sequencia(new TypeError("connection reset"), new Response("ok"));
  assertEquals(await (await withRetry(chamar, { baseMs: 1 })).text(), "ok");
  assertEquals(registro.chamadas, 2);
});

Deno.test("withRetry: sucesso e 4xx de cliente nao sao repetidos", async () => {
  for (const status of [200, 400, 401, 404, 422]) {
    const { registro, chamar } = sequencia(new Response("x", { status }));
    const res = await withRetry(chamar, { baseMs: 1 });
    await res.body?.cancel();
    assertEquals(res.status, status);
    assertEquals(registro.chamadas, 1);
  }
});

Deno.test("withRetry: esgotadas as tentativas devolve a ultima resposta ou o erro", async () => {
  const http = sequencia(new Response("indisponivel", { status: 503 }));
  const res = await withRetry(http.chamar, { baseMs: 1 });
  assertEquals([res.status, await res.text(), http.registro.chamadas], [503, "indisponivel", 3]);

  const rede = sequencia(new TypeError("dns"));
  await assertRejects(() => withRetry(rede.chamar, { baseMs: 1 }), TypeError);
  assertEquals(rede.registro.chamadas, 3);
});

Deno.test("withRetry: timeout nao e repetido", async () => {
  const { registro, chamar } = sequencia(new DOMException("prazo", "TimeoutError"));
  await assertRejects(() => withRetry(chamar, { baseMs: 1 }), DOMException);
  assertEquals(registro.chamadas, 1);
});

Deno.test("withRetry: Retry-After e respeitado e, acima do teto, nao ha nova tentativa", async () => {
  const curto = sequencia(new Response("x", { status: 429, headers: { "Retry-After": "1" } }), new Response("ok"));
  const inicio = performance.now();
  await (await withRetry(curto.chamar, { baseMs: 1 })).text();
  // performance.now() e monotonico: nao anda para tras com ajuste de relogio, ao contrario de Date.now().
  assert(performance.now() - inicio >= 900, "esperou o Retry-After");
  assertEquals(curto.registro.chamadas, 2);

  for (const valor of ["3600", new Date(Date.now() + 3_600_000).toUTCString()]) {
    const longo = sequencia(new Response("x", { status: 429, headers: { "Retry-After": valor } }));
    const res = await withRetry(longo.chamar, { baseMs: 1 });
    await res.body?.cancel();
    assertEquals([res.status, longo.registro.chamadas], [429, 1]);
  }
});
