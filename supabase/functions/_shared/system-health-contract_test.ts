import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

// system-health responde apenas com valores aceitos por system_health_snapshots
// (CHECK status IN healthy/degraded/unhealthy) e pela pagina de status.
const backend = async (req: Request): Promise<Response> => {
  const table = new URL(req.url).pathname.split("/").pop();
  if (req.method === "POST") return new Response(null, { status: 201 });
  if (table === "alerts") return Response.json([], { headers: { "content-range": "0-0/0" } });
  return Response.json([]);
};

Deno.test("system-health nao devolve status fora do contrato do snapshot", async () => {
  await withHandler("system-health", backend, async submit => {
    const response = await submit({});
    assertEquals([200, 503].includes(response.status), true);
    const body = await response.json();
    assertEquals(["healthy", "degraded", "unhealthy"].includes(body.status), true);
    assertEquals(typeof body.total_latency_ms, "number");
    assertEquals(Object.keys(body.components).sort(),
      ["connections", "database_external", "database_local", "email_pipeline", "voice_ai", "whatsapp"]);
  });
});

// Cron a cada 5 min: integracao nao ligada e e-mail sem envio nao podem virar
// indisponibilidade no SLO; o banco externo sem configuracao continua aparecendo.
Deno.test("system-health so conta como indisponibilidade o que de fato falhou", async () => {
  const emailAntigo = (req: Request) => {
    const table = new URL(req.url).pathname.split("/").pop();
    if (table === "email_logs") return Response.json([{ created_at: "2026-01-01T00:00:00Z" }]);
    return backend(req);
  };
  await withHandler("system-health", emailAntigo, async submit => {
    const response = await submit({});
    const body = await response.json();
    assertEquals(body.components.email_pipeline.status, "down");
    assertEquals(body.components.whatsapp.status, "not_configured");
    assertEquals([response.status, body.status], [200, "healthy"]);
  }, false, base => ({ EXTERNAL_SUPABASE_URL: base, EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: "externo-teste" }));
  await withHandler("system-health", backend, async submit => {
    const body = await (await submit({})).json();
    assertEquals(body.status, "degraded");
  });
});

// Heartbeat de cron e trilha de MTTA ficam fora do SLO, e a leitura passa das 1000 linhas.
Deno.test("error-budget ignora linhas com source e pagina a leitura", async () => {
  const offsets: string[] = [];
  const amostra = { timestamp: new Date().toISOString(), status: "healthy" };
  const snapshots = (req: Request) => {
    const url = new URL(req.url);
    if (req.method !== "GET" || !url.pathname.endsWith("/system_health_snapshots")) return backend(req);
    assertEquals(url.searchParams.get("components->>source"), "is.null");
    const offset = url.searchParams.get("offset") ?? "0";
    offsets.push(offset);
    return Response.json(Array.from({ length: offset === "0" ? 1000 : 500 }, () => amostra));
  };
  await withHandler("error-budget", snapshots, async submit => {
    const response = await submit({}, { Authorization: "Bearer usuario-teste" });
    const body = await response.json();
    assertEquals([response.status, body.total_samples], [200, 1500]);
    assertEquals(offsets, ["0", "1000"]);
  });
});
