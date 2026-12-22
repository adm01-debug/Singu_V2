/**
 * EDGE-190: dead letter queue do webhook da Evolution.
 * Sem isso, evento que falha na gravacao se perde quando a Evolution desiste do retry.
 */
import type { SupabaseAdminClient } from "./helpers.ts";

export const MOTIVO_SEM_CHAVE = "Evento sem chave de idempotencia";

/** Chave do evento para nao reprocessar/duplicar a mesma linha da fila. */
export function chaveDeIdempotencia(event: string, instance: string, payload: unknown): string {
  const data = payload && typeof payload === "object" && "data" in payload
    ? (payload as { data?: unknown }).data
    : undefined;
  const dados = (Array.isArray(data) ? data[0] : data) as Record<string, unknown> | undefined;
  const chave = dados?.key as Record<string, unknown> | undefined;
  const id = [chave?.id, dados?.id, dados?.callId]
    .find(valor => typeof valor === "string" && valor.trim()) as string | undefined;
  const telefone = typeof chave?.remoteJid === "string" ? chave.remoteJid : typeof dados?.from === "string" ? dados.from : "";
  // Estado/status faz parte da chave: updates da mesma mensagem (DELIVERY_ACK,
  // READ) e chamadas com o mesmo id sao eventos distintos.
  const update = dados?.update as Record<string, unknown> | undefined;
  const estado = [dados?.state, dados?.status, update?.status]
    .find(valor => typeof valor === "string" && valor.trim()) as string | undefined;
  const sufixo = estado ? `:${estado}` : "";
  if (id?.trim()) return `${event}:${instance}:${id}${sufixo}`;
  if (telefone) return `${event}:${instance}:${(chave?.fromMe ? "out" : "in")}:${telefone}${sufixo}`;
  if (estado) return `${event}:${instance}:${estado}`;
  // Payload sem identificador estavel: dedupe pelo conteudo para o retry da
  // Evolution nao abrir varias linhas iguais.
  const canonico = JSON.stringify(dados ?? payload);
  let hash = 0;
  for (let i = 0; i < canonico.length; i++) hash = (Math.imul(31, hash) + canonico.charCodeAt(i)) | 0;
  return `${event}:${instance}:h${(hash >>> 0).toString(36)}:${canonico.length}`;
}

/**
 * Grava o payload na fila. Best effort: a resposta original do webhook nao pode
 * mudar por causa da fila, mas a falha aparece no log para investigacao.
 */
export async function enfileirarFalha(
  supabase: SupabaseAdminClient,
  entrada: { event: string; instance: string; userId: string | null; payload: unknown; motivo: string; origem?: string },
): Promise<void> {
  const dedupe_key = chaveDeIdempotencia(entrada.event, entrada.instance, entrada.payload);
  // Ja existe linha ativa com a mesma chave (retry da Evolution): nao duplica.
  const { data: ativas, error: consultaError } = await supabase.from("evolution_webhook_dlq")
    .select("id").eq("dedupe_key", dedupe_key).in("status", ["pending", "processing"]).limit(1);
  if (consultaError) console.error("evolution-webhook: falha ao consultar a DLQ", consultaError.message);
  if (!consultaError && Array.isArray(ativas) && ativas.length > 0) return;

  const { error } = await supabase.from("evolution_webhook_dlq").insert({
    event: entrada.event,
    instance_name: entrada.instance,
    user_id: entrada.userId,
    dedupe_key,
    payload: entrada.payload as Record<string, unknown>,
    origem: entrada.origem ?? "webhook",
    last_error: entrada.motivo,
  });
  // Corrida com outro retry: o indice unico parcial decide por nos.
  if (error && error.code !== "23505") {
    console.error("evolution-webhook: falha ao enfileirar evento na DLQ", error.message);
  }
}
