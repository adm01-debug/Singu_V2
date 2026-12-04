import { assertEquals, assertRejects } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { logAiGatewayCall, withAiGatewayMetrics } from "./aiGatewayLogger.ts";
import { withHandler } from "./edge-test-harness.ts";

async function withLogger(check: (rows: Array<Record<string, unknown>>) => Promise<void>, status = 201) {
  const rows: Array<Record<string, unknown>> = [];
  const previous = [Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")];
  const api = Deno.serve({ hostname: "127.0.0.1", port: 0, onListen: () => {} }, async req => {
    assertEquals(req.method, "POST");
    assertEquals(new URL(req.url).pathname, "/rest/v1/ai_gateway_metrics");
    assertEquals(req.headers.get("apikey"), "logger-teste");
    rows.push(await req.json());
    return status < 400 ? new Response(null, { status }) : Response.json({ message: "Recusa simulada" }, { status });
  });
  Deno.env.set("SUPABASE_URL", `http://127.0.0.1:${api.addr.port}`);
  Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "logger-teste");
  try { await check(rows); }
  finally {
    for (const [i, key] of ["SUPABASE_URL", "SUPABASE_SERVICE_ROLE_KEY"].entries()) {
      const value = previous[i];
      if (value === undefined) Deno.env.delete(key); else Deno.env.set(key, value);
    }
    await api.shutdown();
  }
}

Deno.test("logger com SDK exato executa insert e preserva normalização de métricas", async () => {
  await withLogger(async rows => {
    await logAiGatewayCall({ functionName: "teste-local", status: "success", durationMs: 12.7,
      model: "modelo-simulado", tokensIn: 10, tokensOut: 5, httpStatus: 200, errorMessage: "x".repeat(600) });
    assertEquals(rows, [{ function_name: "teste-local", status: "success", duration_ms: 13,
      model: "modelo-simulado", tokens_in: 10, tokens_out: 5, http_status: 200,
      error_code: null, error_message: "x".repeat(500), user_id: null }]);
  });
});

Deno.test("logger mantém best-effort em erro HTTP e rejeição de transporte", async () => {
  await withLogger(async rows => {
    await logAiGatewayCall({ functionName: "teste-local", status: "error", durationMs: -2 });
    assertEquals(rows.length, 1);
    assertEquals(rows[0].duration_ms, 0);
    const originalFetch = globalThis.fetch;
    globalThis.fetch = () => Promise.reject(new Error("Rede simulada indisponível"));
    try { await logAiGatewayCall({ functionName: "teste-local", status: "error", durationMs: 1 }); }
    finally { globalThis.fetch = originalFetch; }
    assertEquals(rows.length, 1);
  }, 503);
});

Deno.test("wrapper de métricas preserva resultado, status e identidade do erro original", async () => {
  await withLogger(async rows => {
    const meta = { functionName: "teste-local", model: "modelo-simulado" };
    assertEquals(await withAiGatewayMetrics(meta, () => Promise.resolve({ result: 42, httpStatus: 429 })), 42);
    assertEquals(await withAiGatewayMetrics(meta, () => Promise.resolve({ result: "ok", httpStatus: 200 })), "ok");
    for (const message of ["timeout simulado", "erro simulado"]) {
      const original = new Error(message);
      const caught = await assertRejects(() => withAiGatewayMetrics(meta, () => Promise.reject(original)), Error, message);
      assertEquals(caught === original, true);
    }
    assertEquals(rows.map(row => row.status), ["rate_limited", "success", "timeout", "error"]);
  });
});

Deno.test("logger sem configuração não faz requisição", async () => {
  await withLogger(async rows => {
    Deno.env.delete("SUPABASE_SERVICE_ROLE_KEY");
    await logAiGatewayCall({ functionName: "teste-local", status: "success", durationMs: 1 });
    assertEquals(rows, []);
  });
});
