/**
 * Tests for timingSafeStringEqual (crypto.subtle HMAC-based implementation).
 *
 * Run with:
 *   deno test supabase/functions/_shared/auth_test.ts
 */
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { assertInstanceOf } from "https://deno.land/std@0.224.0/assert/assert_instance_of.ts";
import {
  isServiceRoleCaller,
  guardBody,
  jsonOk,
  jsonError,
  scopedCorsHeaders,
  timingSafeStringEqual,
  requireCronCaller,
  requireCronSecretOrAuth,
  requireInternalCaller,
  withAuthOrServiceRole,
} from "./auth.ts";

function restoreEnv(name: string, value: string | undefined): void {
  if (value === undefined) Deno.env.delete(name);
  else Deno.env.set(name, value);
}

// ─── Correctness tests ────────────────────────────────────────────────────────

Deno.test("timingSafeStringEqual: identical ASCII strings → true", async () => {
  assertEquals(await timingSafeStringEqual("hello", "hello"), true);
});

Deno.test("timingSafeStringEqual: different strings same byte-length → false", async () => {
  // "aaa" and "aab" share byte-length but differ in content
  assertEquals(await timingSafeStringEqual("aaa", "aab"), false);
});

Deno.test("timingSafeStringEqual: different strings different length → false", async () => {
  assertEquals(await timingSafeStringEqual("secret", "secret!"), false);
});

Deno.test("timingSafeStringEqual: both empty strings → true", async () => {
  assertEquals(await timingSafeStringEqual("", ""), true);
});

Deno.test("timingSafeStringEqual: one empty one non-empty → false", async () => {
  assertEquals(await timingSafeStringEqual("", "x"), false);
  assertEquals(await timingSafeStringEqual("x", ""), false);
});

Deno.test("timingSafeStringEqual: identical multi-byte Unicode strings → true", async () => {
  // Each emoji is 4 UTF-8 bytes
  const s = "🔐🔑✅";
  assertEquals(await timingSafeStringEqual(s, s), true);
});

Deno.test("timingSafeStringEqual: different multi-byte Unicode strings → false", async () => {
  // Different emoji, same UTF-8 byte length (4 bytes each × 3)
  assertEquals(await timingSafeStringEqual("🔐🔑✅", "🔓🔒❌"), false);
});

Deno.test("timingSafeStringEqual: string with trailing null bytes vs shorter string → false", async () => {
  // "\x00" is the NUL byte; "a\x00" must not equal "a"
  assertEquals(await timingSafeStringEqual("a\x00", "a"), false);
  assertEquals(await timingSafeStringEqual("a", "a\x00"), false);
});

Deno.test("timingSafeStringEqual: long realistic secret strings match → true", async () => {
  const secret = "sk_live_abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGH";
  const matchResult = await timingSafeStringEqual(secret, secret);
  assertEquals(matchResult, true);
  assertEquals(await timingSafeStringEqual(secret, secret), true);
});

Deno.test("timingSafeStringEqual: long realistic secret strings differ by one byte → false", async () => {
  const a = "sk_live_abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGH";
  const b = "sk_live_abcdefghijklmnopqrstuvwxyz0123456789ABCDEFGi"; // last char differs
  assertEquals(await timingSafeStringEqual(a, b), false);
});

Deno.test("timingSafeStringEqual: comparison is case-sensitive → false", async () => {
  assertEquals(await timingSafeStringEqual("Secret", "secret"), false);
  assertEquals(await timingSafeStringEqual("SECRET", "secret"), false);
});

Deno.test("timingSafeStringEqual: whitespace matters → false", async () => {
  assertEquals(await timingSafeStringEqual("secret ", "secret"), false);
  assertEquals(await timingSafeStringEqual(" secret", "secret"), false);
});

// ─── Idempotency / determinism ─────────────────────────────────────────────────

Deno.test("timingSafeStringEqual: multiple calls with same inputs are consistent", async () => {
  const a = "my-webhook-secret";
  const b = "my-webhook-secret";
  const results = await Promise.all(
    Array.from({ length: 10 }, () => timingSafeStringEqual(a, b)),
  );
  assertEquals(results.every((r) => r === true), true);
});

Deno.test("timingSafeStringEqual: multiple calls with different inputs are consistently false", async () => {
  const a = "my-webhook-secret";
  const b = "wrong-secret";
  const results = await Promise.all(
    Array.from({ length: 10 }, () => timingSafeStringEqual(a, b)),
  );
  assertEquals(results.every((r) => r === false), true);
});

// ─── Length-leak guard ─────────────────────────────────────────────────────────

