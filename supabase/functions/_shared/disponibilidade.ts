// Regras do calculo de disponibilidade (SLO) compartilhadas por system-health e error-budget.

export type StatusGeral = "healthy" | "degraded" | "unhealthy";

interface Componente {
  status: "up" | "degraded" | "down" | "not_configured";
  error?: string;
}

/**
 * Status geral do system-health. Nao contam como indisponibilidade:
 * - integracao opcional nao configurada (ninguem ligou, nao ha o que cair);
 * - e-mail parado sem erro (falta de envio, nao falha do servico).
 * O banco externo (empresas do CRM) nao e opcional: sem configuracao, degrada.
 */
export function statusGeral(componentes: Record<string, Componente>): StatusGeral {
  const status = Object.entries(componentes)
    .filter(([nome, c]) => nome !== "email_pipeline" || Boolean(c.error))
    .map(([, c]) => c.status);
  if (status.includes("down")) return "unhealthy";
  if (status.includes("degraded") || componentes.database_external?.status === "not_configured") {
    return "degraded";
  }
  return "healthy";
}
