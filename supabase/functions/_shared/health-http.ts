// Regra de HTTP do health check, isolada do handler para ser testável.
//
// Contrato (docs/RUNBOOK.md, secao "Health Check"):
//   healthy   -> 200
//   degraded  -> 200  (o serviço responde; apenas lento)
//   unhealthy -> 503
//
// O monitor externo diferencia "lento" de "fora do ar" pelo campo `status`
// do corpo, não pelo código HTTP: 503 significa indisponível de verdade.

export type HealthStatus = "healthy" | "degraded" | "unhealthy";

export function httpStatusForHealth(status: HealthStatus): 200 | 503 {
  return status === "unhealthy" ? 503 : 200;
}