Deno.test("timingSafeStringEqual: empty string vs single NUL byte → false", async () => {
  // Ensures padding zero-bytes in the longer buffer do not cause a match
  // when the shorter string is itself all zero-bytes.
  assertEquals(await timingSafeStringEqual("", "\x00"), false);
  assertEquals(await timingSafeStringEqual("\x00", ""), false);
});

Deno.test("timingSafeStringEqual: two NUL strings of different length → false", async () => {
  assertEquals(await timingSafeStringEqual("\x00", "\x00\x00"), false);
});

Deno.test("withAuthOrServiceRole: aceita somente o segredo service_role exato", async () => {
  const previous = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-role-test-key");
  try {
    const req = new Request("https://example.test", {
      method: "POST",
      headers: { Authorization: "Bearer service-role-test-key" },
    });
    const result = await withAuthOrServiceRole(req);
    assertEquals(typeof result, "string");
    assertEquals(isServiceRoleCaller(result as string), true);
  } finally {
    if (previous === undefined) Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    else Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", previous);
  }
});

Deno.test("withAuthOrServiceRole: rejeita JWT forjado com claim service_role", async () => {
  const previous = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-role-test-key");
  try {
    const payload = btoa(JSON.stringify({ role: "service_role" }))
      .replaceAll("+", "-")
      .replaceAll("/", "_")
      .replaceAll("=", "");
    const req = new Request("https://example.test", {
      method: "POST",
      headers: { Authorization: `Bearer e30.${payload}.assinatura-forjada` },
    });
    const result = await withAuthOrServiceRole(req);
    assertInstanceOf(result, Response);
    assertEquals(result.status, 401);
  } finally {
    if (previous === undefined) Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    else Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", previous);
  }
});

Deno.test('requireCronCaller aceita uma unica credencial de cron e recusa as demais', async () => {
  const valores: Record<string, string> = {};
  const original = Deno.env.get;
  // A CI libera leitura apenas de nomes fixos: simula as credenciais sem tocar no ambiente.
  Object.defineProperty(Deno.env, 'get', { configurable: true, value: (nome: string) => valores[nome] });
  try {
    const url = 'https://example.test';
    // Sem credencial alguma, a chamada de cron e recusada.
    let resposta = await requireCronCaller(new Request(url));
    assertInstanceOf(resposta, Response);
    assertEquals(resposta!.status, 401);
  
    valores.CRON_SECRET = 'segredo-cron';
    valores.SUPABASE_SERVICE_ROLE_KEY = 'chave-servico';
    // Qualquer uma das credenciais internas, sozinha, autoriza (EF-15).
    const aceitos: Record<string, string>[] = [
      { 'x-cron-secret': 'segredo-cron' },
      { 'x-cron-key': 'segredo-cron' },
      { 'x-internal-key': 'chave-servico' },
      { Authorization: 'Bearer chave-servico' },
    ];
    for (const headers of aceitos) {
      assertEquals(await requireCronCaller(new Request(url, { headers })), null);
    }
    const recusados: Record<string, string>[] = [
      { 'x-cron-secret': 'errado' },
      { 'x-cron-key': 'chave-servico' },
      { 'x-internal-key': 'segredo-cron' },
      { Authorization: 'Bearer errado' },
    ];
    for (const headers of recusados) {
      resposta = await requireCronCaller(new Request(url, { headers }));
      assertEquals(resposta?.status, 401);
    }
  } finally {
    Object.defineProperty(Deno.env, 'get', { configurable: true, value: original });
  }
});

Deno.test("requireCronSecretOrAuth: aceita x-cron-secret valido (execucao agendada)", async () => {
  const prev = Deno.env.get("CRON_SECRET");
  Deno.env.set("CRON_SECRET", "cron-secret-teste");
  try {
    const req = new Request("https://example.test/fn", {
      headers: { "x-cron-secret": "cron-secret-teste" },
    });
    const result = await requireCronSecretOrAuth(req);
    assertInstanceOf(result as object, Object);
    assertEquals("ok" in (result as Record<string, unknown>), true);
    assertEquals((result as { userId?: string }).userId, undefined);
  } finally {
    restoreEnv("CRON_SECRET", prev);
  }
});

Deno.test("requireCronSecretOrAuth: sem segredo e sem JWT responde 401", async () => {
  const prev = Deno.env.get("CRON_SECRET");
  const prevUrl = Deno.env.get("SUPABASE_URL");
  const prevAnon = Deno.env.get("SUPABASE_ANON_KEY");
  Deno.env.set("CRON_SECRET", "cron-secret-teste");
  Deno.env.set("SUPABASE_URL", "https://invalid.test");
  Deno.env.set("SUPABASE_ANON_KEY", "anon-key-for-test");
  try {
    const respostas = await Promise.all([
      requireCronSecretOrAuth(new Request("https://example.test/fn")),
      requireCronSecretOrAuth(
        new Request("https://example.test/fn", { headers: { "x-cron-secret": "errado" } }),
      ),
    ]);
    for (const result of respostas) {
      assertInstanceOf(result, Response);
      assertEquals((result as Response).status, 401);
      await (result as Response).body?.cancel();
    }
  } finally {
    restoreEnv("CRON_SECRET", prev);
    restoreEnv("SUPABASE_URL", prevUrl);
    restoreEnv("SUPABASE_ANON_KEY", prevAnon);
  }
});

