/**
 * Classificacao do destino de reprocessamento da DLQ.
 * Extraido sem Deno.serve para permitir teste unitario.
 */
const TABLE_MAP: Record<string, string> = {
  contact: "contacts", company: "companies", deal: "deals",
  interaction: "interactions", note: "notes",
};

/**
 * Alvo desconhecido nunca pode virar sucesso. A linha fica em quarentena
 * (`failed`) com o motivo, sem inserção e sem nova tentativa automática.
 */
export const MOTIVO_DESTINO_INVALIDO = "Destino do webhook nao permite reprocessamento";
export const MOTIVO_SEM_PROPRIETARIO = "Webhook sem proprietario definido";

export function classificarDestino(
  targetEntity: string,
  createdBy: string | null | undefined,
): { tabela: string } | { motivo: string } {
  const tabela = Object.hasOwn(TABLE_MAP, targetEntity) ? TABLE_MAP[targetEntity] : undefined;
  if (!tabela) return { motivo: MOTIVO_DESTINO_INVALIDO };
  if (typeof createdBy !== "string" || !createdBy.trim()) return { motivo: MOTIVO_SEM_PROPRIETARIO };
  return { tabela };
}
