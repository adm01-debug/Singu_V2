import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// Lalamove Unified Proxy v2-hardened
// verify_jwt=false + x-lalamove-secret header
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let r = 0;
  for(let i = 0; i < a.length; i++)r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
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
function genTraceId() {
  const hex = ()=>Math.random().toString(16).substring(2, 10);
  return `${hex()}${hex()}${hex()}${hex()}.${Math.floor(Math.random() * 999)}.${Date.now()}${Math.floor(Math.random() * 9999999)}`;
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
async function callV3(method, path, body = null) {
  const s = await getSession('lalamove_v3');
  const ts = Date.now().toString();
  const bodyStr = body ? JSON.stringify(body) : '';
  const raw = `${ts}\r\n${method}\r\n${path}\r\n\r\n${bodyStr}`;
  const sig = await hmacSign(s.api_secret, raw);
  const url = `${s.base_url}${path}`;
  const headers = {
    'Authorization': `hmac ${s.api_key}:${ts}:${sig}`,
    'Market': s.market || 'BR',
    'Content-Type': 'application/json',
    'Request-ID': uuid4()
  };
  const start = Date.now();
  const opts = {
    method,
    headers
  };
  if (body && [
    'POST',
    'PUT',
    'PATCH'
  ].includes(method)) opts.body = bodyStr;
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
    api: 'v3',
    method,
    path,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    sessionId: s.id
  };
}
async function callUAPI(method, args = {}, extra = {}) {
  const s = await getSession('lalamove');
  const ts = Math.floor(Date.now() / 1000);
  const params = new URLSearchParams({
    _m: method,
    _su: `${Date.now()}${Math.random().toString(36).substring(2, 12)}`,
    _t: ts.toString(),
    device_id: s.device_id,
    version: s.version,
    revision: s.revision,
    device_type: 'web',
    os: 'web',
    hcountry: s.hcountry,
    hlang: s.hlang,
    args: JSON.stringify(args),
    token: s.token,
    is_ep: s.is_ep,
    city_id: s.city_id,
    _traceId: genTraceId()
  });
  for (const [k, v] of Object.entries(extra))params.set(k, v);
  const url = `${s.base_url}/index.php/?${params.toString()}`;
  const headers = {
    'accept': '*/*',
    'origin': 'https://web.lalamove.com',
    'referer': 'https://web.lalamove.com/',
    'x-h5-sdkversion': s.x_h5_sdkversion || '4000'
  };
  if (s.x_sign_js) headers['x-sign-js'] = s.x_sign_js;
  if (s.x_javascript_fingerprinting) headers['x-javascript-fingerprinting'] = s.x_javascript_fingerprinting;
  const start = Date.now();
  const resp = await fetch(url, {
    method: 'GET',
    headers
  });
  const text = await resp.text();
  let rb;
  try {
    rb = JSON.parse(text);
  } catch  {
    rb = text;
  }
  await touchSession(s.id);
  return {
    api: 'uapi',
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    sessionId: s.id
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
      let v3Status = null, uapiStatus = null;
      try {
        const s = await getSession('lalamove_v3');
        v3Status = {
          ok: true,
          id: s.id,
          apiKeyPreview: s.api_key?.substring(0, 12) + '...',
          base_url: s.base_url,
          market: s.market,
          last_used_at: s.last_used_at
        };
      } catch (e) {
        v3Status = {
          ok: false,
          error: e.message
        };
      }
      try {
        const s = await getSession('lalamove');
        uapiStatus = {
          ok: true,
          id: s.id,
          tokenPreview: s.token?.substring(0, 8) + '...',
          username: s.username,
          base_url: s.base_url,
          city_id: s.city_id,
          last_used_at: s.last_used_at
        };
      } catch (e) {
        uapiStatus = {
          ok: false,
          error: e.message
        };
      }
      return json({
        proxy: 'lalamove-unified v2-hardened',
        v3: v3Status,
        uapi: uapiStatus,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      };
      try {
        const r = await callV3('GET', '/v3/cities');
        results.v3 = {
          ok: r.httpCode === 200,
          httpCode: r.httpCode,
          ms: r.ms,
          citiesCount: r.body?.data?.length
        };
      } catch (e) {
        results.v3 = {
          ok: false,
          error: e.message
        };
      }
      try {
        const r = await callUAPI('get_user_info');
        results.uapi = {
          ok: r.body?.ret === 0,
          httpCode: r.httpCode,
          ms: r.ms,
          user: r.body?.data?.nickname
        };
      } catch (e) {
        results.uapi = {
          ok: false,
          error: e.message
        };
      }
      return json(results);
    }
    if (action === 'cities') {
      const r = await callV3('GET', '/v3/cities');
      const spCity = r.body?.data?.find((c)=>c.locode === 'BR SAO');
      const services = spCity?.services?.map((s)=>({
          key: s.key,
          desc: s.description?.substring(0, 60),
          load: s.load,
          dims: s.dimensions,
          specialRequests: s.specialRequests?.map((sr)=>sr.name)
        }));
      return json({
        ...r,
        sp_summary: {
          city: 'Sao Paulo & Campinas',
          locode: 'BR SAO',
          services
        },
        version: 'v2-hardened'
      });
    }
    if (action === 'quote') {
      let body;
      if (req.method === 'POST') {
        body = await req.json();
      } else {
        const svc = url.searchParams.get('service') || 'CAR';
        const fLat = url.searchParams.get('from_lat'), fLng = url.searchParams.get('from_lng');
        const fAddr = url.searchParams.get('from_addr') || 'Origem';
        const tLat = url.searchParams.get('to_lat'), tLng = url.searchParams.get('to_lng');
        const tAddr = url.searchParams.get('to_addr') || 'Destino';
        const sp = url.searchParams.get('special');
        const specialRequests = sp ? sp.split(',') : [];
        if (!fLat || !tLat) return json({
          error: 'Missing from_lat/from_lng/to_lat/to_lng'
        }, 400);
        body = {
          data: {
            serviceType: svc,
            specialRequests,
            language: 'pt_BR',
            stops: [
              {
                coordinates: {
                  lat: fLat,
                  lng: fLng
                },
                address: fAddr
              },
              {
                coordinates: {
                  lat: tLat,
                  lng: tLng
                },
                address: tAddr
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
        specialRequests: q.priceBreakdown?.specialRequests,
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
      return json({
        ...await callV3('POST', '/v3/orders', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_get') {
      const id = url.searchParams.get('order_id');
      if (!id) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('GET', `/v3/orders/${id}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_cancel') {
      const id = url.searchParams.get('order_id');
      if (!id) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('DELETE', `/v3/orders/${id}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'order_priority') {
      const id = url.searchParams.get('order_id'), fee = url.searchParams.get('fee') || '5';
      if (!id) return json({
        error: 'Missing ?order_id='
      }, 400);
      return json({
        ...await callV3('POST', `/v3/orders/${id}/priority-fee`, {
          data: {
            priorityFee: fee
          }
        }),
        version: 'v2-hardened'
      });
    }
    if (action === 'driver_location') {
      const oid = url.searchParams.get('order_id'), did = url.searchParams.get('driver_id');
      if (!oid || !did) return json({
        error: 'Missing ?order_id= and ?driver_id='
      }, 400);
      return json({
        ...await callV3('GET', `/v3/orders/${oid}/drivers/${did}`),
        version: 'v2-hardened'
      });
    }
    if (action === 'v3') {
      const path = url.searchParams.get('path');
      const httpMethod = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      if (!path) return json({
        error: 'Missing ?path='
      }, 400);
      let body = null;
      if (req.method === 'POST' && [
        'POST',
        'PUT',
        'PATCH'
      ].includes(httpMethod)) body = await req.json();
      return json({
        ...await callV3(httpMethod, path, body),
        version: 'v2-hardened'
      });
    }
    if (action === 'user') return json({
      ...await callUAPI('get_user_info'),
      version: 'v2-hardened'
    });
    if (action === 'wallet') {
      const r = await callUAPI('wallet_balance');
      const bal = r.body?.data?.balance_fen;
      return json({
        ...r,
        formatted: bal != null ? `R$ ${(bal / 100).toFixed(2)}` : null,
        version: 'v2-hardened'
      });
    }
    if (action === 'uapi') {
      const method = url.searchParams.get('method');
      if (!method) return json({
        error: 'Missing ?method='
      }, 400);
      let args = {}, extra = {};
      const ap = url.searchParams.get('args');
      if (ap) try {
        args = JSON.parse(ap);
      } catch  {}
      const ep = url.searchParams.get('extra_params');
      if (ep) try {
        extra = JSON.parse(ep);
      } catch  {}
      if (req.method === 'POST') {
        try {
          const b = await req.json();
          if (b.args) args = {
            ...args,
            ...b.args
          };
          if (b.extra_params) extra = {
            ...extra,
            ...b.extra_params
          };
          if (!b.args && !b.extra_params) args = {
            ...args,
            ...b
          };
        } catch  {}
      }
      return json({
        ...await callUAPI(method, args, extra),
        version: 'v2-hardened'
      });
    }
    if (action === 'update_uapi_token') {
      const newToken = url.searchParams.get('token');
      if (!newToken) return json({
        error: 'Missing ?token='
      }, 400);
      const s = await getSession('lalamove');
      const updates = {
        token: newToken,
        last_refreshed_at: new Date().toISOString()
      };
      const xs = url.searchParams.get('x_sign_js');
      if (xs) updates.x_sign_js = xs;
      const xf = url.searchParams.get('x_fingerprint');
      if (xf) updates.x_javascript_fingerprinting = xf;
      await sb.from('uapi_sessions').update(updates).eq('id', s.id);
      const test = await callUAPI('get_user_info');
      return json({
        ok: test.body?.ret === 0,
        message: test.body?.ret === 0 ? 'Token updated & verified!' : 'Updated but verification failed',
        test,
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      });
    }
    if (action === 'update_v3_keys') {
      const ak = url.searchParams.get('api_key'), as_ = url.searchParams.get('api_secret');
      if (!ak || !as_) return json({
        error: 'Missing ?api_key= and ?api_secret='
      }, 400);
      const s = await getSession('lalamove_v3');
      await sb.from('uapi_sessions').update({
        api_key: ak,
        api_secret: as_,
        last_refreshed_at: new Date().toISOString()
      }).eq('id', s.id);
      const test = await callV3('GET', '/v3/cities');
      return json({
        ok: test.httpCode === 200,
        message: test.httpCode === 200 ? 'Keys updated & verified!' : 'Updated but verification failed',
        test: {
          httpCode: test.httpCode,
          ms: test.ms
        },
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      });
    }
    return json({
      proxy: 'lalamove-unified v2-hardened',
      description: 'Unified proxy for Lalamove v3 API and UAPI',
      auth: 'x-lalamove-secret header required',
      actions: {
        status: 'Both sessions',
        test: 'Test both APIs',
        cities: 'GET /v3/cities',
        quote: 'Create quotation',
        order_create: 'Create order',
        order_get: 'Get order',
        order_cancel: 'Cancel',
        order_priority: 'Add priority fee',
        driver_location: 'Driver location',
        v3: 'Generic v3 call',
        user: 'UAPI user',
        wallet: 'UAPI wallet',
        uapi: 'Generic UAPI call',
        update_uapi_token: 'Update UAPI token',
        update_v3_keys: 'Update v3 keys'
      }
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
