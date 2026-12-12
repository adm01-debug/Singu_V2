/**
 * Classificacao do destino de reprocessamento da DLQ.
 * Extraido sem Deno.serve para permitir teste unitario.
 */
// `notes` nao existe em public (so _dormant.notes), entao um webhook de nota
// falhava sempre com "relation does not exist". O destino real e contact_notes.
const TABLE_MAP: Record<string, string> = {
  contact: "contacts", company: "companies", deal: "deals",
  interaction: "interactions", note: "contact_notes",
};

/**
 * Alvo desconhecido nunca pode virar sucesso. A linha fica em quarentena
 * (`failed`) com o motivo, sem inserção e sem nova tentativa automática.
 */
export const MOTIVO_DESTINO_INVALIDO = "Destino do webhook nao permite reprocessamento";
export const MOTIVO_SEM_PROPRIETARIO = "Webhook sem proprietario definido";
/** EF-8: sem dados reais nao ha o que gravar — nunca marcar como sucesso. */
export const MOTIVO_PAYLOAD_INVALIDO = "Payload do webhook vazio ou invalido";

/** `true` quando o payload nao tem campos aproveitaveis para inserir. */
export function payloadInvalido(payload: unknown): boolean {
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) return true;
  return Object.keys(payload as Record<string, unknown>).length === 0;
}

export function classificarDestino(
  targetEntity: string,
  createdBy: string | null | undefined,
): { tabela: string } | { motivo: string } {
  const tabela = Object.hasOwn(TABLE_MAP, targetEntity) ? TABLE_MAP[targetEntity] : undefined;
  if (!tabela) return { motivo: MOTIVO_DESTINO_INVALIDO };
  if (typeof createdBy !== "string" || !createdBy.trim()) return { motivo: MOTIVO_SEM_PROPRIETARIO };
  return { tabela };
}
