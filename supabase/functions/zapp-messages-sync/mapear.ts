// Regras puras da sincronização Zapp Web -> Singu (testáveis sem rede).

export interface ZappMensagem {
  id: string;
  contact_id: string | null;
  sender: string | null;
  content: string | null;
  caption: string | null;
  message_type: string | null;
  created_at: string;
  sender_display_name: string | null;
}

export interface ZappContato {
  id: string;
  phone: string | null;
  name: string | null;
}

export interface LinhaIngestao {
  zapp_message_id: string;
  phone: string;
  from_me: boolean;
  message_type: string;
  content: string;
  sender_name: string | null;
  sent_at: string;
}

export interface Cursor {
  last_created_at: string | null;
  last_id: string | null;
}

const ROTULO_MIDIA: Record<string, string> = {
  image: '[Imagem]',
  video: '[Vídeo]',
  audio: '[Áudio]',
  document: '[Documento]',
  sticker: '[Figurinha]',
  location: '[Localização]',
  contact: '[Contato]',
};

/** Filtro keyset do PostgREST: tudo depois de (created_at, id). O fuso vai como `Z`, sem `+`: conforme
 *  a versão do supabase-js, o `+` cru vira espaço ou o encodado é encodado de novo, e o Postgres
 *  rejeita o timestamp com 22007, travando o sync no cursor salvo. */
export function filtroDepoisDoCursor(cursor: Cursor): string | null {
  if (!cursor.last_created_at || !cursor.last_id) return null;
  const ts = `"${cursor.last_created_at.replace(/\+00:?00$/, 'Z')}"`;
  return `created_at.gt.${ts},and(created_at.eq.${ts},id.gt.${cursor.last_id})`;
}

/** Converte as mensagens do Zapp no formato de public.ingest_zapp_whatsapp_messages.
 *  Mensagem sem contato, sem telefone ou sem conteúdo útil fica de fora. */
export function mapearMensagens(msgs: ZappMensagem[], contatos: Map<string, ZappContato>): LinhaIngestao[] {
  const linhas: LinhaIngestao[] = [];
  for (const m of msgs) {
    const contato = m.contact_id ? contatos.get(m.contact_id) : undefined;
    const phone = (contato?.phone ?? '').replace(/\D/g, '');
    if (!contato || phone.length < 10) continue;
    const tipo = m.message_type ?? 'text';
    const texto = (m.content ?? '').trim() || (m.caption ?? '').trim() || ROTULO_MIDIA[tipo] || '';
    if (!texto) continue;
    const fromMe = m.sender === 'agent';
    linhas.push({
      zapp_message_id: m.id,
      phone,
      from_me: fromMe,
      message_type: tipo,
      content: texto,
      sender_name: fromMe ? (m.sender_display_name ?? null) : (contato.name ?? m.sender_display_name ?? null),
      sent_at: m.created_at,
    });
  }
  return linhas;
}
