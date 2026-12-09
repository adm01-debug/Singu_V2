import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// Lalamove V3 Proxy v2-hardened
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
async function hmacSign(secret, message) {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey('raw', enc.encode(secret), {
    name: 'HMAC',
    hash: 'SHA-256'
  }, false, [
    'sign'
  ]);
  const sig = await crypto.subtle.sign('HMAC', key, enc.encode(message));
  return Array.from(new Uint8Array(sig)).map((b)=>b.toString(16).padStart(2, '0')).join('');
}
function uuid4() {
  return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, (c)=>{
    const r = Math.random() * 16 | 0;
    return (c === 'x' ? r : r & 0x3 | 0x8).toString(16);
  });
}
async function getV3Session() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'lalamove_v3').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active v3 session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callV3(method, path, body = null) {
  const session = await getV3Session();
  const timestamp = Date.now().toString();
  const bodyString = body ? JSON.stringify(body) : '';
  const rawSignature = `${timestamp}\r\n${method}\r\n${path}\r\n\r\n${bodyString}`;
  const signature = await hmacSign(session.api_secret, rawSignature);
  const authorization = `hmac ${session.api_key}:${timestamp}:${signature}`;
  const url = `${session.base_url}${path}`;
  const headers = {
    'Authorization': authorization,
    'Market': session.market || 'BR',
    'Content-Type': 'application/json',
    'Request-ID': uuid4()
  };
  const start = Date.now();
  const fetchOpts = {
    method,
    headers
  };
  if (body && (method === 'POST' || method === 'PUT' || method === 'PATCH')) fetchOpts.body = bodyString;
  const resp = await fetch(url, fetchOpts);
  const text = await resp.text();
  let respBody;
  try {
    respBody = JSON.parse(text);
  } catch  {
    respBody = text;
  }
  await touchSession(session.id);
  return {
    api: 'v3',
    method,
    path,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: respBody,
    sessionId: session.id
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
  const authError = requireWebhookSecret(req);
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getV3Session();
      return json({
        ok: true,
        api: 'v3',
        session: {
          id: s.id,
          apiKeyPreview: s.api_key?.substring(0, 12) + '...',
          base_url: s.base_url,
          market: s.market,
          auth_type: s.auth_type,
          is_active: s.is_active,
          last_used_at: s.last_used_at,
          created_at: s.created_at
        },
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      });
    }
    if (action === 'test') {
      const r = await callV3('GET', '/v3/cities');
      return json({
        ok: r.httpCode === 200,
        test: 'GET /v3/cities',
        ...r,
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      });
    }
    if (action === 'quote') {
      let body;
      if (req.method === 'POST') {
        body = await req.json();
      } else {
        const serviceType = url.searchParams.get('service') || 'CAR';
        const fromLat = url.searchParams.get('from_lat') || '-23.561414';
        const fromLng = url.searchParams.get('from_lng') || '-46.656130';
        const fromAddr = url.searchParams.get('from_addr') || 'Origem';
        const toLat = url.searchParams.get('to_lat') || '-23.550520';
        const toLng = url.searchParams.get('to_lng') || '-46.633308';
        const toAddr = url.searchParams.get('to_addr') || 'Destino';
        const specialStr = url.searchParams.get('special') || '';
        const specialRequests = specialStr ? specialStr.split(',') : [];
        body = {
          data: {
            serviceType,
            specialRequests,
            language: 'pt_BR',
            stops: [
              {
                coordinates: {
                  lat: fromLat,
                  lng: fromLng
                },
                address: fromAddr
              },
              {
                coordinates: {
                  lat: toLat,
                  lng: toLng
                },
                address: toAddr
              }
            ]
          }
        };
      }
      const r = await callV3('POST', '/v3/quotations', body);
      const q = r.body?.data;
      const summary = q ? {
        quotationId: q.quotationId,
        serviceType: q.serviceType,
        total: q.priceBreakdown?.total,
        base: q.priceBreakdown?.base,
        currency: q.priceBreakdown?.currency,
        distance: q.distance,
        expiresAt: q.expiresAt
      } : null;
      return json({
        ...r,
        summary,
        version: 'v2-hardened'
      });
    }
    if (action === 'order_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      const body = await req.json();
      return json({
        ...await callV3('POST', '/v3/orders', body),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_get') {
      const orderId = url.searchParams.get('order_id');
      if (!orderId) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('GET', `/v3/orders/${orderId}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_cancel') {
      const orderId = url.searchParams.get('order_id');
      if (!orderId) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('DELETE', `/v3/orders/${orderId}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_priority') {
      const orderId = url.searchParams.get('order_id');
      const fee = url.searchParams.get('fee') || '5';
      if (!orderId) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('POST', `/v3/orders/${orderId}/priority-fee`, {
          data: {
            priorityFee: fee
          }
        }),
        version: 'v2-hardened'
      });
    }
    if (action === 'driver_location') {
      const orderId = url.searchParams.get('order_id');
      const driverId = url.searchParams.get('driver_id');
      if (!orderId || !driverId) return json({
        error: 'Missing ?order_id= and ?driver_id='
      }, 400);
      return json({
        ...await callV3('GET', `/v3/orders/${orderId}/drivers/${driverId}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'call') {
      const path = url.searchParams.get('path');
      const httpMethod = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      if (!path) return json({
        error: 'Missing ?path='
      }, 400);
      let body = null;
      if (req.method === 'POST' && (httpMethod === 'POST' || httpMethod === 'PUT' || httpMethod === 'PATCH')) body = await req.json();
      return json({
        ...await callV3(httpMethod, path, body),
        version: 'v2-hardened'
      });
    }
    return json({
      proxy: 'lalamove-v3-proxy v2-hardened',
      api: 'Lalamove Official REST API v3',
      auth: 'x-lalamove-secret header required',
      actions: {
        status: 'Session info',
        test: 'GET /v3/cities',
        quote: 'Create quotation',
        order_create: 'Create order',
        order_get: 'Get order',
        order_cancel: 'Cancel order',
        order_priority: 'Add priority fee',
        driver_location: 'Get driver location',
        call: 'Generic API call'
      }
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
