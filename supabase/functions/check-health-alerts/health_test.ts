import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  agruparAvisos,
  calculateHealthScore,
  contactDisplayName,
  decideAlertType,
  summarizeInteractions,
  type ContactRow,
} from "./health.ts";

const DIA = 24 * 60 * 60 * 1000;
const AGORA = Date.parse("2026-12-06T12:00:00Z");
const base: ContactRow = {
  id: "c1", user_id: "u1", first_name: "Ana", last_name: "Souza", full_name: "Ana Souza",
  relationship_score: 33, sentiment: "neutral",
};
const limites = { notify_on_critical: true, notify_on_warning: true, critical_threshold: 30, warning_threshold: 50 };

Deno.test("nome do contato nunca vira 'null' no título", () => {
  assertEquals(contactDisplayName({ first_name: "Sem nome", last_name: null, full_name: null }), "Contato sem nome");
  assertEquals(contactDisplayName({ first_name: "Sem nome", last_name: null, full_name: "Sem nome" }), "Contato sem nome");
  assertEquals(contactDisplayName({ first_name: "Ana", last_name: null, full_name: null }), "Ana");
  assertEquals(contactDisplayName({ first_name: "Ana", last_name: "null", full_name: "" }), "Ana");
  assertEquals(contactDisplayName({ first_name: null, last_name: null, full_name: "  Ana Souza " }), "Ana Souza");
  assertEquals(contactDisplayName({ first_name: null, last_name: null, full_name: null }), "Contato sem nome");
});

Deno.test("contato sem nenhuma interação não gera score (sem alerta)", () => {
  assertEquals(calculateHealthScore(base, undefined, AGORA), null);
});

Deno.test("severidade sai do histórico real: recente = saudável, antigo = crítico", () => {
  const rows = [
    { contact_id: "c1", created_at: new Date(AGORA - 2 * DIA).toISOString() },
    { contact_id: "c1", created_at: new Date(AGORA - 5 * DIA).toISOString() },
    { contact_id: "c1", created_at: new Date(AGORA - 9 * DIA).toISOString() },
    { contact_id: "c2", created_at: new Date(AGORA - 300 * DIA).toISOString() },
    { contact_id: null, created_at: new Date(AGORA).toISOString() },
  ];
  const stats = summarizeInteractions(rows, AGORA);
  assertEquals(stats.get("c1"), { lastAt: AGORA - 2 * DIA, count30d: 3 });
  assertEquals(stats.get("c2")?.count30d, 0);

  const ativo = calculateHealthScore(base, stats.get("c1"), AGORA)!;
  assertEquals(ativo.factors.lastInteractionDays, 2);
  assertEquals(ativo.status, "healthy");
  assertEquals(decideAlertType(ativo.score, limites), null);

  const parado = calculateHealthScore({ ...base, id: "c2" }, stats.get("c2"), AGORA)!;
  assertEquals(parado.factors.lastInteractionDays, 300);
  assertEquals(parado.status, "critical");
  assertEquals(decideAlertType(parado.score, limites), "critical");
});

Deno.test("faixa de atenção só alerta quando o usuário liga notify_on_warning", () => {
  assertEquals(decideAlertType(45, limites), "warning");
  assertEquals(decideAlertType(45, { ...limites, notify_on_warning: false }), null);
  assertEquals(decideAlertType(20, { ...limites, notify_on_critical: false }), null);
  assertEquals(decideAlertType(60, limites), null);
});

Deno.test("muitos alertas do mesmo usuário viram 1 aviso-resumo", () => {
  const avisos = Array.from({ length: 7 }, (_, i) => ({ alertKey: `k${i}`, title: "t", body: "b", contactId: `c${i}`, contactName: "n" }));
  assertEquals(agruparAvisos(avisos.slice(0, 5), "u1", 5).length, 5);
  const resumo = agruparAvisos(avisos, "u1", 5);
  assertEquals(resumo.length, 1);
  assertEquals(resumo[0].title, "⚠️ 7 clientes com saúde em alerta");
  assertEquals(resumo[0].contactId, undefined);
});
