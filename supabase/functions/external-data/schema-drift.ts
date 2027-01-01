import { createClient } from "npm:@supabase/supabase-js@2";
import { ALLOWED_RPCS, ALLOWED_TABLES } from "./tables.ts";

/**
 * INFR-159 — detector de schema drift.
 *
 * A tela /admin/schema-drift e o hook useSchemaDriftAlerts existiam, mas nada
 * gravava em public.schema_drift_alerts: a pagina ficava permanentemente vazia.
 * Este modulo compara o schema real do banco externo (o que a API REST reporta)
 * com o esperado por este codigo (ALLOWED_TABLES / ALLOWED_RPCS) e registra as
 * divergencias na tabela, de onde a tela as le.
 */

// Criado sob demanda: modulo importado em teste nao pode exigir env no topo.
let mainClientCache: unknown = null;
function mainClient(): DriftStore {
  if (!mainClientCache) {
    mainClientCache = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );
  }
  return mainClientCache as DriftStore;
}

/** Forma minima do client usada aqui, para permitir dublê nos testes. */
export interface DriftStore {
  from(table: string): {
    select(columns: string): {
      eq(column: string, value: unknown): {
        limit(n: number): Promise<{ data: { error_type: string; entity_name: string }[] | null; error: { message: string } | null }>;
      };
    };
    insert(rows: Record<string, unknown>[]): Promise<{ error: { message: string } | null }>;
  };
}

export type DriftErrorType = "missing_column" | "missing_table" | "missing_rpc";

export interface DriftFinding {
  error_type: DriftErrorType;
  entity_type: "table" | "rpc";
  entity_name: string;
  error_message: string;
}

interface SwaggerDefinition {
  properties?: Record<string, unknown>;
}

export interface ExternalSchema {
  tables: Map<string, Set<string>>;
  rpcs: Set<string>;
}

/** Le o schema real do banco externo. Tabela sem definicao = sem colunas conhecidas. */
export async function readExternalSchema(
  extUrl: string,
  extKey: string,
  fetchImpl: typeof fetch = fetch,
): Promise<ExternalSchema> {
  const headers = { apikey: extKey, Authorization: `Bearer ${extKey}` };
  const resp = await fetchImpl(`${extUrl}/rest/v1/`, { headers });
  if (!resp.ok) {
    throw new Error(`Introspeccao do banco externo falhou: HTTP ${resp.status}`);
  }
  const swagger = (await resp.json()) as { definitions?: Record<string, SwaggerDefinition> };

  const tables = new Map<string, Set<string>>();
  for (const [name, def] of Object.entries(swagger?.definitions ?? {})) {
    tables.set(name, new Set(Object.keys(def?.properties ?? {})));
  }

  const rpcs = new Set<string>();
  try {
    const rpcResp = await fetchImpl(`${extUrl}/rest/v1/rpc/`, { headers });
    if (rpcResp.ok) {
      const data = await rpcResp.json();
      const names = Array.isArray(data) ? data : Object.keys(data ?? {});
      for (const n of names) rpcs.add(String(n));
    }
  } catch {
    // Sem a lista de RPCs so nao da para checar funcoes; nao invalida o resto.
  }

  return { tables, rpcs };
}

/**
 * Compara o esperado (constantes deste repositorio) com o real.
 * Tabela ausente gera um achado de missing_table (e nao um por coluna, para
 * nao inundar a tela com centenas de linhas da mesma causa).
 */
export function diffSchema(real: ExternalSchema): DriftFinding[] {
  const findings: DriftFinding[] = [];

  for (const table of ALLOWED_TABLES) {
    if (real.tables.has(table)) continue;
    findings.push({
      error_type: "missing_table",
      entity_type: "table",
      entity_name: table,
      error_message: `Tabela "${table}" nao existe no banco externo, mas esta em ALLOWED_TABLES.`,
    });
  }

  for (const rpc of ALLOWED_RPCS) {
    if (real.rpcs.has(rpc)) continue;
    findings.push({
      error_type: "missing_rpc",
      entity_type: "rpc",
      entity_name: rpc,
      error_message: `Funcao RPC "${rpc}" nao existe no banco externo, mas esta em ALLOWED_RPCS.`,
    });
  }

  return findings;
}

/**
 * Grava os achados novos, ignorando o que ja esta registrado e nao resolvido
 * (comparacao por error_type + entity_name), para o cron diario nao duplicar.
 */
export async function persistDrift(
  findings: DriftFinding[],
  client: DriftStore = mainClient(),
): Promise<{ inserted: number; skipped: number; error?: string }> {
  if (findings.length === 0) return { inserted: 0, skipped: 0 };

  const { data: abertos, error: readError } = await client
    .from("schema_drift_alerts")
    .select("error_type, entity_name")
    .eq("resolved", false)
    .limit(1000);

  if (readError) return { inserted: 0, skipped: 0, error: readError.message };

  const existentes = new Set(
    (abertos ?? []).map((a: { error_type: string; entity_name: string }) => `${a.error_type}|${a.entity_name}`),
  );
  const novos = findings.filter((f) => !existentes.has(`${f.error_type}|${f.entity_name}`));
  if (novos.length === 0) return { inserted: 0, skipped: findings.length };

  const { error: insertError } = await client.from("schema_drift_alerts").insert(
    novos.map((f) => ({
      error_type: f.error_type,
      entity_type: f.entity_type,
      entity_name: f.entity_name,
      error_message: f.error_message,
      user_id: null,
    })),
  );

  if (insertError) {
    return { inserted: 0, skipped: findings.length - novos.length, error: insertError.message };
  }
  return { inserted: novos.length, skipped: findings.length - novos.length };
}

/**
 * Executa o scan completo: le o schema real, compara e (opcionalmente) grava.
 * Separado da rota para o index.ts nao crescer e para ser testavel.
 */
export async function runDriftScan(
  extUrl: string,
  extKey: string,
  opts: { dryRun?: boolean; store?: DriftStore; fetchImpl?: typeof fetch } = {},
): Promise<{ tablesChecked: number; rpcsChecked: number; findings: number; inserted: number; skipped: number; persistError?: string }> {
  const real = await readExternalSchema(extUrl, extKey, opts.fetchImpl ?? fetch);
  const findings = diffSchema(real);
  const persist = opts.dryRun
    ? { inserted: 0, skipped: 0 as number }
    : await persistDrift(findings, opts.store ?? mainClient());

  return {
    tablesChecked: real.tables.size,
    rpcsChecked: real.rpcs.size,
    findings: findings.length,
    inserted: persist.inserted,
    skipped: persist.skipped,
    persistError: "error" in persist ? persist.error : undefined,
  };
}
