/**
 * Registro de consentimento LGPD a partir do WhatsApp (SEGU-077).
 *
 * `crm_consent_audit_logs` só tinha leitor (a ficha do contato) e o registrador
 * manual da UI: quem pedia para sair pelo WhatsApp ("PARAR", "SAIR") continuava
 * sem qualquer fato registrado, e o time não tinha como provar a revogação.
 *
 * A linha é imutável: revogar acrescenta uma linha `revoked`, nunca apaga a
 * autorização anterior.
 */

/** Termos que revogam a comunicação por WhatsApp. Comparação é exata: "não quero
 * perder a promoção" não pode virar revogação por acidente. */
const OPT_OUT_KEYWORDS = [
  "parar",
  "sair",
  "descadastrar",
  "descadastro",
  "remover",
  "cancelar",
  "stop",
  "unsubscribe",
] as const;

/** Minúsculas, sem acento, sem pontuação e com espaços colapsados. */
export function normalizeOptOutText(text: string | null | undefined): string {
  if (!text) return "";
  return text
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, " ")
    .replace(/\s+/g, " ")
    .trim();
}

/** Devolve a palavra-chave encontrada, ou null quando a mensagem não é opt-out. */
export function detectOptOutKeyword(text: string | null | undefined): string | null {
  const normalized = normalizeOptOutText(text);
  if (!normalized) return null;
  return (OPT_OUT_KEYWORDS as readonly string[]).includes(normalized) ? normalized : null;
}

export type OptOutConsentInput = {
  userId: string;
  contactId: string;
  keyword: string;
  instance?: string | null;
  phone?: string | null;
};

export type ConsentAuditRow = {
  user_id: string;
  contact_id: string;
  consent_type: string;
  status: string;
  source: string;
  platform: string;
  ip_address: string | null;
  metadata: Record<string, unknown>;
};

/** Linha de revogação — pura, para poder ser testada sem banco. */
export function buildOptOutConsentRow(input: OptOutConsentInput): ConsentAuditRow {
  return {
    user_id: input.userId,
    contact_id: input.contactId,
    consent_type: "marketing_whatsapp",
    status: "revoked",
    source: "whatsapp_optout",
    platform: "whatsapp",
    ip_address: null,
    metadata: {
      canal: "whatsapp",
      palavra_chave: input.keyword,
      instancia: input.instance ?? null,
      telefone: input.phone ?? null,
      origem: "mensagem_recebida",
    },
  };
}

type ConsentWriter = {
  // O parametro e `never` porque o cliente Supabase (SupabaseClient) tipa `insert` com o
  // registro do banco; receber `unknown` aqui reprovaria o proprio cliente na atribuicao.
  // Quem chama continua obrigado a passar um objeto tipado.
  from: (table: string) => { insert: (row: never) => PromiseLike<{ error: unknown }> };
};

/**
 * Grava a revogação disparada por mensagem recebida, se houver.
 *
 * Concentra detecção e escrita para que o handler do webhook não carregue mais
 * um ramo condicional (a função já batia no limite de complexidade cognitiva do
 * lint). Devolve a palavra-chave registrada, ou null.
 */
export async function registrarOptOutDoWhatsApp(
  supabase: ConsentWriter,
  input: { text: string | null | undefined; userId: string; contactId: string; instance?: string | null; phone?: string | null },
): Promise<string | null> {
  const keyword = detectOptOutKeyword(input.text);
  if (!keyword) return null;
  const { error } = await supabase.from("crm_consent_audit_logs").insert(
    buildOptOutConsentRow({
      userId: input.userId,
      contactId: input.contactId,
      keyword,
      instance: input.instance,
      phone: input.phone,
    }) as never,
  );
  // Pedido de saída não se perde: quem chama devolve a mensagem para a fila e ela é tentada de novo.
  if (error) throw new Error(`Pedido de saída não registrado: ${(error as { message?: string }).message ?? "erro do banco"}`);
  return keyword;
}
