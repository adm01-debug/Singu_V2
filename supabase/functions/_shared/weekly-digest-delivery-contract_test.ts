import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "./edge-test-harness.ts";

const owner = "11111111-1111-4111-8111-111111111111";
const dias = ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"];
const hoje = dias[new Date(new Date().toLocaleString("en-US", { timeZone: "America/Sao_Paulo" })).getDay()];

const settings = [{
  user_id: owner, enabled: true, send_day: hoje, send_time: "00:00",
  email_address: "dono@exemplo.com", include_performance_metrics: true,
  include_upcoming_dates: true, include_at_risk_clients: true, include_recommendations: true,
}];

// F/S5: quando o provedor não confirma, o resumo semanal não pode voltar como
// sucesso nem avançar last_sent_at; a próxima execução do dia tenta de novo.
Deno.test("weekly-digest não declara sucesso quando o provedor recusa o e-mail", async () => {
  let lastSentUpdates = 0;
  await withHandler("weekly-digest", async (req) => {
    const url = new URL(req.url);
    if (url.pathname === "/rest/v1/weekly_report_settings") {
      if (req.method === "PATCH") {
        lastSentUpdates++;
        return Response.json([]);
      }
      return Response.json(settings);
    }
    if (url.pathname === "/rest/v1/profiles") {
      return Response.json([{ id: owner, first_name: "Ana", last_name: "Souza" }]);
    }
    if (url.pathname === "/rest/v1/weekly_reports") return Response.json([], { status: 201 });
    if (url.pathname === "/auth/v1/admin/users") {
      return Response.json({ users: [{ id: owner, email: "dono@exemplo.com" }] });
    }
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ source: "cron", sendEmail: false }, { "x-cron-secret": "cron-teste" });
    const corpo = await resposta.json();
    // Sem RESEND_API_KEY no processo isolado o provedor não confirma o envio.
    assertEquals(corpo.digestsGenerated, 1);
    assertEquals(corpo.success, false);
    assertEquals(resposta.status, 502);
    assertEquals(corpo.deliveryFailures.length, 1);
    assertEquals(corpo.deliveryFailures[0].userId, owner);
    assertEquals(corpo.deliveryFailures[0].error.includes("RESEND_API_KEY"), true);
    assertEquals(lastSentUpdates, 0);
  }, false, (base) => ({ SUPABASE_URL: base, CRON_SECRET: "cron-teste" }));
});

Deno.test("weekly-digest guarda o resumo só no app quando o canal de e-mail está desligado", async () => {
  const relatorios: Array<{ sent_via: string[] }> = [];
  await withHandler("weekly-digest", async (req) => {
    const url = new URL(req.url);
    if (url.pathname === "/rest/v1/weekly_report_settings") return Response.json(req.method === "PATCH" ? [] : settings);
    if (url.pathname === "/rest/v1/notification_preferences") {
      return Response.json([{ user_id: owner, enabled_channels: ["in_app"], min_urgency_push: "critical",
        min_urgency_email: "high", quiet_hours_start: 22, quiet_hours_end: 8, weekend_silence: false }]);
    }
    if (url.pathname === "/rest/v1/profiles") return Response.json([{ id: owner, first_name: "Ana", last_name: "Souza" }]);
    if (url.pathname === "/rest/v1/weekly_reports") {
      relatorios.push(...await req.json());
      return Response.json([], { status: 201 });
    }
    if (url.pathname === "/auth/v1/admin/users") return Response.json({ users: [{ id: owner, email: "dono@exemplo.com" }] });
    return Response.json([]);
  }, async (submit) => {
    const resposta = await submit({ source: "cron" }, { "x-cron-secret": "cron-teste" });
    const corpo = await resposta.json();
    assertEquals(resposta.status, 200);
    assertEquals(corpo.deliveryFailures, []);
    assertEquals(relatorios.map((r) => r.sent_via), [["system"]]);
  }, false, (base) => ({ SUPABASE_URL: base, CRON_SECRET: "cron-teste" }));
});
