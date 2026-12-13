import { createClient } from "npm:@supabase/supabase-js@2";

/**
 * Telemetria de consulta do external-data.
 *
 * A tabela public.query_telemetry existia, o painel /admin/telemetria lia dela,
 * mas nenhuma edge gravava: as SLOs de P95 e de 409 do RUNBOOK nunca tiveram
 * fonte. Aqui a gravação entra no caminho da resposta, best-effort e amostrada,
 * porque uma escrita por requisição dobraria o custo do external-data.
 */

export type QueryTelemetrySeverity = "info" | "warn" | "error";

export type QueryTelemetryInput = {
  operation: string;
  tableName?: string | null;
  rpcName?: string | null;
  durationMs: number;
  recordCount?: number | null;
  queryLimit?: number | null;
  queryOffset?: number | null;
  countMode?: string | null;
  severity?: QueryTelemetrySeverity;
  errorMessage?: string | null;
  userId?: string | null;
};

export type QueryTelemetryRow = {
  operation: string;
  table_name: string | null;
  rpc_name: string | null;
  duration_ms: number;
  record_count: number | null;
  query_limit: number | null;
  query_offset: number | null;
  count_mode: string | null;
  severity: QueryTelemetrySeverity;
  error_message: string | null;
  user_id: string | null;
};

const MAX_TEXT = 500;

function clip(value: string | null | undefined): string | null {
  if (value === null || value === undefined) return null;
  return String(value).slice(0, MAX_TEXT);
}

/** Linha pronta para o insert — pura, para poder ser testada sem banco. */
export function buildTelemetryRow(input: QueryTelemetryInput): QueryTelemetryRow {
  const duration = Number.isFinite(input.durationMs) ? Math.max(0, Math.round(input.durationMs)) : 0;
  const severity: QueryTelemetrySeverity = input.severity
    ?? (input.errorMessage ? "error" : duration > 5000 ? "warn" : "info");
  return {
    operation: clip(input.operation) ?? "unknown",
    table_name: clip(input.tableName),
    rpc_name: clip(input.rpcName),
    duration_ms: duration,
    record_count: input.recordCount ?? null,
    query_limit: input.queryLimit ?? null,
    query_offset: input.queryOffset ?? null,
    count_mode: clip(input.countMode),
    severity,
    error_message: clip(input.errorMessage),
    user_id: input.userId ?? null,
  };
}

const DEFAULT_SAMPLE_RATE = 0.1;

/** Taxa de amostragem: 0..1, pela env (inválida cai no padrão de 10%). */
export function telemetrySampleRate(raw = Deno.env.get("QUERY_TELEMETRY_SAMPLE_RATE")): number {
  const n = Number(raw);
  if (!Number.isFinite(n) || n < 0 || n > 1) return DEFAULT_SAMPLE_RATE;
  return n;
}

/**
 * Grava ou não: erro e lentidão sempre entram (são os eventos das SLOs de 5xx e P95
 * degradado); o resto entra na amostragem para não pesar no banco.
 */
export function shouldRecord(row: QueryTelemetryRow, sampleRate: number, random: () => number = Math.random): boolean {
  if (sampleRate <= 0) return row.severity !== "info";
  if (sampleRate >= 1) return true;
  if (row.severity !== "info") return true;
  return random() < sampleRate;
}

/**
 * Contrato mínimo de escrita: o client sem generics tipa a tabela como never[] e o
 * tipo completo varia com a versão do SDK resolvida — só precisamos de from().insert().
 */
export type TelemetrySink = {
  from: (table: string) => { insert: (value: unknown) => PromiseLike<{ error: unknown }> };
};

let cached: TelemetrySink | null = null;

/**
 * Cliente do PRÓPRIO projeto (não do EXTERNAL_SUPABASE_URL): query_telemetry e o
 * painel /admin/telemetria vivem no projeto do Singu. Sem chave de serviço não há
 * telemetria — e nada quebra.
 */
export function getTelemetryClient(): TelemetrySink | null {
  if (cached) return cached;
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) return null;
  cached = createClient(url, key, { auth: { persistSession: false, autoRefreshToken: false } }) as unknown as TelemetrySink;
  return cached;
}

export async function recordQueryTelemetry(
  input: QueryTelemetryInput,
  opts: { client?: TelemetrySink | null; sampleRate?: number; random?: () => number } = {},
): Promise<void> {
  try {
    const row = buildTelemetryRow(input);
    if (!shouldRecord(row, opts.sampleRate ?? telemetrySampleRate(), opts.random)) return;
    const client = opts.client ?? getTelemetryClient();
    if (!client) return;
    const sink = client as TelemetrySink;
    const { error } = await sink.from("query_telemetry").insert(row as never);
    if (error) console.error("query_telemetry_insert_failed", error);
  } catch (error) {
    console.error("query_telemetry_failed", error);
  }
}
