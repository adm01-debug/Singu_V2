// F/F01 — dimensões do score de conta, sem I/O, para que o resultado seja reproduzível
// a partir da mesma entrada (mesmas entradas → mesmo total).
export interface ScoreBreakdown {
  fit: number;
  engagement: number;
  intent: number;
  influence: number;
}

export type CommitteeMember = { committee_role: string; external_contact_id: string | null };
export type DealsResumo = { total: number; open: number };

export function calcFitScore(tier: string, hasRevenue: boolean): number {
  const tierPoints: Record<string, number> = { strategic: 30, enterprise: 25, mid: 18, smb: 10 };
  return Math.min(30, (tierPoints[tier] ?? 15) + (hasRevenue ? 0 : -5));
}

export function calcEngagementScore(committeeSize: number, dealsCount: number, interactionsCount: number): number {
  const committeePts = Math.min(10, committeeSize * 2);
  const dealsPts = Math.min(10, dealsCount * 3);
  const interactionPts = Math.min(10, Math.floor(interactionsCount / 5));
  return committeePts + dealsPts + interactionPts;
}

export function calcIntentScore(recentInteractions: number, hasOpenDeal: boolean): number {
  const recencyPts = Math.min(15, recentInteractions * 2);
  const dealPts = hasOpenDeal ? 10 : 0;
  return recencyPts + dealPts;
}

export function calcInfluenceScore(committeeSize: number, hasChampion: boolean, hasDecisionMaker: boolean): number {
  const sizePts = Math.min(10, committeeSize * 2);
  return Math.min(25, sizePts + (hasChampion ? 8 : 0) + (hasDecisionMaker ? 7 : 0));
}

/**
 * Calcula as quatro dimensões reais do score de uma conta. Todo dado de entrada já vem agregado.
 * O papel no comitê é comparado sem depender de caixa nem de separador (`decisor`,
 * `decision-maker` e `decision maker` valem o mesmo), porque o cadastro não normaliza o texto.
 */
export function pontuarConta(
  conta: { tier: string; target_revenue: number | null; external_company_id: string | null },
  comite: CommitteeMember[],
  deals: DealsResumo,
  interacoesPorContato: Map<string, number>,
): { score: number; breakdown: ScoreBreakdown } {
  const papel = (esperado: string) => comite.some((c) =>
    c.committee_role.trim().toLowerCase().replace(/[-\s]+/g, "_") === esperado);
  const interacoes = comite.reduce(
    (soma, c) => soma + (c.external_contact_id ? (interacoesPorContato.get(c.external_contact_id) ?? 0) : 0),
    0,
  );
  const fit = calcFitScore(conta.tier, !!conta.target_revenue);
  const engagement = calcEngagementScore(comite.length, deals.total, interacoes);
  const intent = calcIntentScore(interacoes, deals.open > 0);
  const influence = calcInfluenceScore(comite.length, papel("champion"), papel("decision_maker"));
  const breakdown: ScoreBreakdown = { fit, engagement, intent, influence };
  return { score: Math.min(100, fit + engagement + intent + influence), breakdown };
}
