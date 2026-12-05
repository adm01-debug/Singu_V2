// EF-7: a paginacao de contatos usava `.range()` sem `order by`. O Postgres nao
// garante ordem entre consultas, entao uma base com mais de 1000 contatos podia
// repetir linhas de uma pagina na seguinte e pular outras: destinatarios nunca
// entravam na campanha. A ordem agora vem do chamador (`id`) e o filtro keyset
// evita depender de offset.
//
// Deduplicacao por telefone (indice unico campaign_id + phone_number), opt-out
// e chunking sao puros para poderem ser testados sem banco.

export const TAMANHO_PAGINA = 1000;
export const TAMANHO_LOTE_INSERT = 500;

export type ContatoSms = {
  id: string;
  first_name: string | null;
  last_name: string | null;
  phone: string | null;
  whatsapp: string | null;
};

export type LinhaDestinatario = {
  campaign_id: string;
  user_id: string;
  contact_id: string;
  phone_number: string;
  phone: string;
  status: string;
};

export function normalizarTelefone(raw: string): string | null {
  const digits = raw.replace(/\D/g, "");
  if (digits.length < 10) return null;
  if (digits.startsWith("55")) return `+${digits}`;
  if (digits.length === 10 || digits.length === 11) return `+55${digits}`;
  return `+${digits}`;
}

/** Monta as linhas de destinatario, sem telefone repetido nem opt-out. */
export function montarDestinatarios(
  contatos: readonly ContatoSms[],
  optOuts: readonly string[],
  campaignId: string,
  userId: string,
): LinhaDestinatario[] {
  const optadosFora = new Set(optOuts);
  const telefonesUsados = new Set<string>();
  const linhas: LinhaDestinatario[] = [];
  for (const c of contatos) {
    const raw = c.phone || c.whatsapp;
    if (!raw) continue;
    const phone = normalizarTelefone(raw);
    if (!phone || optadosFora.has(phone) || telefonesUsados.has(phone)) continue;
    telefonesUsados.add(phone);
    linhas.push({
      campaign_id: campaignId,
      user_id: userId,
      contact_id: c.id,
      phone_number: phone,
      phone,
      status: "pending",
    });
  }
  return linhas;
}

/** Chunking dos upserts: 1001 destinatarios num insert unico passam do limite util. */
export function emLotes<T>(itens: readonly T[], tamanho = TAMANHO_LOTE_INSERT): T[][] {
  const lotes: T[][] = [];
  for (let i = 0; i < itens.length; i += tamanho) lotes.push(itens.slice(i, i + tamanho));
  return lotes;
}
