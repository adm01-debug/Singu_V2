// FRON-016: a tela de configuracoes salva as preferencias em
// `notification_preferences`, mas smart-notify, check-notifications e
// send-push-notification nunca as consultavam.
import { assertEquals } from "jsr:@std/assert@1";
import { decidirEntregaPush, urgenciaDoTipo } from "./preferencias-de-entrega.ts";

const base = {
  enabled_channels: ["in_app", "push", "email"],
  min_urgency_push: "normal" as const,
  quiet_hours_start: 22,
  quiet_hours_end: 8,
  weekend_silence: false,
};

// 2026-12-22 (terca) 12:00 em Sao Paulo
const TARDE = new Date("2026-12-22T15:00:00Z");
// 2026-12-22 (terca) 23:00 em Sao Paulo
const NOITE = new Date("2026-12-23T02:00:00Z");
// 2026-12-26 (sabado) 12:00 em Sao Paulo
const SABADO = new Date("2026-12-26T15:00:00Z");

Deno.test("sem preferencias cadastradas a entrega segue", () => {
  assertEquals(decidirEntregaPush(null, "info", NOITE), { entregar: true });
});

Deno.test("canal push desligado bloqueia o envio", () => {
  assertEquals(
    decidirEntregaPush({ ...base, enabled_channels: ["in_app"] }, "alert", TARDE),
    { entregar: false, motivo: "canal_desligado" },
  );
});

Deno.test("abaixo da urgencia minima nao envia", () => {
  assertEquals(
    decidirEntregaPush({ ...base, min_urgency_push: "high" }, "info", TARDE),
    { entregar: false, motivo: "abaixo_da_urgencia_minima" },
  );
});

Deno.test("horario de silencio bloqueia o que nao e acionavel", () => {
  assertEquals(decidirEntregaPush(base, "reminder", NOITE), { entregar: false, motivo: "horario_de_silencio" });
  assertEquals(decidirEntregaPush(base, "reminder", TARDE), { entregar: true });
});

Deno.test("alertas acionaveis atravessam o silencio noturno", () => {
  assertEquals(decidirEntregaPush(base, "health_alert", NOITE), { entregar: true });
  assertEquals(decidirEntregaPush(base, "critical", NOITE), { entregar: true });
});

Deno.test("fim de semana silenciado so vale para o que nao e acionavel", () => {
  const prefs = { ...base, weekend_silence: true };
  assertEquals(decidirEntregaPush(prefs, "reminder", SABADO), { entregar: false, motivo: "fim_de_semana_silenciado" });
  assertEquals(decidirEntregaPush(prefs, "reminder", TARDE), { entregar: true });
  assertEquals(decidirEntregaPush(prefs, "alert", SABADO), { entregar: true });
});

Deno.test("urgenciaDoTipo reconhece alertas de saude e criticos", () => {
  assertEquals(urgenciaDoTipo("health_alert"), "high");
  assertEquals(urgenciaDoTipo("critical"), "critical");
  assertEquals(urgenciaDoTipo("info"), "low");
  assertEquals(urgenciaDoTipo("reminder"), "normal");
  assertEquals(urgenciaDoTipo(null), "normal");
});
