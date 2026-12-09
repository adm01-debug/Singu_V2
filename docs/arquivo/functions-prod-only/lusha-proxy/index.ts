import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// lusha-proxy v2-hardened
// verify_jwt=false + x-lusha-secret header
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
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'lusha').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active lusha session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callREST(path, method = 'GET', body) {
  const s = await getSession();
  const url = `${s.base_url}${path}`;
  const start = Date.now();
  const headers = {
    'api_key': s.api_key,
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
    api: 'lusha_rest',
    path,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
  };
}
let mcpSessionId = null;
let mcpInitialized = false;
async function mcpInit() {
  if (mcpInitialized && mcpSessionId) return;
  const s = await getSession();
  const mcpUrl = s.x_sign_js;
  const resp = await fetch(mcpUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json, text/event-stream',
      'x-api-key': s.api_key
    },
    body: JSON.stringify({
      jsonrpc: '2.0',
      id: 1,
      method: 'initialize',
      params: {
        protocolVersion: '2024-11-05',
        capabilities: {},
        clientInfo: {
          name: 'promo-lusha-proxy',
          version: '2.0'
        }
      }
    })
  });
  mcpSessionId = resp.headers.get('mcp-session-id') || null;
  const headers2 = {
    'Content-Type': 'application/json',
    'Accept': 'application/json, text/event-stream',
    'x-api-key': s.api_key
  };
  if (mcpSessionId) headers2['mcp-session-id'] = mcpSessionId;
  await fetch(mcpUrl, {
    method: 'POST',
    headers: headers2,
    body: JSON.stringify({
      jsonrpc: '2.0',
      method: 'notifications/initialized'
    })
  });
  mcpInitialized = true;
}
async function callMCP(toolName, args) {
  await mcpInit();
  const s = await getSession();
  const mcpUrl = s.x_sign_js;
  const start = Date.now();
  const headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json, text/event-stream',
    'x-api-key': s.api_key
  };
  if (mcpSessionId) headers['mcp-session-id'] = mcpSessionId;
  const resp = await fetch(mcpUrl, {
    method: 'POST',
    headers,
    body: JSON.stringify({
      jsonrpc: '2.0',
      id: Date.now(),
      method: 'tools/call',
      params: {
        name: toolName,
        arguments: args
      }
    })
  });
  const raw = await resp.text();
  let result = null;
  for (const line of raw.split('\n')){
    if (line.startsWith('data: ')) {
      try {
        const d = JSON.parse(line.substring(6));
        if (d.result) result = d.result;
        if (d.error) result = {
          error: d.error
        };
      } catch  {}
    }
  }
  let parsed = null;
  if (result?.content) {
    for (const c of result.content){
      if (c.type === 'text') {
        try {
          parsed = JSON.parse(c.text);
        } catch  {
          parsed = c.text;
        }
      }
    }
  }
  await touchSession(s.id);
  return {
    api: 'lusha_mcp',
    tool: toolName,
    ms: Date.now() - start,
    bytes: raw.length,
    body: parsed || result,
    isError: result?.isError || false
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
  // Security: require x-lusha-secret header
  const authError = requireWebhookSecret(req, 'x-lusha-secret', 'LUSHA_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const r = await callREST('/account/usage');
      return json({
        proxy: 'lusha-proxy v2-hardened',
        usage: r.body?.usage,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callREST('/account/usage');
      return json({
        ok: r.httpCode === 200,
        credits: r.body?.usage?.credits,
        ms: r.ms
      });
    }
    if (action === 'usage') return json(await callREST('/account/usage'));
    if (action === 'company') {
      const domain = url.searchParams.get('domain');
      if (!domain) return json({
        error: 'Need ?domain='
      }, 400);
      return json(await callREST(`/v2/company?domain=${encodeURIComponent(domain)}`));
    }
    if (action === 'company_bulk') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callREST('/v2/company', 'POST', await req.json()));
    }
    if (action === 'contact_filters') {
      const type = url.searchParams.get('type') || 'departments';
      const args = {
        type
      };
      const q = url.searchParams.get('q');
      if (q) args.locationSearchText = q;
      return json(await callMCP('prospecting_contact_filters', args));
    }
    if (action === 'company_filters') {
      const type = url.searchParams.get('type') || 'names';
      const args = {
        type
      };
      const q = url.searchParams.get('q');
      if (q) args.q = q;
      return json(await callMCP('prospecting_company_filters', args));
    }
    if (action === 'search_contacts') {
      if (req.method !== 'POST') {
        const args = {
          page: parseInt(url.searchParams.get('page') || '0'),
          page_size: parseInt(url.searchParams.get('size') || '20')
        };
        const company = url.searchParams.get('company');
        if (company) args.companyNames = [
          company
        ];
        const title = url.searchParams.get('title');
        if (title) args.jobTitles = [
          title
        ];
        const dept = url.searchParams.get('dept');
        if (dept) args.departments = [
          dept
        ];
        const search = url.searchParams.get('q');
        if (search) args.searchText = search;
        return json(await callMCP('prospecting_contact_search', args));
      }
      return json(await callMCP('prospecting_contact_search', await req.json()));
    }
    if (action === 'search_companies') {
      if (req.method !== 'POST') {
        const args = {
          page: parseInt(url.searchParams.get('page') || '0'),
          page_size: parseInt(url.searchParams.get('size') || '20')
        };
        const q = url.searchParams.get('q');
        if (q) args.searchText = q;
        return json(await callMCP('prospecting_company_search', args));
      }
      return json(await callMCP('prospecting_company_search', await req.json()));
    }
    if (action === 'contact') {
      const args = {};
      const fn = url.searchParams.get('first_name');
      if (fn) args.first_name = fn;
      const ln = url.searchParams.get('last_name');
      if (ln) args.last_name = ln;
      const co = url.searchParams.get('company');
      if (co) args.company_name = co;
      const li = url.searchParams.get('linkedin');
      if (li) args.linkedin_url = li;
      return json(await callMCP('contacts_search', args));
    }
    if (action === 'companies') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callMCP('companies_search', await req.json()));
    }
    if (action === 'guide') {
      const target = url.searchParams.get('target') || 'contacts';
      return json(await callMCP('prospecting_search_guide', {
        target
      }));
    }
    if (action === 'rest') {
      const path = url.searchParams.get('path');
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callREST(path, method, body));
    }
    if (action === 'mcp') {
      const tool = url.searchParams.get('tool');
      if (!tool) return json({
        error: 'Need ?tool='
      }, 400);
      let args = {};
      const p = url.searchParams.get('args');
      if (p) try {
        args = JSON.parse(p);
      } catch  {}
      if (req.method === 'POST') args = {
        ...args,
        ...await req.json()
      };
      return json(await callMCP(tool, args));
    }
    return json({
      proxy: 'lusha-proxy v2-hardened',
      auth: 'x-lusha-secret header required',
      actions: [
        'status',
        'test',
        'usage',
        'company',
        'company_bulk',
        'contact_filters',
        'company_filters',
        'search_contacts',
        'search_companies',
        'contact',
        'companies',
        'guide',
        'rest',
        'mcp'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
