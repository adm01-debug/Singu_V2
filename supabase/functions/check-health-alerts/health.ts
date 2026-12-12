// Regras puras do check-health-alerts (sem I/O), testadas em health_test.ts.

export interface ContactRow {
  id: string;
  user_id: string;
  first_name: string | null;
  last_name: string | null;
  full_name: string | null;
  relationship_score: number | null;
  sentiment: string | null;
}

export interface InteractionRow {
  contact_id: string | null;
  created_at: string;
}

export interface InteractionStats {
  lastAt: number;
  count30d: number;
}

export type AlertType = "critical" | "warning";

export interface HealthScore {
  contactId: string;
  contactName: string;
  score: number;
  status: "healthy" | AlertType;
  factors: {
    interactionFrequency: number;
    sentimentScore: number;
    engagementLevel: number;
    lastInteractionDays: number;
  };
}

const DAY_MS = 24 * 60 * 60 * 1000;
const SEM_NOME = /^(sem nome|null|undefined)?$/i;

/** Nome para título/descrição. Nunca devolve "null"/"undefined" nem texto vazio. */
export function contactDisplayName(c: Pick<ContactRow, "first_name" | "last_name" | "full_name">): string {
  const limpa = (v: string | null | undefined) => {
    const t = (v ?? "").trim();
    return t.toLowerCase() === "null" || t.toLowerCase() === "undefined" ? "" : t;
  };
  const full = limpa(c.full_name);
  const joined = [limpa(c.first_name), limpa(c.last_name)].filter(Boolean).join(" ");
  const nome = full || joined;
  return SEM_NOME.test(nome) ? "Contato sem nome" : nome;
}

/** Última interação e quantidade nos últimos 30 dias, por contato. */
export function summarizeInteractions(rows: InteractionRow[], now: number): Map<string, InteractionStats> {
  const out = new Map<string, InteractionStats>();
  const limite30 = now - 30 * DAY_MS;
  for (const r of rows) {
    if (!r.contact_id) continue;
    const t = Date.parse(r.created_at);
    if (Number.isNaN(t)) continue;
    const s = out.get(r.contact_id) ?? { lastAt: 0, count30d: 0 };
    if (t > s.lastAt) s.lastAt = t;
    if (t >= limite30) s.count30d += 1;
    out.set(r.contact_id, s);
  }
  return out;
}

const SENTIMENT: Record<string, number> = {
  very_positive: 100, positive: 80, neutral: 50, negative: 20, very_negative: 0,
};

/**
 * Score 0-100 (mesmos pesos de antes). Devolve `null` quando o contato nunca teve
 * interação: sem histórico não há "saúde" a medir e o alerta seria ruído.
 */
export function calculateHealthScore(
  contact: ContactRow,
  stats: InteractionStats | undefined,
  now: number,
): HealthScore | null {
  if (!stats || stats.lastAt === 0) return null;
  const lastInteractionDays = Math.max(0, Math.floor((now - stats.lastAt) / DAY_MS));
  const interactionFrequency = Math.min(100, stats.count30d * 20);
  const sentimentScore = contact.sentiment ? (SENTIMENT[contact.sentiment] ?? 50) : 50;
  const engagementLevel = contact.relationship_score ?? 50;
  const recencyScore = Math.max(0, 100 - lastInteractionDays * 3);

  const score = Math.round(
    interactionFrequency * 0.35 + sentimentScore * 0.25 + engagementLevel * 0.25 + recencyScore * 0.15,
  );
  const status: HealthScore["status"] = score <= 30 ? "critical" : score <= 50 ? "warning" : "healthy";
  return {
    contactId: contact.id,
    contactName: contactDisplayName(contact),
    score,
    status,
    factors: { interactionFrequency, sentimentScore, engagementLevel, lastInteractionDays },
  };
}

export interface AlertThresholds {
  notify_on_critical: boolean;
  notify_on_warning: boolean;
  critical_threshold: number;
  warning_threshold: number;
}

/** Tipo de alerta segundo os limites do usuário; `null` = não alertar. */
export function decideAlertType(score: number, s: AlertThresholds): AlertType | null {
  if (s.notify_on_critical && score <= s.critical_threshold) return "critical";
  if (s.notify_on_warning && score <= s.warning_threshold && score > s.critical_threshold) return "warning";
  return null;
}

export const alertKey = (contactId: string, userId: string, type: string) => `${contactId}:${userId}:${type}`;

export interface Aviso {
  alertKey: string;
  title: string;
  body: string;
  contactId?: string;
  contactName: string;
  /** Ausente no aviso-resumo, que junta clientes de tipos diferentes. */
  alertType?: AlertType;
}

/**
 * Primeira execução após a limpeza pode gerar centenas de alertas de uma vez para o mesmo
 * usuário: acima de `max` vai 1 aviso-resumo (push/e-mail) em vez de 1 por cliente.
 * Os alertas continuam gravados um a um; só a notificação é agrupada.
 */
export function agruparAvisos(avisos: Aviso[], userId: string, max: number): Aviso[] {
  if (avisos.length <= max) return avisos;
  return [{
    alertKey: `resumo:${userId}`,
    title: `⚠️ ${avisos.length} clientes com saúde em alerta`,
    body: `${avisos.length} clientes entraram em alerta de saúde. Veja a lista em Alertas de saúde.`,
    contactName: `${avisos.length} clientes`,
  }];
}
