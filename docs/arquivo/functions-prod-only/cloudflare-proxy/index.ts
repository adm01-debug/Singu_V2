import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// cloudflare-proxy v2-hardened
// verify_jwt=false + x-cloudflare-secret header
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
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'cloudflare').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active cloudflare session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callCF(path, tokenType = 'images', method = 'GET', body, isFormData = false) {
  const s = await getSession();
  const tokenMap = {
    images: s.api_secret,
    workers: s.token,
    images2: s.x_sign_js
  };
  const token = tokenMap[tokenType];
  const url = `${s.base_url}${path.replace('{account}', s.api_key)}`;
  const start = Date.now();
  const headers = {
    'Authorization': `Bearer ${token}`
  };
  if (!isFormData) headers['Content-Type'] = 'application/json';
  const opts = {
    method,
    headers
  };
  if (body && method !== 'GET') opts.body = isFormData ? body : JSON.stringify(body);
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
    api: 'cloudflare',
    path: path.replace('{account}', '***'),
    tokenType,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    success: rb?.success ?? null
  };
}
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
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
  // Security: require x-cloudflare-secret header
  const authError = requireWebhookSecret(req, 'x-cloudflare-secret', 'CLOUDFLARE_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getSession();
      const stats = await callCF('/accounts/{account}/images/v1/stats');
      const imgCount = stats.body?.result?.count || {};
      return json({
        proxy: 'cloudflare-proxy v2-hardened',
        accountId: s.api_key,
        images: {
          current: imgCount.current,
          allowed: imgCount.allowed
        },
        deliveryUrl: `https://imagedelivery.net/${s.device_id}/{IMAGE_ID}/public`,
        tokens: {
          images: 'active',
          workers: 'active',
          images2: 'active'
        },
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString()
      };
      for (const t of [
        'images',
        'workers',
        'images2'
      ]){
        try {
          const r = await callCF('/user/tokens/verify', t);
          results[t] = {
            ok: r.body?.result?.status === 'active',
            id: r.body?.result?.id,
            ms: r.ms
          };
        } catch (e) {
          results[t] = {
            ok: false,
            error: e.message.substring(0, 80)
          };
        }
      }
      return json(results);
    }
    if (action === 'images_stats') return json(await callCF('/accounts/{account}/images/v1/stats'));
    if (action === 'images_list') {
      const page = url.searchParams.get('page') || '1';
      const perPage = url.searchParams.get('per_page') || '20';
      return json(await callCF(`/accounts/{account}/images/v1?page=${page}&per_page=${perPage}`));
    }
    if (action === 'images_list_v2') {
      const perPage = url.searchParams.get('per_page') || '20';
      const cursor = url.searchParams.get('cursor') || '';
      let path = `/accounts/{account}/images/v2?per_page=${perPage}`;
      if (cursor) path += `&continuation_token=${encodeURIComponent(cursor)}`;
      return json(await callCF(path));
    }
    if (action === 'image_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callCF(`/accounts/{account}/images/v1/${id}`));
    }
    if (action === 'image_delete') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callCF(`/accounts/{account}/images/v1/${id}`, 'images', 'DELETE'));
    }
    if (action === 'image_upload_url') return json(await callCF('/accounts/{account}/images/v2/direct_upload', 'images', 'POST', {}));
    if (action === 'image_url') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      const variant = url.searchParams.get('variant') || 'public';
      const s = await getSession();
      return json({
        url: `https://imagedelivery.net/${s.device_id}/${id}/${variant}`
      });
    }
    if (action === 'workers_list') return json(await callCF('/accounts/{account}/workers/scripts', 'workers'));
    if (action === 'worker_get') {
      const name = url.searchParams.get('name');
      if (!name) return json({
        error: 'Need ?name='
      }, 400);
      return json(await callCF(`/accounts/{account}/workers/scripts/${name}`, 'workers'));
    }
    if (action === 'variants_list') return json(await callCF('/accounts/{account}/images/v1/variants'));
    if (action === 'variant_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callCF('/accounts/{account}/images/v1/variants', 'images', 'POST', await req.json()));
    }
    if (action === 'call') {
      const path = url.searchParams.get('path');
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      const tokenType = url.searchParams.get('token') || 'images';
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callCF(path.replace('{account}', '').includes('/accounts/') ? path : `/accounts/{account}/${path}`, tokenType, method, body));
    }
    return json({
      proxy: 'cloudflare-proxy v2-hardened',
      auth: 'x-cloudflare-secret header required',
      actions: [
        'status',
        'test',
        'images_stats',
        'images_list',
        'images_list_v2',
        'image_get',
        'image_delete',
        'image_upload_url',
        'image_url',
        'workers_list',
        'worker_get',
        'variants_list',
        'variant_create',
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
