import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { requireWebhookSecret, corsHeaders } from "./_shared/auth.ts";
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
async function getSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'evolution').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active evolution session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callEvo(path, method = 'GET', body) {
  const s = await getSession();
  const instance = s.api_key; // wpp2
  const resolvedPath = path.replace('{instance}', instance);
  const url = `${s.base_url}${resolvedPath}`;
  const start = Date.now();
  const headers = {
    'apikey': s.api_secret,
    'Content-Type': 'application/json'
  };
  const opts = {
    method,
    headers
  };
  if (body && method !== 'GET') opts.body = JSON.stringify(body);
  const resp = await fetch(url, opts);
  const text = await resp.text();
  let rb;
  try {
    rb = JSON.parse(text);
  } catch  {
    rb = text;
  }
  await touchSession(s.id);
  return {
    api: 'evolution',
    instance,
    path: resolvedPath,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
  };
}
const CORS = {
  ...corsHeaders,
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Content-Type': 'application/json'
};
function json(data, status = 200) {
  return new Response(JSON.stringify(data, null, 2), {
    status,
    headers: CORS
  });
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    status: 204,
    headers: CORS
  });
  // 🔒 HARDENING: Validate webhook secret (constant-time comparison)
  const authError = requireWebhookSecret(req, 'EVOLUTION_WEBHOOK_SECRET', 'x-evolution-secret');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    // == STATUS ==
    if (action === 'status') {
      const r = await callEvo('/instance/connectionState/{instance}');
      const s = await getSession();
      return json({
        proxy: 'evolution-proxy v2.0-hardened',
        instance: s.api_key,
        number: s.device_id,
        profileName: s.username,
        state: r.body?.instance?.state,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callEvo('/instance/connectionState/{instance}');
      return json({
        ok: r.body?.instance?.state === 'open',
        state: r.body?.instance?.state,
        ms: r.ms
      });
    }
    // == INSTANCE ==
    if (action === 'instances') return json(await callEvo('/instance/fetchInstances'));
    if (action === 'instance_info') return json(await callEvo('/instance/fetchInstances?instanceName={instance}'));
    if (action === 'connection') return json(await callEvo('/instance/connectionState/{instance}'));
    if (action === 'qrcode') return json(await callEvo('/instance/connect/{instance}'));
    if (action === 'restart') return json(await callEvo('/instance/restart/{instance}', 'PUT'));
    if (action === 'logout') return json(await callEvo('/instance/logout/{instance}', 'DELETE'));
    // == SEND MESSAGES ==
    if (action === 'send_text') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, text}'
      }, 405);
      const b = await req.json();
      return json(await callEvo('/message/sendText/{instance}', 'POST', {
        number: b.number,
        text: b.text,
        delay: b.delay || 1000
      }));
    }
    if (action === 'send_media') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, mediatype, media, caption?, fileName?}'
      }, 405);
      return json(await callEvo('/message/sendMedia/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_document') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, media (base64/url), fileName, caption?}'
      }, 405);
      return json(await callEvo('/message/sendMedia/{instance}', 'POST', {
        ...await req.json(),
        mediatype: 'document'
      }));
    }
    if (action === 'send_audio') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, audio (base64/url)}'
      }, 405);
      return json(await callEvo('/message/sendWhatsAppAudio/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_location') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, latitude, longitude, name?, address?}'
      }, 405);
      return json(await callEvo('/message/sendLocation/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_contact') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, contact: [{fullName, wuid, phoneNumber}]}'
      }, 405);
      return json(await callEvo('/message/sendContact/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_buttons') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, title, description, footer?, buttons:[{type,buttonId,buttonText}]}'
      }, 405);
      return json(await callEvo('/message/sendButtons/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_list') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, title, description, buttonText, footerText?, sections:[]}'
      }, 405);
      return json(await callEvo('/message/sendList/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_poll') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {number, name, values:[], selectableCount}'
      }, 405);
      return json(await callEvo('/message/sendPoll/{instance}', 'POST', await req.json()));
    }
    if (action === 'send_reaction') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {key:{remoteJid,fromMe,id}, reaction}'
      }, 405);
      return json(await callEvo('/message/sendReaction/{instance}', 'POST', await req.json()));
    }
    // == CHATS ==
    if (action === 'chats') return json(await callEvo('/chat/findChats/{instance}', 'POST', {}));
    if (action === 'messages') {
      const remoteJid = url.searchParams.get('jid');
      if (!remoteJid) return json({
        error: 'Need ?jid=5511999998888@s.whatsapp.net'
      }, 400);
      const count = parseInt(url.searchParams.get('count') || '20');
      return json(await callEvo('/chat/findMessages/{instance}', 'POST', {
        where: {
          key: {
            remoteJid
          }
        },
        limit: count
      }));
    }
    if (action === 'contacts') return json(await callEvo('/chat/findContacts/{instance}', 'POST', {}));
    if (action === 'contact_check') {
      const numbers = url.searchParams.get('numbers');
      if (!numbers) return json({
        error: 'Need ?numbers=5511999998888,5511888887777'
      }, 400);
      return json(await callEvo('/chat/whatsappNumbers/{instance}', 'POST', {
        numbers: numbers.split(',')
      }));
    }
    if (action === 'profile_pic') {
      const number = url.searchParams.get('number');
      if (!number) return json({
        error: 'Need ?number=5511999998888'
      }, 400);
      return json(await callEvo('/chat/fetchProfilePictureUrl/{instance}', 'POST', {
        number
      }));
    }
    // == GROUPS ==
    if (action === 'groups') return json(await callEvo('/group/fetchAllGroups/{instance}?getParticipants=false'));
    if (action === 'group_info') {
      const groupJid = url.searchParams.get('jid');
      if (!groupJid) return json({
        error: 'Need ?jid=GROUP_ID@g.us'
      }, 400);
      return json(await callEvo('/group/findGroupInfos/{instance}', 'POST', {
        groupJid
      }));
    }
    // == PROFILE ==
    if (action === 'profile') return json(await callEvo('/chat/fetchProfile/{instance}', 'POST', {
      number: ''
    }));
    // == LABELS ==
    if (action === 'labels') return json(await callEvo('/label/findLabels/{instance}'));
    // == WEBHOOK CONFIG ==
    if (action === 'webhook_get') return json(await callEvo('/webhook/find/{instance}'));
    if (action === 'webhook_set') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {url, events:[], webhookByEvents}'
      }, 405);
      return json(await callEvo('/webhook/set/{instance}', 'POST', await req.json()));
    }
    // == GENERIC ==
    if (action === 'call') {
      const path = url.searchParams.get('path');
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      if (!path) return json({
        error: 'Need ?path=/instance/...'
      }, 400);
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callEvo(path.includes('{instance}') ? path : path, method, body));
    }
    return json({
      proxy: 'evolution-proxy v2.0-hardened',
      description: 'Proxy for Evolution API v2 — WhatsApp via Baileys',
      auth: 'Header x-evolution-secret required (constant-time validated)',
      instance: {
        name: 'wpp2',
        number: '551146375517',
        profile: 'Promo Brindes',
        chats: 7958,
        integration: 'WHATSAPP-BAILEYS'
      },
      actions: {
        '-- STATUS --': '',
        status: 'Connection state + info',
        test: 'Quick connection test',
        '-- INSTANCE --': '',
        instances: 'List all instances',
        instance_info: 'Detailed wpp2 info',
        connection: 'Connection state',
        qrcode: 'Generate QR code (if disconnected)',
        restart: 'Restart instance',
        logout: 'Disconnect WhatsApp',
        '-- SEND (POST body) --': '',
        send_text: '{number, text} — Text message',
        send_media: '{number, mediatype:image|video|document, media:url|base64, caption?}',
        send_document: '{number, media, fileName, caption?}',
        send_audio: '{number, audio:url|base64} — Voice message (PTT)',
        send_location: '{number, latitude, longitude, name?, address?}',
        send_contact: '{number, contact:[{fullName, wuid, phoneNumber}]}',
        send_buttons: '{number, title, description, buttons:[]}',
        send_list: '{number, title, description, buttonText, sections:[]}',
        send_poll: '{number, name, values:[], selectableCount}',
        send_reaction: '{key:{remoteJid,fromMe,id}, reaction:❤️}',
        '-- CHATS --': '',
        chats: 'List all chats (7958!)',
        messages: '?jid=NUM@s.whatsapp.net&count=20 — Chat messages',
        contacts: 'All WhatsApp contacts',
        contact_check: '?numbers=5511999... — Check if on WhatsApp',
        profile_pic: '?number= — Profile picture URL',
        '-- GROUPS --': '',
        groups: 'List all groups',
        group_info: '?jid=GROUP@g.us',
        '-- OTHER --': '',
        profile: 'Own profile',
        labels: 'WhatsApp labels',
        webhook_get: 'Current webhook config',
        webhook_set: 'POST {url, events}',
        call: '?path=/endpoint/{instance}&http_method=GET — Generic'
      }
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
