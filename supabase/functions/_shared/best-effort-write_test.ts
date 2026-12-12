import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { bestEffortWrite } from "./best-effort-write.ts";

Deno.test("grava um builder PostgREST antes de retornar", async () => {
  let attempts = 0;
  const client = createClient("https://example.test", "test-key", { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false }, global: { fetch: () => {
      attempts++;
      return Promise.resolve(new Response(null, { status: 204 }));
    } },
  });
  await bestEffortWrite(client.from("logs").insert({ status: "success" }), "Falha no log:");
  assertEquals(attempts, 1);
});

Deno.test("falhas do banco e rejeições não alteram o resultado principal", async () => {
  const errors: unknown[][] = [];
  const originalError = console.error;
  console.error = (...args: unknown[]) => { errors.push(args); };
  try {
    const client = createClient("https://example.test", "test-key", { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },       global: { fetch: () => Promise.resolve(new Response(JSON.stringify({ message: "denied", code: "42501" }), { status: 403 })) },
    });
    await bestEffortWrite(client.from("logs").insert({ status: "success" }), "Falha no log:");
    await bestEffortWrite(Promise.reject(new Error("network failure")), "Falha de rede:");
    assertEquals(errors.length, 2);
    assertEquals(errors.map(([label]) => label), ["Falha no log:", "Falha de rede:"]);
  } finally {
    console.error = originalError;
  }
});

Deno.test("telemetria: linha reflete o schema de query_telemetry", async () => {
  const { buildTelemetryRow } = await import("./query-telemetry.ts");
  const row = buildTelemetryRow({
    operation: "select",
    tableName: "contacts",
    durationMs: 1234.6,
    recordCount: 50,
    queryLimit: 50,
    queryOffset: 0,
    countMode: "exact",
    userId: "u1",
  });
  assertEquals(row.duration_ms, 1235);
  assertEquals(row.severity, "info");
  assertEquals(row.table_name, "contacts");
  assertEquals(row.record_count, 50);
});

Deno.test("telemetria: erro sempre grava, sucesso amostra, lentidão vira warn", async () => {
  const { buildTelemetryRow, shouldRecord } = await import("./query-telemetry.ts");
  const erro = buildTelemetryRow({ operation: "select", durationMs: 10, errorMessage: "boom" });
  assertEquals(erro.severity, "error");
  assertEquals(shouldRecord(erro, 0.01, () => 1), true);
  const lento = buildTelemetryRow({ operation: "select", durationMs: 7000 });
  assertEquals(lento.severity, "warn");
  const ok = buildTelemetryRow({ operation: "select", durationMs: 20 });
  assertEquals(shouldRecord(ok, 0.1, () => 0.5), false);
  assertEquals(shouldRecord(ok, 0.1, () => 0.05), true);
  assertEquals(shouldRecord(ok, 0, () => 0), false);
});

Deno.test("telemetria: gravação é best-effort e não propaga falha", async () => {
  const { recordQueryTelemetry } = await import("./query-telemetry.ts");
  type TelemetrySink = import("./query-telemetry.ts").TelemetrySink;
  const errors: unknown[][] = [];
  const originalError = console.error;
  console.error = (...args: unknown[]) => { errors.push(args); };
  try {
    const client = createClient("https://example.test", "test-key", { auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false }, global: { fetch: () => Promise.resolve(new Response(JSON.stringify({ message: "denied" }), { status: 403 })) },
    });
    await recordQueryTelemetry({ operation: "select", durationMs: 5, errorMessage: "x" }, { client: client as unknown as TelemetrySink, sampleRate: 1 });
    await recordQueryTelemetry({ operation: "select", durationMs: 5, errorMessage: "x" }, { client: null, sampleRate: 1 });
    assertEquals(errors.length, 1);
  } finally {
    console.error = originalError;
  }
});
