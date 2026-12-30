import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

// PARAR recebido pelo Zapp vira pedido de saída antes de o cursor andar.
async function rodar(gravar: () => Response) {
  const mensagem = (id: string, sender: string, content: string) => ({ id, contact_id: "z1", sender, content, caption: null, message_type: "text", created_at: "2026-12-29T10:00:00Z", sender_display_name: null });
  const pedidos: Record<string, unknown>[] = [];
  let cursorAndou = false;
  let status = 0;
  await withHandler("zapp-messages-sync", async (req) => {
    const url = new URL(req.url);
    const tabela = url.pathname.split("/").pop();
    if (url.pathname.startsWith("/zapp/")) {
      return Response.json(tabela === "messages"
        ? [mensagem("m1", "contact", "Parar!"), mensagem("m2", "agent", "parar"), mensagem("m3", "contact", "não quero parar de receber")]
        : [{ id: "z1", phone: "5511900000001", name: "Ana" }]);
    }
    if (tabela === "whatsapp_sync_cursor") {
      if (req.method === "GET") return Response.json(null);
      cursorAndou = true;
    }
    if (tabela === "whatsapp_messages") {
      assertEquals(url.searchParams.get("message_id"), "in.(m1)");
      return Response.json([{ message_id: "m1", contact_id: "c1", user_id: "u1" }]);
    }
    if (tabela === "crm_consent_audit_logs") {
      pedidos.push(await req.json());
      return gravar();
    }
    await req.body?.cancel();
    return Response.json(tabela === "ingest_zapp_whatsapp_messages" ? { recebidas: 3, casadas: 3, inseridas: 3 } : []);
  }, async (submit) => {
    const res = await submit({}, { "x-cron-secret": "cron-teste" });
    status = res.status;
    await res.body?.cancel();
  }, false, (base) => ({ ZAPP_WEB_SUPABASE_URL: `${base}/zapp`, ZAPP_WEB_SERVICE_ROLE_KEY: "zapp-teste" }));
  return { pedidos, cursorAndou, status };
}

Deno.test("Zapp: PARAR do cliente registra a saída; o do atendente e a frase solta, não", async () => {
  const r = await rodar(() => new Response(null, { status: 201 }));
  assertEquals([r.status, r.cursorAndou, r.pedidos.length], [200, true, 1]);
  const { contact_id, user_id, consent_type, status } = r.pedidos[0];
  assertEquals({ contact_id, user_id, consent_type, status }, { contact_id: "c1", user_id: "u1", consent_type: "marketing_whatsapp", status: "revoked" });
});

Deno.test("Zapp: saída que o banco não gravou segura o cursor, para a próxima rodada repetir", async () => {
  const r = await rodar(() => Response.json({ message: "fora" }, { status: 500 }));
  assertEquals([r.status, r.cursorAndou], [500, false]);
});
