import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const campanha = { id: "22222222-2222-4222-8222-222222222222", message: "Oi", sender_id: null, scheduled_at: null, status: "sending" };
const contato = (id: string, phone: string) => ({ id, first_name: "Ana", last_name: null, phone, whatsapp: null });

async function rodar(bloqueio: () => Response) {
  const destinatarios: string[] = [];
  const situacoes: unknown[] = [];
  let status = 0;
  await withHandler("send-sms-campaign", async (req) => {
    const tabela = new URL(req.url).pathname.split("/").pop();
    if (tabela === "contatos_bloqueados_para_envio") return bloqueio();
    if (tabela === "sms_campaigns" && req.method === "PATCH") {
      situacoes.push((await req.json()).status);
      return Response.json(campanha);
    }
    if (tabela === "contacts") return Response.json([contato("parou", "11900000001"), contato("segue", "11900000002")]);
    if (tabela === "sms_campaign_recipients" && req.method === "POST") {
      destinatarios.push(...(await req.json()).map((d: { contact_id: string }) => d.contact_id));
      return new Response(null, { status: 201 });
    }
    await req.body?.cancel();
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({ campaignId: campanha.id }, { Authorization: "Bearer jwt-teste" });
    status = res.status;
    await res.body?.cancel();
  });
  return { destinatarios, situacoes, status };
}

Deno.test("SMS: quem pediu para sair não entra na campanha", async () => {
  const r = await rodar(() => Response.json([{ contact_id: "parou", motivo: "pediu_para_nao_receber" }]));
  assertEquals([r.status, r.destinatarios], [200, ["segue"]]);
});

Deno.test("SMS: sem a resposta do banco, nada sai e a campanha volta a rascunho", async () => {
  const r = await rodar(() => Response.json({ message: "fora" }, { status: 500 }));
  assertEquals(r, { destinatarios: [], situacoes: ["sending", "draft"], status: 503 });
});
