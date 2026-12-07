import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2';
import { requireCronSecret, scopedCorsHeaders } from '../_shared/auth.ts';
import { filtroDepoisDoCursor, mapearMensagens, type Cursor, type ZappContato, type ZappMensagem } from './mapear.ts';

/**
 * Copia o histórico de WhatsApp do Zapp Web (banco próprio) para public.whatsapp_messages do Singu.
 * Cron a cada 3 min (x-cron-secret). Lê por cursor (created_at, id), nunca relê; grava só mensagens
 * de telefones que já são contatos do Singu; reenvio não duplica (índice único + ON CONFLICT).
 * O trigger trg_enqueue_bpr_whatsapp enfileira o perfil comportamental de cada contato tocado.
 * Depois, roda o DISC de até DISC_POR_EXECUCAO contatos com mensagens longas recebidas.
 */

const FONTE = 'zapp-web';
const LOTE = 1000;
const LOTE_CONTATOS = 200;
const DISC_POR_EXECUCAO = 3;

function json(data: unknown, status: number, cors: Record<string, string>) {
  return new Response(JSON.stringify(data), { status, headers: { ...cors, 'Content-Type': 'application/json' } });
}

async function lerContatosZapp(zapp: SupabaseClient, ids: string[]): Promise<Map<string, ZappContato>> {
  const mapa = new Map<string, ZappContato>();
  for (let i = 0; i < ids.length; i += LOTE_CONTATOS) {
    const { data, error } = await zapp.from('contacts')
      .select('id, phone, name')
      .in('id', ids.slice(i, i + LOTE_CONTATOS))
      .is('anonymized_at', null);
    if (error) throw new Error(`contatos do Zapp: ${error.code ?? 'erro'}`);
    for (const c of (data ?? []) as ZappContato[]) mapa.set(c.id, c);
  }
  return mapa;
}

async function rodarDisc(admin: SupabaseClient) {
  const { data, error } = await admin.rpc('zapp_disc_pendentes', { p_contatos: DISC_POR_EXECUCAO, p_textos: 20 });
  if (error) throw new Error(`fila DISC: ${error.code ?? 'erro'}`);
  const pendentes = (data ?? []) as Array<{ contact_id: string; user_id: string; ids: string[]; textos: string[] }>;
  let ok = 0;
  let falhas = 0;
  for (const p of pendentes) {
    const { data: resp, error: discError } = await admin.functions.invoke('disc-analyzer', {
      body: { texts: p.textos, contactId: p.contact_id, userId: p.user_id },
    });
    const sucesso = !discError && resp && typeof resp === 'object' && !('error' in resp);
    const { error: marcaError } = await admin.rpc('zapp_disc_concluir', { p_ids: p.ids, p_status: sucesso ? 'done' : 'failed' });
    if (marcaError) throw new Error(`marcar DISC: ${marcaError.code ?? 'erro'}`);
    if (sucesso) ok++;
    else falhas++;
  }
  return { contatos: pendentes.length, ok, falhas };
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response(null, { headers: cors });

  const cronCheck = await requireCronSecret(req);
  if (cronCheck) return cronCheck;

  const zappUrl = Deno.env.get('ZAPP_WEB_SUPABASE_URL');
  const zappKey = Deno.env.get('ZAPP_WEB_SERVICE_ROLE_KEY');
  if (!zappUrl || !zappKey) {
    return json({ error: 'Sincronização desligada: faltam ZAPP_WEB_SUPABASE_URL e ZAPP_WEB_SERVICE_ROLE_KEY' }, 503, cors);
  }

  const admin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const zapp = createClient(zappUrl, zappKey, { auth: { persistSession: false, autoRefreshToken: false } });

  try {
    const { data: cursorRow, error: cursorError } = await admin.from('whatsapp_sync_cursor')
      .select('last_created_at, last_id').eq('source', FONTE).maybeSingle();
    if (cursorError) throw new Error(`cursor: ${cursorError.code ?? 'erro'}`);
    const cursor: Cursor = { last_created_at: cursorRow?.last_created_at ?? null, last_id: cursorRow?.last_id ?? null };

    let consulta = zapp.from('messages')
      .select('id, contact_id, sender, content, caption, message_type, created_at, sender_display_name')
      .not('is_deleted', 'is', true)
      .is('whatsapp_group_id', null)
      .is('anonymized_at', null);
    const filtro = filtroDepoisDoCursor(cursor);
    if (filtro) consulta = consulta.or(filtro);
    const { data: msgs, error: msgsError } = await consulta
      .order('created_at', { ascending: true }).order('id', { ascending: true }).limit(LOTE);
    if (msgsError) throw new Error(`mensagens do Zapp: ${msgsError.code ?? 'erro'}`);

    const lote = (msgs ?? []) as ZappMensagem[];
    let ingestao = { recebidas: 0, casadas: 0, inseridas: 0 };
    if (lote.length > 0) {
      const idsContato = [...new Set(lote.map((m) => m.contact_id).filter((id): id is string => Boolean(id)))];
      const contatos = await lerContatosZapp(zapp, idsContato);
      const linhas = mapearMensagens(lote, contatos);
      if (linhas.length > 0) {
        const { data, error } = await admin.rpc('ingest_zapp_whatsapp_messages', { p_messages: linhas });
        if (error) throw new Error(`ingestão: ${error.code ?? 'erro'}`);
        ingestao = data as typeof ingestao;
      }
      // O cursor só anda depois da gravação confirmada: falha acima relê o mesmo lote na próxima vez.
      const ultima = lote[lote.length - 1];
      const { error: salvaError } = await admin.from('whatsapp_sync_cursor').upsert({
        source: FONTE,
        last_created_at: ultima.created_at,
        last_id: ultima.id,
        last_stats: { lidas: lote.length, ...ingestao },
        updated_at: new Date().toISOString(),
      });
      if (salvaError) throw new Error(`salvar cursor: ${salvaError.code ?? 'erro'}`);
    }

    const disc = await rodarDisc(admin);
    return json({ ok: true, lidas: lote.length, ...ingestao, disc, alcancou_o_fim: lote.length < LOTE }, 200, cors);
  } catch (error) {
    console.error('zapp-messages-sync:', error instanceof Error ? error.message : error);
    return json({ error: 'Falha na sincronização do histórico do Zapp' }, 500, cors);
  }
});
