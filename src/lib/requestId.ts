/**
 * Distributed tracing — geração e propagação de X-Trace-Id.
 * Usado para correlacionar logs entre frontend e edge functions.
 */

const TRACE_HEADER = "x-trace-id";

function uuid(): string {
  if (typeof crypto !== "undefined" && "randomUUID" in crypto) {
    return crypto.randomUUID();
  }
  // eslint-disable-next-line sonarjs/pseudo-random -- non-security UI/animation/mock/test randomness
  return `trace_${Date.now().toString(36)}_${Math.random().toString(36).slice(2, 10)}`;
}

/** Gera um novo trace ID (UUID v4 quando disponível). */
export function newTraceId(): string {
  return uuid();
}

let traceDaRota: string | null = null;

/** Definido a cada rota pelo useTraceDaRota, junto com o requestId do logger. */
export function setCurrentTraceId(id: string | null): void {
  traceDaRota = id;
}

/** Trace da rota atual (o mesmo gravado em error_logs); gera um novo se ainda não houver. */
export function currentTraceId(): string {
  return traceDaRota || newTraceId();
}

/** Header padrão para propagação. */
export const TRACE_HEADER_NAME = TRACE_HEADER;
