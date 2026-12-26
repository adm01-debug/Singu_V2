import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";

const responsavel = "11111111-1111-4111-8111-111111111111";
const gestor = "33333333-3333-4333-8333-333333333333";
const contato = "22222222-2222-4222-8222-222222222222";

/** Escalonamento de uma acao atrasada: quem recebe e o gestor, entao valem as preferencias dele. */
async function rodar(canaisDoGestor: string[]) {
  const envios: string[] = [];
  let reservas = 0;
  let silenciados = -1;
  await withHandler("smart-notify", async (req) => {
    const path = new URL(req.url).pathname;
    if (path === "/zapp") {
      const corpo = await req.json() as { recipients: Array<{ phone: string }> };
      envios.push(corpo.recipients[0].phone);
      return Response.json({});
    }
    if (path === "/rest/v1/notification_logs") {
      if (req.method === "POST") {
        reservas++;
        return new Response(null, { status: 201 });
      }
      if (req.method === "PATCH") return Response.json([{ id: "log-1" }]);
      return Response.json([]);
    }
    if (path === "/rest/v1/profiles") {
      return Response.json([
        { id: responsavel, first_name: "Ana", phone: "5511911111111" },
        { id: gestor, first_name: "Bia", phone: "5511922222222" },
      ]);
    }
    if (path === "/rest/v1/user_roles") return Response.json([{ user_id: gestor, role: "admin" }]);
    if (path === "/rest/v1/notification_preferences") {
      return Response.json([
        // O responsavel desligou o WhatsApp: nao interfere no aviso que vai ao gestor.
        { user_id: responsavel, enabled_channels: ["in_app"], quiet_hours_start: 0, quiet_hours_end: 0, weekend_silence: false },
        { user_id: gestor, enabled_channels: canaisDoGestor, quiet_hours_start: 0, quiet_hours_end: 0, weekend_silence: false },
      ]);
    }
    if (path === "/rest/v1/contact_next_actions") {
      return Response.json([{ id: "acao-1", action: "Retomar", urgency: "high", contact_id: contato, user_id: responsavel,
        generated_at: new Date(Date.now() - 48 * 3600 * 1000).toISOString(), contacts: { first_name: "Pessoa", last_name: "Teste" } }]);
    }
    if (path === "/rest/v1/contact_automation_settings") {
      return Response.json([{ contact_id: contato, escalation_enabled: true, escalation_role: "admin", reminder_enabled: false, delay_hours: 24 }]);
    }
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({}, { "x-cron-secret": "cron-teste" });
    assertEquals(resposta.status, 200);
    silenciados = (await resposta.json()).stats.notificationsSilenced;
  }, false, (base) => ({ ZAPP_MENSAGENS_URL: `${base}/zapp`, ZAPP_MENSAGENS_SECRET: "0123456789abcdef0123456789abcdef" }));
  return { envios, reservas, silenciados };
}

Deno.test("smart-notify não envia nem reserva quando o destinatário desligou o WhatsApp", async () => {
  assertEquals(await rodar(["in_app"]), { envios: [], reservas: 0, silenciados: 1 });
});

Deno.test("smart-notify envia quando o destinatário mantém o WhatsApp ligado", async () => {
  assertEquals(await rodar(["whatsapp"]), { envios: ["5511922222222"], reservas: 1, silenciados: 0 });
});
