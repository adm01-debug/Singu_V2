import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// comtele-proxy v2-hardened
// verify_jwt=false + x-comtele-secret header
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let result = 0;
  for(let i = 0; i < a.length; i++)result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return result === 0;
}
function requireWebhookSecret(req, headerName, envKey) {
  const secret = Deno.env.get(envKey);
  if (!secret) return new Response(JSON.stringify({
    error: `${envKey} not configured`
  }), {
    status: 500,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  const provided = req.headers.get(headerName);
  if (!provided || !constantTimeEqual(provided, secret)) return new Response(JSON.stringify({
    error: 'Unauthorized'
  }), {
    status: 401,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  return null;
}
async function getSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'comtele').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active comtele session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callComtele(endpoint, method = 'GET', body) {
  const s = await getSession();
  const url = `${s.base_url}/${endpoint}`;
  const start = Date.now();
  const headers = {
    'auth-key': s.api_key,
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
    api: 'comtele',
    endpoint,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    success: rb?.Success ?? null,
    error: rb?.Success === false ? rb?.Message : null
  };
}
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': '*',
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
  // Security: require x-comtele-secret header
  const authError = requireWebhookSecret(req, 'x-comtele-secret', 'COMTELE_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getSession();
      const r = await callComtele('credits');
      return json({
        proxy: 'comtele-proxy v2-hardened',
        credits: r.body?.Object,
        user: s.username,
        sessionId: s.id,
        last_used_at: s.last_used_at,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callComtele('credits');
      return json({
        ok: r.body?.Success === true,
        credits: r.body?.Object,
        ms: r.ms
      });
    }
    if (action === 'credits') return json(await callComtele('credits'));
    if (action === 'send') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {Receivers, Content, Sender?}'
      }, 405);
      return json(await callComtele('send', 'POST', await req.json()));
    }
    if (action === 'send_context') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('sendcontextmessage', 'POST', await req.json()));
    }
    if (action === 'send_group') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('sendcontactmessage', 'POST', await req.json()));
    }
    if (action === 'schedule') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('schedule', 'POST', await req.json()));
    }
    if (action === 'schedule_cancel') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('cancelrequest', 'POST', await req.json()));
    }
    if (action === '2fa_send') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('tokenmanager', 'POST', await req.json()));
    }
    if (action === '2fa_validate') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('tokenmanager', 'PUT', await req.json()));
    }
    if (action === 'report_detailed') {
      const start = url.searchParams.get('start_date') || '';
      const end = url.searchParams.get('end_date') || '';
      return json(await callComtele(`detailedreporting?StartDate=${start}&EndDate=${end}`));
    }
    if (action === 'report_replies') {
      const start = url.searchParams.get('start_date') || '';
      const end = url.searchParams.get('end_date') || '';
      return json(await callComtele(`replyreporting?StartDate=${start}&EndDate=${end}`));
    }
    if (action === 'report_context') {
      const start = url.searchParams.get('start_date') || '';
      const end = url.searchParams.get('end_date') || '';
      return json(await callComtele(`contextreporting?StartDate=${start}&EndDate=${end}`));
    }
    if (action === 'groups') return json(await callComtele('contactgroup'));
    if (action === 'group_get') {
      const name = url.searchParams.get('name');
      if (!name) return json({
        error: 'Need ?name='
      }, 400);
      return json(await callComtele(`contactgroup?id=${encodeURIComponent(name)}`));
    }
    if (action === 'group_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('contactgroup', 'POST', await req.json()));
    }
    if (action === 'group_update') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('contactgroup', 'PUT', await req.json()));
    }
    if (action === 'group_delete') {
      const name = url.searchParams.get('name');
      if (!name) return json({
        error: 'Need ?name='
      }, 400);
      return json(await callComtele(`contactgroup?id=${encodeURIComponent(name)}`, 'DELETE'));
    }
    if (action === 'blacklist') return json(await callComtele('blacklist'));
    if (action === 'blacklist_check') {
      const phone = url.searchParams.get('phone');
      if (!phone) return json({
        error: 'Need ?phone='
      }, 400);
      return json(await callComtele(`blacklist?id=${phone}`));
    }
    if (action === 'blacklist_add') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('blacklist', 'POST', await req.json()));
    }
    if (action === 'blacklist_remove') {
      const phone = url.searchParams.get('phone');
      if (!phone) return json({
        error: 'Need ?phone='
      }, 400);
      return json(await callComtele(`blacklist?id=${phone}`, 'DELETE'));
    }
    if (action === 'url_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('accounturls', 'POST', await req.json()));
    }
    if (action === 'url_get') {
      const code = url.searchParams.get('code');
      if (!code) return json({
        error: 'Need ?code='
      }, 400);
      return json(await callComtele(`accounturls/${code}`));
    }
    if (action === 'url_delete') {
      const code = url.searchParams.get('code');
      if (!code) return json({
        error: 'Need ?code='
      }, 400);
      return json(await callComtele(`accounturls/${code}`, 'DELETE'));
    }
    if (action === 'context_rule_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callComtele('sendingcontextrules', 'POST', await req.json()));
    }
    if (action === 'call') {
      const endpoint = url.searchParams.get('endpoint');
      if (!endpoint) return json({
        error: 'Need ?endpoint='
      }, 400);
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callComtele(endpoint, method, body));
    }
    return json({
      proxy: 'comtele-proxy v2-hardened',
      auth: 'x-comtele-secret header required',
      actions: [
        'status',
        'test',
        'credits',
        'send',
        'send_context',
        'send_group',
        'schedule',
        'schedule_cancel',
        '2fa_send',
        '2fa_validate',
        'report_detailed',
        'report_replies',
        'report_context',
        'groups',
        'group_get',
        'group_create',
        'group_update',
        'group_delete',
        'blacklist',
        'blacklist_check',
        'blacklist_add',
        'blacklist_remove',
        'url_create',
        'url_get',
        'url_delete',
        'context_rule_create',
        'call'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
