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