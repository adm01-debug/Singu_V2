/** Regras da previsão de churn por contato (RPC predict_churn) — funções puras. */

export const NIVEIS_CHURN = { low: 'Baixo', medium: 'Médio', high: 'Alto', critical: 'Crítico' } as const;
export type NivelChurn = keyof typeof NIVEIS_CHURN;

/**
 * A RPC grava a probabilidade de 0 a 100 (ex.: 55.0), mas registros antigos usam 0 a 1.
 * Normaliza para percentual inteiro de 0 a 100; valor ausente ou inválido vira null.
 */
export function percentualChurn(p: number | string | null | undefined): number | null {
  if (p === null || p === undefined) return null;
  const n = typeof p === 'string' ? Number(p) : p;
  if (!Number.isFinite(n) || n < 0) return null;
  const pct = n <= 1 ? n * 100 : n;
  return Math.min(100, Math.round(pct));
}

export function nivelDoPercentual(pct: number | null): NivelChurn | null {
  if (pct === null) return null;
  if (pct >= 80) return 'critical';
  if (pct >= 60) return 'high';
  if (pct >= 40) return 'medium';
  return 'low';
}

export function mensagemErroChurn(e: unknown): string {
  const o = (e && typeof e === 'object' ? e : {}) as { code?: string; message?: string };
  if (o.code === '42501' || /Unauthorized/i.test(o.message ?? '')) return 'Só o responsável pelo contato pode calcular o risco de churn.';
  if (o.code === '23502' || o.code === '22004') return 'Contato sem responsável: atribua um vendedor antes de calcular.';
  return 'Não foi possível calcular o risco de churn agora.';
}
