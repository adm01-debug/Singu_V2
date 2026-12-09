import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// rodonaves-unified v2-hardened
// verify_jwt=false + x-rodonaves-secret header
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
const GATEWAYS = {
  tracking: 'https://tracking-apigateway.rte.com.br',
  quotation: 'https://quotation-apigateway.rte.com.br',
  customer: 'https://customer-apigateway.rte.com.br',
  pickup: 'https://pickup-apigateway.rte.com.br'
};
async function getSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'rodonaves').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active rodonaves session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
const tokenCache = {};
async function getToken(gateway) {
  const cached = tokenCache[gateway];
  if (cached && Date.now() < cached.expiry) return cached.token;
  const s = await getSession();
  const baseUrl = GATEWAYS[gateway];
  if (!baseUrl) throw new Error(`Unknown gateway: ${gateway}`);
  const body = new URLSearchParams({
    auth_type: 'DEV',
    grant_type: 'password',
    username: s.username,
    password: s.x_sign_js
  });
  const resp = await fetch(`${baseUrl}/token`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded'
    },
    body: body.toString()
  });
  const data = await resp.json();
  if (!data.access_token) throw new Error(`Auth failed on ${gateway}`);
  tokenCache[gateway] = {
    token: data.access_token,
    expiry: Date.now() + ((data.expires_in || 14400) - 300) * 1000
  };
  await touchSession(s.id);
  return data.access_token;
}
async function callGW(gateway, method, path, body, queryParams) {
  const token = await getToken(gateway);
  const baseUrl = GATEWAYS[gateway];
  let url = `${baseUrl}${path}`;
  if (queryParams && Object.keys(queryParams).length) {
    url += (url.includes('?') ? '&' : '?') + new URLSearchParams(queryParams).toString();
  }
  const start = Date.now();
  const headers = {
    'Authorization': `Bearer ${token}`,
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
  return {
    api: 'rodonaves',
    gateway,
    path,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
  };
}
function getParam(url, ...names) {
  for (const n of names){
    const v = url.searchParams.get(n) || url.searchParams.get(n.toLowerCase());
    if (v) return v;
  }
  return null;
}
function getTrackParams(url) {
  const p = {};
  for (const k of [
    'TaxIdRegistration',
    'InvoiceNumber',
    'InvoiceKey',
    'Protocol',
    'CTeNumber'
  ]){
    const v = getParam(url, k);
    if (v) p[k] = v;
  }
  return p;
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
  // Security: require x-rodonaves-secret header
  const authError = requireWebhookSecret(req, 'x-rodonaves-secret', 'RODONAVES_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getSession();
      return json({
        proxy: 'rodonaves-unified v2-hardened',
        session: {
          id: s.id,
          username: s.username,
          userId: s.api_key,
          companyId: s.api_secret
        },
        gateways: Object.keys(GATEWAYS),
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString()
      };
      for (const gw of Object.keys(GATEWAYS)){
        try {
          const t = await getToken(gw);
          results[gw] = {
            ok: true,
            tokenPreview: t.substring(0, 20) + '...'
          };
        } catch (e) {
          results[gw] = {
            ok: false,
            error: e.message.substring(0, 100)
          };
        }
      }
      return json(results);
    }
    if (action === 'track') {
      const p = getTrackParams(url);
      if (!Object.keys(p).length) return json({
        error: 'Need Protocol, InvoiceKey, CTeNumber, InvoiceNumber, or TaxIdRegistration'
      }, 400);
      return json(await callGW('tracking', 'GET', '/api/v1/tracking', undefined, p));
    }
    if (action === 'track_steps') {
      return json(await callGW('tracking', 'GET', '/api/v1/tracking/trackingSteps', undefined, getTrackParams(url)));
    }
    if (action === 'track_batch') {
      const p = {
        TaxIdRegistration: getParam(url, 'TaxIdRegistration', 'cnpj') || '36835552000167'
      };
      for (const k of [
        'StartDate',
        'EndDate',
        'OperationType',
        'CustomersType',
        'Page',
        'AmountByPage'
      ]){
        const v = getParam(url, k);
        if (v) p[k] = v;
      }
      const r = await callGW('tracking', 'GET', '/api/v1/tracking/batch', undefined, p);
      const items = Array.isArray(r.body) ? r.body : [];
      return json({
        ...r,
        summary: {
          total: items.length,
          page: p.Page || '1'
        }
      });
    }
    if (action === 'delivery_receipt') {
      return json(await callGW('tracking', 'GET', '/api/v1/deliveryreceipt', undefined, getTrackParams(url)));
    }
    if (action === 'delivery_receipt_hd') {
      return json(await callGW('tracking', 'GET', '/api/v1/deliveryreceipt/withoutImageCompression', undefined, getTrackParams(url)));
    }
    if (action === 'delivery_info') {
      return json(await callGW('tracking', 'GET', '/api/v1/deliveryreceipt/deliveryInformation', undefined, getTrackParams(url)));
    }
    if (action === 'orders') {
      const p = {
        TaxIdRegistration: getParam(url, 'TaxIdRegistration', 'cnpj') || '36835552000167'
      };
      for (const k of [
        'StartDate',
        'EndDate',
        'CustomersType',
        'Page',
        'AmountByPage'
      ]){
        const v = getParam(url, k);
        if (v) p[k] = v;
      }
      return json(await callGW('tracking', 'GET', '/api/v1/orders/ordersbydaterangepagination', undefined, p));
    }
    if (action === 'occurrence') {
      return json(await callGW('tracking', 'GET', '/api/v1/occurrencereceipt/list', undefined, getTrackParams(url)));
    }
    if (action === 'quote') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('quotation', 'POST', '/api/v1/gera-cotacao', await req.json()));
    }
    if (action === 'quote_simulate') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('quotation', 'POST', '/api/v1/simula-cotacao', await req.json()));
    }
    if (action === 'quote_digital') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('quotation', 'POST', '/api/v1/gera-cotacao-transp-digital', await req.json()));
    }
    if (action === 'cubed_weight') {
      const p = {
        taxIdRegistration: getParam(url, 'cnpj') || '36835552000167'
      };
      const cid = getParam(url, 'companyId');
      if (cid) p.companyId = cid;
      return json(await callGW('quotation', 'GET', '/api/v1/peso-cubado', undefined, p));
    }
    if (action === 'customer_search') {
      const cnpj = getParam(url, 'cnpj');
      const name = getParam(url, 'name');
      if (cnpj) return json(await callGW('customer', 'GET', '/api/v1/customer/getbytaxidregistration', undefined, {
        TaxIdRegistration: cnpj
      }));
      if (name) return json(await callGW('customer', 'GET', '/api/v1/customer/getfullbydescription', undefined, {
        Description: name
      }));
      return json({
        error: 'Need ?cnpj= or ?name='
      }, 400);
    }
    if (action === 'customer_get') {
      const id = getParam(url, 'id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callGW('customer', 'GET', `/api/v1/customer/${id}`));
    }
    if (action === 'customer_save') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('customer', 'POST', '/api/v1/customer/savecustomer', await req.json()));
    }
    if (action === 'address_list') {
      return json(await callGW('customer', 'GET', `/api/v1/address/getbytaxidregistration/${getParam(url, 'cnpj') || '36835552000167'}`));
    }
    if (action === 'person_update') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('customer', 'PUT', '/api/v1/person', await req.json()));
    }
    if (action === 'pickup_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('pickup', 'POST', '/api/v1/pickup', await req.json()));
    }
    if (action === 'pickup_by_quotation') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callGW('pickup', 'POST', '/api/v1/pickup/pickupbyquotationprotocol', await req.json()));
    }
    if (action === 'pickup_get') {
      const protocol = getParam(url, 'protocol');
      const id = getParam(url, 'id');
      if (protocol) return json(await callGW('pickup', 'GET', '/api/v1/pickup/getpickupbyprotocol', undefined, {
        protocol
      }));
      if (id) return json(await callGW('pickup', 'GET', `/api/v1/pickup/${id}`));
      return json({
        error: 'Need ?id= or ?protocol='
      }, 400);
    }
    if (action === 'pickup_dates') {
      const protocol = getParam(url, 'protocol');
      if (protocol) return json(await callGW('pickup', 'GET', '/api/v1/pickup/getavaliablepickupdate', undefined, {
        protocol
      }));
      const p = {};
      for (const k of [
        'OriginUnit',
        'PersonId',
        'Cep',
        'CityId',
        'StateAbbreviation',
        'Neighborhood',
        'StreetName',
        'StreetNumber'
      ]){
        const v = getParam(url, k);
        if (v) p[k] = v;
      }
      return json(await callGW('pickup', 'GET', '/api/v1/pickup/getavaliablepickupdatebyparms', undefined, p));
    }
    if (action === 'pickup_cancel') {
      const p = getParam(url, 'protocol');
      if (!p) return json({
        error: 'Need ?protocol='
      }, 400);
      return json(await callGW('pickup', 'POST', `/api/v1/pickup/cancelpickupbyprotocol?protocol=${p}`));
    }
    if (action === 'pickup_reschedule') {
      const p = getParam(url, 'protocol');
      const d = getParam(url, 'date');
      if (!p || !d) return json({
        error: 'Need ?protocol=&date='
      }, 400);
      return json(await callGW('pickup', 'PUT', `/api/v1/pickup/updatepickupdatebyprotocol?protocol=${p}&pickupDate=${d}`));
    }
    if (action === 'call') {
      const gw = getParam(url, 'gateway');
      const path = getParam(url, 'path');
      const method = (getParam(url, 'http_method') || 'GET').toUpperCase();
      if (!gw || !path) return json({
        error: 'Need ?gateway=tracking&path=/api/v1/...'
      }, 400);
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      const ep = getParam(url, 'query_params');
      let qp;
      if (ep) try {
        qp = JSON.parse(ep);
      } catch  {}
      return json(await callGW(gw, method, path, body, qp));
    }
    return json({
      proxy: 'rodonaves-unified v2-hardened',
      auth: 'x-rodonaves-secret header required',
      actions: [
        'status',
        'test',
        'track',
        'track_steps',
        'track_batch',
        'delivery_receipt',
        'delivery_receipt_hd',
        'delivery_info',
        'orders',
        'occurrence',
        'quote',
        'quote_simulate',
        'quote_digital',
        'cubed_weight',
        'customer_search',
        'customer_get',
        'customer_save',
        'address_list',
        'person_update',
        'pickup_create',
        'pickup_by_quotation',
        'pickup_get',
        'pickup_dates',
        'pickup_cancel',
        'pickup_reschedule',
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
