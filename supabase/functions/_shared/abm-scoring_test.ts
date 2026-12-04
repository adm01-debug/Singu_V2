// F/F01 — o score da conta precisa ser reproduzível a partir dos mesmos dados:
// mesmas entradas → mesmo total, sem dimensão sorteada nem default fixo.
import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { pontuarConta, type CommitteeMember } from "./abm-scoring.ts";

const conta = (tier: string, target_revenue: number | null = 1000) => ({
  tier, target_revenue, external_company_id: "empresa-1",
});

Deno.test("ABM: mesma entrada produz o mesmo score (determinístico)", () => {
  const comite: CommitteeMember[] = [
    { committee_role: "champion", external_contact_id: "c1" },
    { committee_role: "decision_maker", external_contact_id: "c2" },
  ];
  const interacoes = new Map([["c1", 6], ["c2", 4]]);
  const a = pontuarConta(conta("strategic"), comite, { total: 2, open: 1 }, interacoes);
  const b = pontuarConta(conta("strategic"), comite, { total: 2, open: 1 }, new Map(interacoes));
  assertEquals(a, b);
  assertEquals(a.score, a.breakdown.fit + a.breakdown.engagement + a.breakdown.intent + a.breakdown.influence);
});

Deno.test("ABM: comitê e deals realmente movem as dimensões (nada é fixo)", () => {
  const vazio = pontuarConta(conta("mid"), [], { total: 0, open: 0 }, new Map());
  const cheio = pontuarConta(conta("mid"), [
    { committee_role: "champion", external_contact_id: "c1" },
    { committee_role: "decision_maker", external_contact_id: "c2" },
  ], { total: 3, open: 1 }, new Map([["c1", 20], ["c2", 15]]));
  assertEquals(vazio.breakdown, { fit: 18, engagement: 0, intent: 0, influence: 0 });
  // 2 membros = 4 de comitê; 3 deals fecham o teto de 10; 35 interações dão 7 pts (1 por 5).
  // Influência = 4 (comitê) + 8 (champion) + 7 (decision maker) = 19.
  assertEquals(cheio.breakdown, { fit: 18, engagement: 20, intent: 25, influence: 19 });
  assertEquals(cheio.score, 82);
});

Deno.test("ABM: papel no comitê é lido sem depender de caixa ou separador", () => {
  const variantes = ["Champion", "champion", "DECISION-MAKER", "decision maker", "decision_maker"];
  const { breakdown } = pontuarConta(conta("mid"), variantes.map(committee_role => ({ committee_role, external_contact_id: null })), { total: 0, open: 0 }, new Map());
  assertEquals(breakdown.influence, 25);
});

Deno.test("ABM: tier sem receita alvo perde pontos de fit e o total nunca passa de 100", () => {
  assertEquals(pontuarConta(conta("smb", null), [], { total: 0, open: 0 }, new Map()).breakdown.fit, 5);
  const teto = pontuarConta(conta("strategic"), [], { total: 10, open: 1 }, new Map());
  // sem comitê: engagement = 10 deals × 3, limitado a 10; intent = 10 pelo deal aberto.
  assertEquals(teto.breakdown, { fit: 30, engagement: 10, intent: 10, influence: 0 });
  assertEquals(teto.score, 50);
});
