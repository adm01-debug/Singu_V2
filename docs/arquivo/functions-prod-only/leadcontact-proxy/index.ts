import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// leadcontact-proxy v3-hardened
// verify_jwt=false + x-leadcontact-secret header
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
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'leadcontact').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active leadcontact session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callLC(path, method = 'POST', body) {
  const s = await getSession();
  const url = `${s.base_url}${path}`;
  const start = Date.now();
  const headers = {
    'Content-Type': 'application/json',
    'Cookie': s.token,
    'Origin': 'https://app.leadcontact.ai',
    'Referer': 'https://app.leadcontact.ai/'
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
    api: 'leadcontact',
    path,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    code: rb?.code,
    msg: rb?.msg
  };
}
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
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
  // Security: require x-leadcontact-secret header
  const authError = requireWebhookSecret(req, 'x-leadcontact-secret', 'LEADCONTACT_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getSession();
      const r = await callLC('/api/auth/check_login', 'POST', {
        targetUrl: '',
        checkLinkedin: false
      });
      return json({
        proxy: 'leadcontact-proxy v3-hardened',
        loggedIn: r.body?.data?.login,
        user: s.username,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callLC('/api/auth/check_login', 'POST', {
        targetUrl: '',
        checkLinkedin: false
      });
      const login = r.body?.data?.login;
      if (!login) return json({
        ok: false,
        msg: 'Session expired',
        ms: r.ms
      });
      const r2 = await callLC('/api/contact/search_user', 'POST', {
        publicId: 'williamhgates'
      });
      return json({
        ok: r2.code === 200,
        loggedIn: true,
        testUser: `${r2.body?.data?.firstName} ${r2.body?.data?.lastName}`,
        ms: r.ms + r2.ms
      });
    }
    if (action === 'update_session') {
      const cookies = url.searchParams.get('cookies');
      if (!cookies) return json({
        error: 'Need ?cookies='
      }, 400);
      const s = await getSession();
      await sb.from('uapi_sessions').update({
        token: cookies,
        last_refreshed_at: new Date().toISOString()
      }).eq('id', s.id);
      const r = await callLC('/api/auth/check_login', 'POST', {
        targetUrl: '',
        checkLinkedin: false
      });
      return json({
        ok: r.body?.data?.login === true
      });
    }
    if (action === 'search_user') {
      const publicId = url.searchParams.get('publicId');
      if (!publicId) return json({
        error: 'Need ?publicId='
      }, 400);
      return json(await callLC('/api/contact/search_user', 'POST', {
        publicId
      }));
    }
    if (action === 'search_company') {
      const universalName = url.searchParams.get('universalName') || '';
      const name = url.searchParams.get('name') || '';
      if (!universalName && !name) return json({
        error: 'Need ?universalName= or ?name='
      }, 400);
      return json(await callLC('/api/contact/search_company', 'POST', {
        companyInfo: {
          universalName,
          name
        }
      }));
    }
    if (action === 'search_history') {
      const companyUniversalName = url.searchParams.get('company') || '';
      return json(await callLC('/api/contact/search_history', 'POST', {
        companyUniversalName,
        companyUrl: ''
      }));
    }
    if (action === 'find_emails') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/findEmailAll', 'POST', await req.json()));
    }
    if (action === 'find_phone') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/findPhone', 'POST', await req.json()));
    }
    if (action === 'find_kp') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/findKP', 'POST', await req.json()));
    }
    if (action === 'title_groups') return json(await callLC('/api/contact/getDefaultTitleGroup', 'GET'));
    if (action === 'batch_emails') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/batchFindEmailAll', 'POST', await req.json()));
    }
    if (action === 'batch_phones') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/batchEnrichPhoneAll', 'POST', await req.json()));
    }
    if (action === 'batch_status') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/getBatchInfo', 'POST', await req.json()));
    }
    if (action === 'batch_sync') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callLC('/api/contact/batchSync', 'POST', await req.json()));
    }
    if (action === 'email') {
      const linkedin = url.searchParams.get('linkedin');
      if (!linkedin) return json({
        error: 'Need ?linkedin='
      }, 400);
      return json(await callLC('/api/rest/email/query', 'POST', {
        profileUrl: linkedin
      }));
    }
    if (action === 'phone') {
      const linkedin = url.searchParams.get('linkedin');
      if (!linkedin) return json({
        error: 'Need ?linkedin='
      }, 400);
      return json(await callLC('/api/rest/phone/query', 'POST', {
        profileUrl: linkedin
      }));
    }
    if (action === 'check_login') return json(await callLC('/api/auth/check_login', 'POST', {
      targetUrl: '',
      checkLinkedin: false
    }));
    if (action === 'call') {
      const path = url.searchParams.get('path');
      const method = (url.searchParams.get('http_method') || 'POST').toUpperCase();
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callLC(path, method, body));
    }
    return json({
      proxy: 'leadcontact-proxy v3-hardened',
      auth: 'x-leadcontact-secret header required',
      actions: [
        'status',
        'test',
        'update_session',
        'search_user',
        'search_company',
        'search_history',
        'find_emails',
        'find_phone',
        'find_kp',
        'title_groups',
        'batch_emails',
        'batch_phones',
        'batch_status',
        'batch_sync',
        'email',
        'phone',
        'check_login',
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
