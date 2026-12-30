import { assertEquals, assertStringIncludes } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const pesquisa = { id: "22222222-2222-4222-8222-222222222222", user_id: "11111111-1111-4111-8111-111111111111", contact_id: "33333333-3333-4333-8333-333333333333", channel: "email", survey_type: "csat", status: "pending", public_token: "t", expires_at: null };

async function enviar(bloqueio: () => Response) {
  let enviou = false;
  let status = 0;
  let texto = "";
  await withHandler("send-survey", async (req) => {
    const caminho = new URL(req.url).pathname;
    await req.body?.cancel();
    if (caminho.endsWith("/csat_surveys")) return Response.json(req.method === "GET" ? pesquisa : [{ id: pesquisa.id }]);
    if (caminho.endsWith("/contacts")) return Response.json({ first_name: "Ana", email: "ana@example.invalid", phone: null, whatsapp: null });
    if (caminho.endsWith("/contatos_bloqueados_para_envio")) return bloqueio();
    if (caminho.endsWith("/send-transactional-email")) { enviou = true; return Response.json({ ok: true, messageId: "m" }); }
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({ surveyId: pesquisa.id }, { Authorization: "Bearer jwt-teste" });
    status = res.status;
    texto = await res.text();
  });
  return { enviou, status, texto };
}

Deno.test("pesquisa: quem saiu do e-mail não recebe, e a tela diz por quê", async () => {
  const r = await enviar(() => Response.json([{ contact_id: pesquisa.contact_id, motivo: "saiu_deste_canal" }]));
  assertEquals([r.enviou, r.status], [false, 409]);
  assertStringIncludes(r.texto, "pediu para não receber");
});

Deno.test("pesquisa: sem a resposta do banco, nada sai", async () => {
  const r = await enviar(() => Response.json({ message: "fora" }, { status: 500 }));
  assertEquals([r.enviou, r.status], [false, 503]);
});

Deno.test("pesquisa: quem pode receber, recebe", async () => {
  const r = await enviar(() => Response.json([]));
  assertEquals([r.enviou, r.status], [true, 200]);
});
