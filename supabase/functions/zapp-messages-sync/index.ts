import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2';
import { requireCronSecret, scopedCorsHeaders } from '../_shared/auth.ts';
import { AI_CHAT_URL, aiKey, aiModel, fetchAI } from '../_shared/fetch-utils.ts';
import { filtroDepoisDoCursor, mapearMensagens, type Cursor, type LinhaIngestao, type ZappContato, type ZappMensagem } from './mapear.ts';
import { detectOptOutKeyword, registrarOptOutDoWhatsApp } from '../_shared/consent-log.ts';
import { INSTRUCAO_TRIAGEM, lerRespostaTriagem, type RespostaTriagem } from './triagem.ts';

/**
 * Copia o histórico de WhatsApp do Zapp Web (banco próprio) para public.whatsapp_messages do Singu.
 * Cron a cada 3 min (x-cron-secret). Lê por cursor (created_at, id), nunca relê; número que ninguém
 * conhece vira contato pendente (ou já ligado à empresa); reenvio não duplica (índice único + ON CONFLICT).
 * O trigger trg_enqueue_bpr_whatsapp enfileira o perfil comportamental de cada contato tocado.
 * Depois, a IA sugere o papel de até TRIAGEM_POR_EXECUCAO contatos pendentes e roda o DISC de até
 * DISC_POR_EXECUCAO contatos com mensagens longas recebidas.
 */

const FONTE = 'zapp-web';
const LOTE = 1000;
const LOTE_CONTATOS = 200;
const DISC_POR_EXECUCAO = 3;
const TRIAGEM_POR_EXECUCAO = 3;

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

/** "PARAR" recebido pelo Zapp vira pedido de saída, igual ao que chega pela Evolution. Roda antes de salvar o cursor:
 *  se falhar, a próxima rodada relê o lote. */
async function registrarPedidosDeSaida(admin: SupabaseClient, linhas: LinhaIngestao[]) {
  const pedidos = new Map(linhas.filter((l) => !l.from_me && l.message_type === 'text' && detectOptOutKeyword(l.content))
    .map((l) => [l.zapp_message_id, l]));
  if (pedidos.size === 0) return;
  const { data, error } = await admin.from('whatsapp_messages').select('message_id, contact_id, user_id')
    .eq('instance_name', 'zapp-web').in('message_id', [...pedidos.keys()]);
  if (error) throw new Error(`pedidos de saída: ${error.code ?? 'erro'}`);
  for (const m of (data ?? []) as Array<{ message_id: string; contact_id: string | null; user_id: string | null }>) {
    if (!m.contact_id || !m.user_id) continue;
    const { content, phone } = pedidos.get(m.message_id)!;
    await registrarOptOutDoWhatsApp(admin, { text: content, userId: m.user_id, contactId: m.contact_id, instance: 'zapp-web', phone });
  }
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

async function perguntarPapel(trecho: string): Promise<RespostaTriagem | null> {
  try {
    const resp = await fetchAI(AI_CHAT_URL, {
      method: 'POST',
      headers: { Authorization: `Bearer ${aiKey()}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: aiModel(),
        thinking: { type: 'disabled' },
        response_format: { type: 'json_object' },
        temperature: 0,
        max_tokens: 400,
        messages: [
          { role: 'system', content: INSTRUCAO_TRIAGEM },
          { role: 'user', content: trecho },
        ],
      }),
    }, { functionName: 'zapp-triagem-cadastro' });
    if (!resp.ok) return null;
    const corpo = await resp.json() as { choices?: Array<{ message?: { content?: unknown } }> };
    return lerRespostaTriagem(corpo.choices?.[0]?.message?.content);
  } catch {
    return null; // tempo esgotado ou rede: triagem_registrar(null) agenda nova tentativa
  }
}

/** Papel de quem chegou sozinho. Falha aqui não derruba a cópia das mensagens. */
async function rodarTriagem(admin: SupabaseClient) {
  if (!aiKey()) return { ligada: false };
  const { data, error } = await admin.rpc('triagem_pendentes', { p_limit: TRIAGEM_POR_EXECUCAO });
  if (error) {
    // PGRST202: a migration do funil ainda não foi aplicada neste banco.
    if (error.code !== 'PGRST202') console.error('zapp-messages-sync triagem:', error.code ?? 'erro');
    return { ligada: false };
  }
  const pendentes = (data ?? []) as Array<{ contact_id: string; trecho: string; ate: string }>;
  const estados = await Promise.all(pendentes.map(async (p) => {
    const resposta = await perguntarPapel(p.trecho);
    const { data: estado, error: gravaError } = await admin.rpc('triagem_registrar', {
      p_contact_id: p.contact_id, p_ia: resposta, p_ate: p.ate,
    });
    if (gravaError) console.error('zapp-messages-sync triagem:', gravaError.code ?? 'erro');
    return gravaError ? 'erro' : (estado as string | null);
  }));
  return {
    ligada: true,
    contatos: pendentes.length,
    aplicados: estados.filter((e) => e === 'aplicado').length,
    sugeridos: estados.filter((e) => e === 'sugerido').length,
  };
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
    let ingestao: { recebidas: number; casadas: number; inseridas: number; contatos_criados?: number } = {
      recebidas: 0, casadas: 0, inseridas: 0,
    };
    if (lote.length > 0) {
      const idsContato = [...new Set(lote.map((m) => m.contact_id).filter((id): id is string => Boolean(id)))];
      const contatos = await lerContatosZapp(zapp, idsContato);
      const linhas = mapearMensagens(lote, contatos);
      if (linhas.length > 0) {
        const { data, error } = await admin.rpc('ingest_zapp_whatsapp_messages', { p_messages: linhas });
        if (error) throw new Error(`ingestão: ${error.code ?? 'erro'}`);
        ingestao = data as typeof ingestao;
        await registrarPedidosDeSaida(admin, linhas);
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

    const triagem = await rodarTriagem(admin);
    const disc = await rodarDisc(admin);
    return json({ ok: true, lidas: lote.length, ...ingestao, triagem, disc, alcancou_o_fim: lote.length < LOTE }, 200, cors);
  } catch (error) {
    console.error('zapp-messages-sync:', error instanceof Error ? error.message : error);
    return json({ error: 'Falha na sincronização do histórico do Zapp' }, 500, cors);
  }
});
