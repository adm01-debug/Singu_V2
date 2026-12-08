import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

/**
 * EF-6: janela de claim. Durante ela, outra execucao ve `next_action_at` no futuro
 * e nao pega a mesma linha. Se o processo morrer, a propria janela devolve a linha
 * para a fila no tick seguinte.
 */
export const CLAIM_PREFIX_MINUTES = 10;

export type ClaimableRow = { id: string; next_action_at: string | null };

/**
 * Claim otimista de linhas vencidas por CAS em `next_action_at`.
 *
 * Sem ele, duas invocacoes simultaneas (cron + reprocessamento manual) liam as mesmas
 * linhas e enviavam a mesma mensagem duas vezes. O UPDATE condicional so afeta quem
 * ainda tem o valor do snapshot; o que nao afetou fica fora do lote.
 *
 * Devolve as linhas ja com o valor do claim, para `releaseClaim` restaurar exatamente ele.
 */
export async function claimDueRows<Row extends ClaimableRow>(
  supabase: SupabaseClient,
  table: string,
  rows: Row[],
): Promise<Row[]> {
  if (rows.length === 0) return [];
  const claimedAt = new Date(Date.now() + CLAIM_PREFIX_MINUTES * 60_000).toISOString();
  const results = await Promise.all(rows.map(async (row) => {
    let update = supabase
      .from(table)
      .update({ next_action_at: claimedAt })
      .eq("id", row.id)
      .eq("status", "active");
    update = row.next_action_at === null ? update.is("next_action_at", null) : update.eq("next_action_at", row.next_action_at);
    const { data, error } = await update.select("id").maybeSingle();
    if (error) throw error;
    return data ? { ...row, next_action_at: claimedAt } : null;
  }));
  return results.filter((row) => row !== null) as Row[];
}

/**
 * Devolve o claim das linhas que nao foram processadas (nenhum grupo as regravou),
 * restaurando o valor que elas tinham no snapshot do claim.
 */
export async function releaseClaim<Row extends ClaimableRow>(
  supabase: SupabaseClient,
  table: string,
  rows: Row[],
  doneIds: Set<string>,
): Promise<void> {
  const pendentes = rows.filter((row) => !doneIds.has(row.id));
  if (pendentes.length === 0) return;
  await Promise.all(pendentes.map(async (row) => {
    const { error } = await supabase
      .from(table)
      .update({ next_action_at: row.next_action_at })
      .eq("id", row.id);
    if (error) console.error(`Falha ao liberar claim de ${table}/${row.id}:`, error.message);
  }));
}
