// Regras do calculo de disponibilidade (SLO) compartilhadas por system-health e error-budget.

export type StatusGeral = "healthy" | "degraded" | "unhealthy";

interface Componente {
  status: "up" | "degraded" | "down" | "not_configured";
  error?: string;
}

/**
 * Status geral do system-health. Nao contam como indisponibilidade:
 * - integracao nao configurada (ninguem ligou, nao ha o que cair);
 * - e-mail parado sem erro (falta de envio, nao falha do servico).
 */
export function statusGeral(componentes: Record<string, Componente>): StatusGeral {
  const status = Object.entries(componentes)
    .filter(([nome, c]) => nome !== "email_pipeline" || Boolean(c.error))
    .map(([, c]) => c.status);
  if (status.includes("down")) return "unhealthy";
  if (status.includes("degraded")) return "degraded";
  return "healthy";
}

/** O PostgREST devolve no maximo 1000 linhas por requisicao; 30 dias de cron passam disso. */
export async function lerPaginado<T>(
  buscar: (de: number, ate: number) => PromiseLike<{ data: T[] | null; error: unknown }>,
): Promise<{ data: T[]; error: unknown }> {
  const TAMANHO = 1000;
  const linhas: T[] = [];
  for (let pagina = 0; pagina < 20; pagina++) {
    const { data, error } = await buscar(pagina * TAMANHO, (pagina + 1) * TAMANHO - 1);
    if (error) return { data: [], error };
    linhas.push(...(data ?? []));
    if ((data ?? []).length < TAMANHO) break;
  }
  return { data: linhas, error: null };
}
