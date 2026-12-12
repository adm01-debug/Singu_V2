import { bestEffortWrite } from '../_shared/best-effort-write.ts';

/** Severidades que a coluna query_telemetry.severity conhece (AdminTelemetria filtra por elas). */
export type Severity = 'normal' | 'slow' | 'very_slow' | 'error';

export interface TelemetryInput {
  operation: string;
  table: string;
  durationMs: number;
  /** Não é gravado: a policy de query_telemetry expõe a linha ao próprio usuário (20260721222845). */
  userId?: string | null;
  status: number;
  rpcName?: string | null;
  recordCount?: number | null;
  errorMessage?: string | null;
}

export const LIMITE_LENTO_MS = 2000;
export const LIMITE_MUITO_LENTO_MS = 5000;

export function severityOf(durationMs: number, status: number): Severity {
  if (status >= 500) return 'error';
  if (durationMs >= LIMITE_MUITO_LENTO_MS) return 'very_slow';
  if (durationMs >= LIMITE_LENTO_MS) return 'slow';
  return 'normal';
}

/** Colunas que a tabela realmente tem (20260323120657:2-16); user_id e omitido de proposito. */
export function telemetryRow(input: TelemetryInput) {
  const duracao = Math.max(0, Math.round(input.durationMs));
  return {
    operation: input.operation,
    table_name: input.table,
    rpc_name: input.rpcName ?? null,
    duration_ms: duracao,
    record_count: input.recordCount ?? null,
    severity: severityOf(duracao, input.status),
    error_message: input.errorMessage ?? null,
  };
}

/** Registra a medição sem nunca derrubar a resposta: telemetria não pode virar 500. */
export async function recordTelemetry(
  client: { from: (table: never) => unknown },
  input: TelemetryInput,
): Promise<void> {
  const tabela = client.from('query_telemetry' as never) as {
    insert: (row: ReturnType<typeof telemetryRow>) => PromiseLike<{ error: unknown }>;
  };
  await bestEffortWrite(tabela.insert(telemetryRow(input)), '[external-data] telemetria');
}
