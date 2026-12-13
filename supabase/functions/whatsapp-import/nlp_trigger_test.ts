import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// O dono do JWT no harness de edge (`/auth/v1/user` devolve sempre este id).
const dono = "11111111-1111-4111-8111-111111111111";
const contato = "22222222-2222-4222-8222-222222222222";
const textoLongo = "Cliente relatou que precisa de 500 brindes personalizados para o evento de fim de ano, "
  + "pediu prazo de entrega e quer ver o mockup antes de fechar o pedido com a gente.";

type Disparo = { body: Record<string, unknown> } | null;

function backendFalso(disparos: Disparo[], falharAnalise = false) {
  return async (req: Request) => {
    const url = new URL(req.url);
    if (url.pathname === "/rest/v1/contacts" && req.method === "GET") {
      return Response.json([{ id: contato }]);
    }
    if (url.pathname === "/rest/v1/whatsapp_messages" && req.method === "POST") {
      const rows = await req.json() as Array<{ id: string }>;
      return Response.json(rows.map((r) => ({ id: r.id })), { status: 201 });
    }
    if (
      url.pathname === "/rest/v1/whatsapp_transcriptions"
      || url.pathname === "/rest/v1/whatsapp_ingestion_logs"
    ) {
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/functions/v1/nlp-analyzer") {
      disparos.push({ body: await req.json() as Record<string, unknown> });
      if (falharAnalise) return Response.json({ error: "indisponivel" }, { status: 500 });
      return Response.json({ analyzed: 1 });
    }
    return Response.json({ error: `rota inesperada ${req.method} ${url.pathname}` }, { status: 500 });
  };
}

function mensagem(content: string) {
  return [{
    contact_id: contato,
    remote_jid: "5511999999999@s.whatsapp.net",
    message_id: "wamid-1",
    message_type: "text",
    content,
  }];
}

Deno.test("import com texto analisavel dispara nlp-analyzer para o contato", async () => {
  const disparos: Disparo[] = [];
  await withHandler("whatsapp-import", backendFalso(disparos), async (submit) => {
    const res = await submit({ messages: mensagem(textoLongo) }, { Authorization: "Bearer jwt-teste" });
    assertEquals(res.status, 200);
    const corpo = await res.json() as { inserted_count: number };
    assertEquals(corpo.inserted_count, 1);
  });
  assertEquals(disparos.length, 1);
  assertEquals(disparos[0]?.body.contact_id, contato);
  assertEquals(disparos[0]?.body.user_id, dono);
});

Deno.test("import de mensagem curta nao dispara analise", async () => {
  const disparos: Disparo[] = [];
  await withHandler("whatsapp-import", backendFalso(disparos), async (submit) => {
    const res = await submit({ messages: mensagem("ok") }, { Authorization: "Bearer jwt-teste" });
    assertEquals(res.status, 200);
    await res.body?.cancel();
  });
  assertEquals(disparos.length, 0);
});

Deno.test("falha da analise nao derruba a importacao", async () => {
  const disparos: Disparo[] = [];
  await withHandler("whatsapp-import", backendFalso(disparos, true), async (submit) => {
    const res = await submit({ messages: mensagem(textoLongo) }, { Authorization: "Bearer jwt-teste" });
    assertEquals(res.status, 200);
    const corpo = await res.json() as { inserted_count: number };
    assertEquals(corpo.inserted_count, 1);
  });
  assertEquals(disparos.length, 1);
});
