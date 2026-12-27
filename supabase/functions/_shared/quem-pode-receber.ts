/**
 * Quem não pode receber mensagem comercial por este canal, com o motivo (migration 20270101210000).
 * Falha fechada: sem resposta do banco, quem chama não envia.
 */
export type CanalDeEnvio = "email" | "whatsapp" | "sms";

const LOTE = 500;

type ClienteRpc = {
  rpc: (fn: string, args: Record<string, unknown>) => PromiseLike<{ data: unknown; error: { message: string } | null }>;
};

export async function bloqueadosParaEnvio(cliente: ClienteRpc, contatos: string[], canal: CanalDeEnvio): Promise<Map<string, string>> {
  const bloqueados = new Map<string, string>();
  const ids = [...new Set(contatos)];
  for (let i = 0; i < ids.length; i += LOTE) {
    const { data, error } = await cliente.rpc("contatos_bloqueados_para_envio", { p_contact_ids: ids.slice(i, i + LOTE), p_canal: canal });
    if (error) throw new Error(`Falha ao conferir quem pode receber: ${error.message}`);
    if (!Array.isArray(data)) throw new Error("Falha ao conferir quem pode receber: resposta inesperada");
    for (const linha of data as { contact_id: string; motivo: string }[]) bloqueados.set(linha.contact_id, linha.motivo);
  }
  return bloqueados;
}
