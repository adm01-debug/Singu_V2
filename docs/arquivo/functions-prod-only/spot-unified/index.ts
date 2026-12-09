import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// spot-unified v2-hardened
// verify_jwt=false + x-spot-secret header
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
async function getSession(provider) {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', provider).eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active ${provider} session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
let cachedToken = null;
let tokenExpiry = 0;
async function getSpotToken() {
  if (cachedToken && Date.now() < tokenExpiry) return cachedToken;
  const s = await getSession('spot_oficial');
  const resp = await fetch(`${s.base_url}/AuthenticateClient?accessKey=${s.api_secret}`, {
    method: 'GET'
  });
  const data = await resp.json();
  if (!data.Token) throw new Error(`SPOT auth failed: ${data.ErrorMessage || 'No token'}`);
  cachedToken = data.Token;
  tokenExpiry = Date.now() + 30 * 60 * 1000;
  await touchSession(s.id);
  return cachedToken;
}
async function callSpotAPI(endpoint, params = {}) {
  const token = await getSpotToken();
  const s = await getSession('spot_oficial');
  const qs = new URLSearchParams({
    token,
    ...params
  });
  const url = `${s.base_url}/${endpoint}?${qs.toString()}`;
  const start = Date.now();
  const resp = await fetch(url);
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  await touchSession(s.id);
  return {
    api: 'spot_oficial',
    endpoint,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body,
    sessionId: s.id,
    count: body?.Count ?? (Array.isArray(body) ? body.length : null),
    error: body?.ErrorCode ? {
      code: body.ErrorCode,
      message: body.ErrorMessage
    } : null
  };
}
let portalSession = null;
let portalSessionExpiry = 0;
async function getPortalSession() {
  if (portalSession && Date.now() < portalSessionExpiry) return portalSession;
  const s = await getSession('spot_portal');
  const loginUrl = `${s.base_url}/pt/area-reservada/login/`;
  const formData = new URLSearchParams({
    username: s.username,
    password: s.token
  });
  const resp = await fetch(loginUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded'
    },
    body: formData.toString(),
    redirect: 'manual'
  });
  const cookies = resp.headers.get('set-cookie') || '';
  const match = cookies.match(/PHPSESSID=([^;]+)/);
  if (!match) throw new Error('Portal login failed: no PHPSESSID');
  portalSession = match[1];
  portalSessionExpiry = Date.now() + 20 * 60 * 1000;
  await touchSession(s.id);
  return portalSession;
}
async function callPortalAjax(path, method = 'POST', formParams = {}) {
  const sessionId = await getPortalSession();
  const s = await getSession('spot_portal');
  const url = `${s.base_url}${path}`;
  const start = Date.now();
  const headers = {
    'Cookie': `PHPSESSID=${sessionId}`,
    'X-Requested-With': 'XMLHttpRequest'
  };
  if (method === 'GET') {
    const qs = new URLSearchParams(formParams);
    const finalUrl = Object.keys(formParams).length ? `${url}?${qs.toString()}` : url;
    const resp = await fetch(finalUrl, {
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
    return {
      api: 'spot_portal',
      path,
      httpCode: resp.status,
      ms: Date.now() - start,
      bytes: text.length,
      body
    };
  } else {
    headers['Content-Type'] = 'application/x-www-form-urlencoded';
    const body = new URLSearchParams(formParams).toString();
    const resp = await fetch(url, {
      method,
      headers,
      body
    });
    const text = await resp.text();
    let rb;
    try {
      rb = JSON.parse(text);
    } catch  {
      rb = text;
    }
    return {
      api: 'spot_portal',
      path,
      httpCode: resp.status,
      ms: Date.now() - start,
      bytes: text.length,
      body: rb
    };
  }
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
  // Security: require x-spot-secret header
  const authError = requireWebhookSecret(req, 'x-spot-secret', 'SPOT_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      let oficial = null, portal = null;
      try {
        const s = await getSession('spot_oficial');
        oficial = {
          ok: true,
          id: s.id,
          clientId: s.api_key,
          accessKeyPreview: s.api_secret?.substring(0, 6) + '...',
          last_used_at: s.last_used_at
        };
      } catch (e) {
        oficial = {
          ok: false,
          error: e.message
        };
      }
      try {
        const s = await getSession('spot_portal');
        portal = {
          ok: true,
          id: s.id,
          user: s.username,
          last_used_at: s.last_used_at
        };
      } catch (e) {
        portal = {
          ok: false,
          error: e.message
        };
      }
      return json({
        proxy: 'spot-unified v2-hardened',
        oficial,
        portal,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString()
      };
      try {
        const token = await getSpotToken();
        const r = await callSpotAPI('ValidateSession');
        results.oficial = {
          ok: r.body?.Status === 1,
          ms: r.ms,
          tokenPreview: token.substring(0, 8) + '...'
        };
      } catch (e) {
        results.oficial = {
          ok: false,
          error: e.message
        };
      }
      try {
        const r = await callPortalAjax('/pt/catalogo/catalogo.ajax.php', 'POST', {
          method: 'getSemaforo',
          prod: '1',
          qtd: '1'
        });
        results.portal = {
          ok: r.httpCode === 200,
          ms: r.ms
        };
      } catch (e) {
        results.portal = {
          ok: false,
          error: e.message
        };
      }
      return json(results);
    }
    if (action === 'auth') {
      const token = await getSpotToken();
      return json({
        ok: true,
        tokenPreview: token.substring(0, 8) + '...',
        ts: new Date().toISOString()
      });
    }
    if (action === 'validate') return json(await callSpotAPI('ValidateSession'));
    if (action === 'products') return json(await callSpotAPI('products'));
    if (action === 'optionals') return json(await callSpotAPI('optionals'));
    if (action === 'stocks') return json(await callSpotAPI('stocks'));
    if (action === 'colors') {
      const r = await callSpotAPI('colors');
      return json({
        ...r,
        summary: {
          total: r.body?.Colors?.length ?? 0
        }
      });
    }
    if (action === 'customization_tables') {
      const r = await callSpotAPI('customizationTables');
      const tables = r.body?.CustomizationTables ?? [];
      return json({
        ...r,
        summary: {
          total: tables.length,
          types: [
            ...new Set(tables.map((t)=>t.CustomizationTypeName).filter(Boolean))
          ]
        }
      });
    }
    if (action === 'api') {
      const endpoint = url.searchParams.get('endpoint');
      if (!endpoint) return json({
        error: 'Missing ?endpoint='
      }, 400);
      const ep = url.searchParams.get('extra_params');
      let extra = {};
      if (ep) try {
        extra = JSON.parse(ep);
      } catch  {}
      return json(await callSpotAPI(endpoint, extra));
    }
    if (action === 'semaforo') {
      const prod = url.searchParams.get('prod');
      const qtd = url.searchParams.get('qtd') || '1';
      if (!prod) return json({
        error: 'Missing ?prod='
      }, 400);
      return json(await callPortalAjax('/pt/catalogo/catalogo.ajax.php', 'POST', {
        method: 'getSemaforo',
        prod,
        qtd
      }));
    }
    if (action === 'stock_warehouses') {
      const prod = url.searchParams.get('prod');
      const sub = url.searchParams.get('sub') || '0';
      const rel = url.searchParams.get('rel') || '0';
      if (!prod) return json({
        error: 'Missing ?prod='
      }, 400);
      return json(await callPortalAjax('/pt/catalogo/catalogo.ajax.php', 'POST', {
        method: 'getStockWarehouses',
        prod,
        sub,
        rel
      }));
    }
    if (action === 'search') {
      const q = url.searchParams.get('q');
      if (!q) return json({
        error: 'Missing ?q='
      }, 400);
      return json(await callPortalAjax('/pt/catalogo/ajax/pesquisar.php', 'GET', {
        ajax: '1',
        q
      }));
    }
    if (action === 'cep') {
      const cep = url.searchParams.get('cep');
      if (!cep) return json({
        error: 'Missing ?cep='
      }, 400);
      return json(await callPortalAjax('/pt/clientes/clientes.ajax.php', 'POST', {
        method: 'getCidadeByCEP',
        'params[cep]': cep
      }));
    }
    if (action === 'favorite') {
      const prod = url.searchParams.get('prod');
      if (!prod) return json({
        error: 'Missing ?prod='
      }, 400);
      return json(await callPortalAjax('/pt/catalogo/catalogo.ajax.php', 'POST', {
        method: 'toggleFavorite',
        prod
      }));
    }
    if (action === 'portal') {
      const path = url.searchParams.get('path');
      const method = url.searchParams.get('http_method') || 'POST';
      if (!path) return json({
        error: 'Missing ?path='
      }, 400);
      const ep = url.searchParams.get('form_params');
      let params = {};
      if (ep) try {
        params = JSON.parse(ep);
      } catch  {}
      return json(await callPortalAjax(path, method, params));
    }
    return json({
      proxy: 'spot-unified v2-hardened',
      auth: 'x-spot-secret header required',
      actions: [
        'status',
        'test',
        'auth',
        'validate',
        'products',
        'optionals',
        'stocks',
        'colors',
        'customization_tables',
        'api',
        'semaforo',
        'stock_warehouses',
        'search',
        'cep',
        'favorite',
        'portal'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
