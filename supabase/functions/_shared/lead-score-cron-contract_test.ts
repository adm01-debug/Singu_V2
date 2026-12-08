import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

const owner = "11111111-1111-4111-8111-111111111111";
const contact = "22222222-2222-4222-8222-222222222222";

// F/MEM-F15: o cron enfileirava o recalculo e nunca drenava a fila; com isso o score
// e a grade A/B/C/D ficavam congelados ate alguem clicar em "Recalcular todos".
Deno.test("lead-score-cron drena a fila depois de enfileirar", async () => {
  const operacoes: string[] = [];
  await withHandler("lead-score-cron", req => {
    const url = new URL(req.url);
    operacoes.push(req.method + " " + url.pathname);
    const tabela = url.pathname.split("/").pop()!;
    if (url.pathname.endsWith("/lead-scorer")) return Response.json({ ok: true, users: 1, processed: 3 });
    if (req.method === "GET" && tabela === "interactions") {
      return Response.json([{ contact_id: contact, user_id: owner }]);
    }
    if (req.method === "POST" && tabela === "lead_score_recompute_queue") {
      return new Response(null, { status: 201 });
    }
    return new Response(null, { status: 204 });
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    assertEquals(await response.json(), { ok: true, enqueued: 1, processed: 3 });
    assertEquals(operacoes.some(op => op.endsWith("/lead-scorer")), true);
  });
});

Deno.test("lead-score-cron nao chama o lead-scorer quando nao ha nada a enfileirar", async () => {
  const operacoes: string[] = [];
  await withHandler("lead-score-cron", req => {
    const url = new URL(req.url);
    operacoes.push(req.method + " " + url.pathname);
    if (url.pathname.endsWith("/lead-scorer")) return Response.json({ ok: true, processed: 0 });
    return Response.json([]);
  }, async submit => {
    const response = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(response.status, 200);
    assertEquals(await response.json(), { ok: true, enqueued: 0, processed: 0 });
    assertEquals(operacoes.some(op => op.endsWith("/lead-scorer")), false);
  });
});