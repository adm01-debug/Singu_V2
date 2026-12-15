import { createClient } from "npm:@supabase/supabase-js@2";

/**
 * Kill switch por integracao, sem deploy.
 *
 * `public.feature_flags` (name TEXT PK, enabled BOOLEAN) ja existe com UI de admin em
 * `/admin/feature-flags`, mas nenhuma edge de integracao lia a flag: desligar por SQL
 * nao parava nada. O nome da flag segue `integration.<nome>` (ex.: `integration.firecrawl`).
 *
 * Fail-open de proposito: flag ausente, tabela sem permissao ou erro de leitura mantem a
 * integracao ligada. Uma falha de banco nao pode derrubar ingestao nem enriquecimento —
 * a flag existe para desligar de proposito, nao para ser um novo ponto de falha.
 */
export const FLAG_PREFIX = "integration.";

type FlagsClient = {
  from: (table: string) => {
    select: (columns: string) => {
      eq: (column: string, value: string) => {
        maybeSingle: () => PromiseLike<{
          data: { enabled?: boolean } | null;
          error: unknown;
        }>;
      };
    };
  };
};

function defaultClient(): FlagsClient | null {
  try {
    const url = Deno.env.get("SUPABASE_URL");
    const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !key) return null;
    return createClient(url, key, {
      auth: { persistSession: false, autoRefreshToken: false },
    }) as unknown as FlagsClient;
  } catch {
    // Sem --allow-env (testes unitarios) ou env incompleto: fail-open.
    return null;
  }
}

export async function integrationEnabled(
  name: string,
  client?: FlagsClient | null,
): Promise<boolean> {
  const flags = client ?? defaultClient();
  if (!flags) return true;
  try {
    const { data, error } = await flags
      .from("feature_flags")
      .select("enabled")
      .eq("name", `${FLAG_PREFIX}${name}`)
      .maybeSingle();
    if (error) return true;
    return data?.enabled !== false;
  } catch {
    return true;
  }
}
