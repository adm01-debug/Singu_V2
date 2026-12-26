/**
 * G23 — consumidor de `crm_automation_reprocess_queue`.
 *
 * Cada item aponta para uma execução do crm-automation-monitor que falhou;
 * reprocessar é recalcular as métricas de relacionamento do mesmo contato.
 * O resultado fica no item da fila (a execução original não é reescrita).
 */

const LOTE = 20;
/** Reserva do item: se a função morrer no meio, ele volta depois disto. */
const RESERVA_MS = 25 * 60 * 1000;
const FILA = "crm_automation_reprocess_queue";

interface Item {
  id: string;
  log_id: string;
  retry_count: number | null;
  max_retries: number | null;
}

export interface ResumoReprocesso {
  processados: number;
  sucesso: number;
  falha: number;
}

// deno-lint-ignore no-explicit-any
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
async function reexecutar(supabase: any, logId: string): Promise<void> {
  const { data: log, error } = await supabase
    .from("crm_automation_logs").select("user_id, contact_id").eq("id", logId).maybeSingle();
  if (error) throw error;
  if (!log?.contact_id) throw new Error("Execução sem contato vinculado");

  const { data: contato, error: contatoError } = await supabase
    .from("contacts").select("id").eq("id", log.contact_id).eq("user_id", log.user_id).maybeSingle();
  if (contatoError) throw contatoError;
  if (!contato) throw new Error("Contato não encontrado");

  const { error: rpcError } = await supabase
    .rpc("calculate_relationship_metrics_for_contact", { p_contact_id: log.contact_id });
  if (rpcError) throw rpcError;
}

// deno-lint-ignore no-explicit-any
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
async function atualizar(supabase: any, id: string, dados: Record<string, unknown>): Promise<void> {
  const { error } = await supabase.from(FILA).update(dados).eq("id", id);
  if (error) throw error;
}

export async function processarFilaReprocessoCrm(
  // deno-lint-ignore no-explicit-any
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
  supabase: any,
  agora: Date = new Date(),
): Promise<ResumoReprocesso> {
  const agoraIso = agora.toISOString();
  const proximaTentativa = new Date(agora.getTime() + RESERVA_MS).toISOString();
  const resumo: ResumoReprocesso = { processados: 0, sucesso: 0, falha: 0 };

  const { data: itens, error } = await supabase
    .from(FILA)
    .select("id, log_id, retry_count, max_retries")
    .in("status", ["pending", "retrying"])
    .lte("next_retry_at", agoraIso)
    .order("next_retry_at")
    .limit(LOTE);
  if (error) throw error;

  for (const item of (itens ?? []) as Item[]) {
    const tentativa = (item.retry_count ?? 0) + 1;
    const maximo = item.max_retries ?? 3;

    // Reserva condicional: outra invocação simultânea não pega o mesmo item.
    const { data: reservado, error: reservaError } = await supabase
      .from(FILA)
      .update({ status: "retrying", retry_count: tentativa, next_retry_at: proximaTentativa })
      .eq("id", item.id)
      .lte("next_retry_at", agoraIso)
      .select("id");
    if (reservaError) throw reservaError;
    if (!reservado?.length) continue;
    resumo.processados += 1;

    try {
      // Só passa do máximo quem ficou preso em "retrying" (função interrompida).
      if (tentativa > maximo) throw new Error("Tentativas esgotadas");
      await reexecutar(supabase, item.log_id);
      await atualizar(supabase, item.id, { status: "success", last_error: null });
      resumo.sucesso += 1;
    } catch (err) {
      const mensagem = (err as { message?: string })?.message ?? String(err);
      await atualizar(supabase, item.id, {
        status: tentativa >= maximo ? "failed" : "pending",
        last_error: mensagem.slice(0, 500),
      });
      resumo.falha += 1;
    }
  }

  return resumo;
}
