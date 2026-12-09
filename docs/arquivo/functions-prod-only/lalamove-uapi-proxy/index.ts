import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// Lalamove UAPI Proxy v3-hardened
// verify_jwt=false + x-lalamove-secret header
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let result = 0;
  for(let i = 0; i < a.length; i++)result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return result === 0;
}
function requireWebhookSecret(req) {
  const secret = Deno.env.get('LALAMOVE_WEBHOOK_SECRET');
  if (!secret) return new Response(JSON.stringify({
    error: 'LALAMOVE_WEBHOOK_SECRET not configured'
  }), {
    status: 500,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  const provided = req.headers.get('x-lalamove-secret');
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
function genTraceId() {
  const hex = ()=>Math.random().toString(16).substring(2, 10);
  return `${hex()}${hex()}${hex()}${hex()}.${Math.floor(Math.random() * 999)}.${Date.now()}${Math.floor(Math.random() * 9999999)}`;
}
async function getActiveSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'lalamove').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
function buildUrl(session, method, args = {}, extraParams = {}) {
  const ts = Math.floor(Date.now() / 1000);
  const params = new URLSearchParams({
    _m: method,
    _su: `${Date.now()}${Math.random().toString(36).substring(2, 12)}`,
    _t: ts.toString(),
    device_id: session.device_id,
    version: session.version,
    revision: session.revision,
    device_type: 'web',
    os: 'web',
    hcountry: session.hcountry,
    hlang: session.hlang,
    args: JSON.stringify(args),
    token: session.token,
    is_ep: session.is_ep,
    city_id: session.city_id,
    _traceId: genTraceId()
  });
  for (const [k, v] of Object.entries(extraParams))params.set(k, v);
  return `${session.base_url}/index.php/?${params.toString()}`;
}
function buildHeaders(session) {
  const h = {
    'accept': '*/*',
    'accept-language': 'pt-BR,pt;q=0.9',
    'origin': 'https://web.lalamove.com',
    'referer': 'https://web.lalamove.com/',
    'x-h5-sdkversion': session.x_h5_sdkversion || '4000'
  };
  if (session.x_sign_js) h['x-sign-js'] = session.x_sign_js;
  if (session.x_javascript_fingerprinting) h['x-javascript-fingerprinting'] = session.x_javascript_fingerprinting;
  return h;
}
async function callUAPI(method, args = {}, extraParams = {}) {
  const session = await getActiveSession();
  const url = buildUrl(session, method, args, extraParams);
  const headers = buildHeaders(session);
  const start = Date.now();
  const resp = await fetch(url, {
    method: 'GET',
    headers
  });
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  await touchSession(session.id);
  return {
    method,
    args,
    extraParams,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body,
    tokenPreview: session.token.substring(0, 8) + '...',
    sessionId: session.id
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
  const authError = requireWebhookSecret(req);
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getActiveSession();
      return json({
        ok: true,
        session: {
          id: s.id,
          tokenPreview: s.token.substring(0, 8) + '...',
          device_id: s.device_id,
          username: s.username,
          base_url: s.base_url,
          city_id: s.city_id,
          is_active: s.is_active,
          last_used_at: s.last_used_at,
          last_refreshed_at: s.last_refreshed_at,
          created_at: s.created_at
        },
        ts: new Date().toISOString(),
        version: 'v3-hardened'
      });
    }
    if (action === 'test') {
      const r = await callUAPI('get_user_info');
      return json({
        ok: r.body?.ret === 0,
        ...r,
        ts: new Date().toISOString(),
        version: 'v3-hardened'
      });
    }
    if (action === 'call') {
      const method = url.searchParams.get('method');
      if (!method) return json({
        error: 'Missing ?method= param'
      }, 400);
      let args = {};
      let extraParams = {};
      const argsParam = url.searchParams.get('args');
      if (argsParam) try {
        args = JSON.parse(argsParam);
      } catch  {}
      const epParam = url.searchParams.get('extra_params');
      if (epParam) try {
        extraParams = JSON.parse(epParam);
      } catch  {}
      if (req.method === 'POST') {
        try {
          const body = await req.json();
          if (body.args) args = {
            ...args,
            ...body.args
          };
          if (body.extra_params) extraParams = {
            ...extraParams,
            ...body.extra_params
          };
          if (!body.args && !body.extra_params) args = {
            ...args,
            ...body
          };
        } catch  {}
      }
      return json(await callUAPI(method, args, extraParams));
    }
    if (action === 'update_token') {
      const newToken = url.searchParams.get('token');
      const newSignJs = url.searchParams.get('x_sign_js');
      const newFingerprint = url.searchParams.get('x_fingerprint');
      if (!newToken) return json({
        error: 'Missing ?token= param'
      }, 400);
      const session = await getActiveSession();
      const updates = {
        token: newToken,
        last_refreshed_at: new Date().toISOString()
      };
      if (newSignJs) updates.x_sign_js = newSignJs;
      if (newFingerprint) updates.x_javascript_fingerprinting = newFingerprint;
      const { error } = await sb.from('uapi_sessions').update(updates).eq('id', session.id);
      if (error) throw error;
      const test = await callUAPI('get_user_info');
      return json({
        ok: test.body?.ret === 0,
        message: test.body?.ret === 0 ? 'Token updated and verified!' : 'Token updated but verification failed',
        test,
        ts: new Date().toISOString(),
        version: 'v3-hardened'
      });
    }
    if (action === 'wallet') {
      const r = await callUAPI('wallet_balance');
      const bal = r.body?.data?.balance_fen;
      return json({
        ...r,
        formatted: bal != null ? `R$ ${(bal / 100).toFixed(2)}` : null,
        version: 'v3-hardened'
      });
    }
    if (action === 'user') return json({
      ...await callUAPI('get_user_info'),
      version: 'v3-hardened'
    });
    if (action === 'orders') {
      const page = url.searchParams.get('page') || '1';
      const size = url.searchParams.get('size') || '10';
      const status = url.searchParams.get('status') || '';
      const args = {
        page: parseInt(page),
        page_size: parseInt(size)
      };
      const extra = {};
      if (status) extra.status = status;
      return json({
        ...await callUAPI('order_item_info_history_list', args, extra),
        version: 'v3-hardened'
      });
    }
    if (action === 'vehicles') return json({
      ...await callUAPI('vehicle_list', {}, {
        scene: 'order'
      }),
      version: 'v3-hardened'
    });
    if (action === 'service_areas') return json({
      ...await callUAPI('get_service_area', {}, {
        version: '0'
      }),
      version: 'v3-hardened'
    });
    if (action === 'search_history') return json({
      ...await callUAPI('search_history_list', {
        type: 'address'
      }),
      version: 'v3-hardened'
    });
    return json({
      proxy: 'lalamove-uapi-proxy v3-hardened',
      actions: {
        status: 'Session info',
        test: 'Test token',
        user: 'User profile',
        wallet: 'Wallet balance',
        orders: 'Order history',
        vehicles: 'Vehicle types',
        service_areas: 'Service areas',
        search_history: 'Address history',
        call: 'Generic UAPI call',
        update_token: 'Update credentials'
      },
      auth: 'x-lalamove-secret header required'
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
