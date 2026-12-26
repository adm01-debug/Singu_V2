import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const recipient = "22222222-2222-4222-8222-222222222222";

Deno.test("sem os secrets de envio a função não lê nem grava nada", async () => {
  let chamadas = 0;
  await withHandler("send-email-campaign", () => { chamadas++; return Response.json([]); }, async (submit) => {
    const anonimo = await submit({});
    assertEquals(anonimo.status, 401);
    await anonimo.body?.cancel();

    const cron = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(await cron.json(), { enabled: false });
  }, false, () => ({ RESEND_API_KEY: "chave-teste" }));
  assertEquals(chamadas, 0);
});

Deno.test("cron ativado sem campanha em envio não faz nada", async () => {
  await withHandler("send-email-campaign", (req) => {
    assertEquals(req.method, "GET");
    assertEquals(new URL(req.url).searchParams.get("status"), "eq.sending");
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(await resposta.json(), { enabled: true, campaigns: [] });
  }, false, () => ({ RESEND_API_KEY: "chave-teste", EMAIL_CAMPAIGNS_ENABLED: "true" }));
});

Deno.test("usuário não dispara campanha de outro dono", async () => {
  const escritas: string[] = [];
  await withHandler("send-email-campaign", (req) => {
    const url = new URL(req.url);
    if (req.method !== "GET") escritas.push(`${req.method} ${url.pathname}`);
    if (url.pathname.endsWith("/email_campaigns")) {
      assertEquals(url.searchParams.get("user_id"), "eq.11111111-1111-4111-8111-111111111111");
    }
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ campaignId: recipient }, { Authorization: "Bearer jwt-teste" });
    assertEquals(resposta.status, 404);
    await resposta.body?.cancel();
  }, false, () => ({ RESEND_API_KEY: "chave-teste", EMAIL_CAMPAIGNS_ENABLED: "true" }));
  assertEquals(escritas, []);
});

Deno.test("descadastro one-click revoga o consentimento e marca o destinatário", async () => {
  const gravacoes: { caminho: string; metodo: string; corpo: Record<string, unknown> }[] = [];
  await withHandler("sequence-track", async (req) => {
    const caminho = new URL(req.url).pathname.split("/").pop()!;
    if (req.method === "GET") {
      return Response.json({ id: recipient, user_id: "u", contact_id: "c", campaign_id: "camp", email: "P@Exemplo.com", status: "sent" });
    }
    if (req.method === "HEAD") return new Response(null, { headers: { "content-range": "*/1" } });
    gravacoes.push({ caminho, metodo: req.method, corpo: await req.json() });
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({}, {}, `a=unsubscribe&t=${recipient}`);
    assertEquals(resposta.status, 200);
    await resposta.body?.cancel();
    const invalido = await submit({}, {}, "a=unsubscribe&t=nao-e-um-id");
    assertEquals(invalido.status, 404);
    await invalido.body?.cancel();
  });
  assertEquals(gravacoes.map((g) => `${g.metodo} ${g.caminho}`), [
    "POST crm_consent_audit_logs", "PATCH campaign_recipients", "PATCH email_campaigns",
  ]);
  assertEquals(gravacoes[0].corpo.status, "revoked");
  assertEquals((gravacoes[0].corpo.metadata as { email: string }).email, "p@exemplo.com");
});