Deno.test("requireCronSecretOrAuth: segredo errado com JWT forjado responde 401", async () => {
  const prev = Deno.env.get("CRON_SECRET");
  const prevUrl = Deno.env.get("SUPABASE_URL");
  const prevAnon = Deno.env.get("SUPABASE_ANON_KEY");
  const prevServiceRole = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("CRON_SECRET", "cron-secret-teste");
  Deno.env.set("SUPABASE_URL", "https://invalid.test");
  Deno.env.set("SUPABASE_ANON_KEY", "anon-key-for-test");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-role-for-test");
  try {
    const payload = btoa(JSON.stringify({ sub: "user-1", exp: 4102444800 }));
    const result = await requireCronSecretOrAuth(
      new Request("https://example.test/fn", {
        method: "POST",
        headers: {
          "x-cron-secret": "errado",
          Authorization: `Bearer e30.${payload}.assinatura-forjada`,
        },
      }),
    );
    assertInstanceOf(result, Response);
    assertEquals((result as Response).status, 401);
    await (result as Response).body?.cancel();
  } finally {
    restoreEnv("CRON_SECRET", prev);
    restoreEnv("SUPABASE_URL", prevUrl);
    restoreEnv("SUPABASE_ANON_KEY", prevAnon);
    restoreEnv("SUPABASE_SERVICE_ROLE_KEY", prevServiceRole);
  }
});

Deno.test("withAuthOrServiceRole: rejeita JWT expirado", async () => {
  const previousUrl = Deno.env.get("SUPABASE_URL");
  const previousAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const previousServiceRole = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  try {
    Deno.env.set("SUPABASE_URL", "https://invalid.test");
    Deno.env.set("SUPABASE_ANON_KEY", "anon-key-for-test");
    Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-role-for-test");
    const payload = btoa(JSON.stringify({ sub: "user-1", exp: 1 }));
    const request = new Request("https://example.test", {
      headers: { Authorization: `Bearer header.${payload}.signature` },
    });
    const result = await withAuthOrServiceRole(request);
    assertInstanceOf(result, Response);
    assertEquals(result.status, 401);
    await (result as Response).body?.cancel();
  } finally {
    restoreEnv("SUPABASE_URL", previousUrl);
    restoreEnv("SUPABASE_ANON_KEY", previousAnonKey);
    restoreEnv("SUPABASE_SERVICE_ROLE_KEY", previousServiceRole);
  }
});

Deno.test("scopedCorsHeaders: autoriza os headers assinados de webhook", () => {
  const headers = scopedCorsHeaders(new Request("https://example.test"));
  const allowedHeaders = headers["Access-Control-Allow-Headers"];

  // SEC-5: nenhum header da plataforma antiga entra no preflight.
  assertEquals(allowedHeaders.includes("x-lovable-timestamp"), false);
  assertEquals(allowedHeaders.includes("x-webhook-idempotency-key"), true);
  assertEquals(allowedHeaders.includes("x-lovable-signature"), false);
});

Deno.test("scopedCorsHeaders: permite o site canônico e seus previews, sem aceitar domínios alheios", () => {
  for (const origin of [
    "https://singu-v2.vercel.app",
    "https://singu-v2-git-fix-hermes-h761328-ux-navegacao-promo-brindes-2027.vercel.app",
    "https://singu-v2-75ystiviarfvmcg-vk-promo-brindes-2027.vercel.app",
    "http://localhost:8080",
  ]) {
    const headers = scopedCorsHeaders(new Request("https://example.test", { headers: { Origin: origin } }));
    assertEquals(headers["Access-Control-Allow-Origin"], origin);
  }

  for (const origin of [
    "http://127.0.0.1:8080",
    "https://singu-v2.vercel.app.evil.test",
    "https://outro-projeto-promo-brindes-2027.vercel.app",
    "https://singu-v2-git-hack-promo-brindes-2027.vercel.app.evil.test",
    "https://qualquer-coisa.lovable.app",
    "https://dialogue-diamond.lovable.app",
    "https://qualquer-coisa.lovableproject.com",
  ]) {
    const headers = scopedCorsHeaders(new Request("https://example.test", { headers: { Origin: origin } }));
    assertEquals(headers["Access-Control-Allow-Origin"], "https://singu-v2.vercel.app");
  }
});

Deno.test("respostas JSON e validação do corpo preservam a origem da requisição", async () => {
  for (const origin of ["https://singu-v2.vercel.app", "http://localhost:3000", "http://localhost:8080"]) {
    const req = new Request("https://example.test", { method: "POST", headers: { Origin: origin }, body: "invalid-json" });
    assertEquals(jsonOk({ ok: true }, req).headers.get("Access-Control-Allow-Origin"), origin);
    assertEquals(jsonError("bad request", 400, req).headers.get("Access-Control-Allow-Origin"), origin);
    const result = await guardBody(req);
    assertInstanceOf(result.error, Response);
    assertEquals(result.error.headers.get("Access-Control-Allow-Origin"), origin);
  }
  assertEquals(jsonOk({ ok: true }).headers.get("Access-Control-Allow-Origin"), "https://singu-v2.vercel.app");
});

Deno.test("requireInternalCaller aceita x-internal-key igual ao service role", async () => {
  const prevService = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "svc-key-123");
  try {
    const req = new Request("https://example.test/fn", {
      headers: { "x-internal-key": "svc-key-123" },
    });
    assertEquals(await requireInternalCaller(req), null);
  } finally {
    restoreEnv("SUPABASE_SERVICE_ROLE_KEY", prevService);
  }
});

Deno.test("requireInternalCaller aceita x-cron-secret quando nao ha chave interna", async () => {
  const prevService = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const prevCron = Deno.env.get("CRON_SECRET");
  Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
  Deno.env.set("CRON_SECRET", "cron-456");
  try {
    const req = new Request("https://example.test/fn", {
      headers: { "x-cron-secret": "cron-456" },
    });
    assertEquals(await requireInternalCaller(req), null);
  } finally {
    restoreEnv("SUPABASE_SERVICE_ROLE_KEY", prevService);
    restoreEnv("CRON_SECRET", prevCron);
  }
});

Deno.test("requireInternalCaller recusa chamada sem credencial interna", async () => {
  const prevService = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  const prevCron = Deno.env.get("CRON_SECRET");
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "svc-key-123");
  Deno.env.set("CRON_SECRET", "cron-456");
  try {
    const semHeader = new Request("https://example.test/fn");
    const respostaSemHeader = await requireInternalCaller(semHeader);
    assertInstanceOf(respostaSemHeader, Response);
    assertEquals(respostaSemHeader!.status, 401);

    const errada = new Request("https://example.test/fn", {
      headers: { "x-internal-key": "outra-chave" },
    });
    const respostaErrada = await requireInternalCaller(errada);
    assertInstanceOf(respostaErrada, Response);
    assertEquals(respostaErrada!.status, 401);
  } finally {
    restoreEnv("SUPABASE_SERVICE_ROLE_KEY", prevService);
    restoreEnv("CRON_SECRET", prevCron);
  }
});

// ─── CORS na resposta de sucesso do TTS ───────────────────────────────────────

Deno.test("elevenlabs-tts: o audio (200) sai com CORS da origem do app", { sanitizeOps: false, sanitizeResources: false }, async () => {
  const serveOriginal = Deno.serve;
  const fetchOriginal = globalThis.fetch;
  const envOriginal = Deno.env.get;
  const env: Record<string, string> = {
    SUPABASE_URL: "https://supabase.teste",
    SUPABASE_ANON_KEY: "anon-teste",
    ELEVENLABS_API_KEY: "tts-teste",
  };
  const origem = "https://singu-v2-abc-promo-brindes-2027.vercel.app";
  let handler: ((req: Request) => Promise<Response>) | undefined;
  try {
    Deno.env.get = (nome: string) => env[nome];
    Deno.serve = ((h: (req: Request) => Promise<Response>) => {
      handler = h;
    }) as unknown as typeof Deno.serve;
    globalThis.fetch = (input) => {
      const url = String(input instanceof Request ? input.url : input);
      if (url.startsWith("https://api.elevenlabs.io/")) return Promise.resolve(new Response("mp3"));
      return Promise.resolve(Response.json({ id: "11111111-1111-4111-8111-111111111111" }));
    };
    await import("../elevenlabs-tts/index.ts");

    const res = await handler!(new Request("https://edge.teste/", {
      method: "POST",
      headers: { Origin: origem, Authorization: "Bearer jwt-teste", "Content-Type": "application/json" },
      body: JSON.stringify({ text: "oi" }),
    }));

    assertEquals(res.status, 200);
    assertEquals(res.headers.get("Content-Type"), "audio/mpeg");
    assertEquals(res.headers.get("Access-Control-Allow-Origin"), origem);
    assertEquals(await res.text(), "mp3");
  } finally {
    Deno.serve = serveOriginal;
    globalThis.fetch = fetchOriginal;
    Deno.env.get = envOriginal;
  }
});
