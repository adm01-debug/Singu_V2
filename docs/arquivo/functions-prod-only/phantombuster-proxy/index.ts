import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// phantombuster-proxy v2-hardened
// verify_jwt=false + x-phantombuster-secret header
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
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'phantombuster').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active phantombuster session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callPB(path, method = 'GET', body) {
  const s = await getSession();
  const url = `${s.base_url}${path}`;
  const start = Date.now();
  const headers = {
    'X-Phantombuster-Key': s.api_key,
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
    api: 'phantombuster',
    path,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
  };
}
async function fetchS3(agentS3Folder, filename) {
  const s = await getSession();
  const orgFolder = s.x_sign_js;
  const url = `https://phantombuster.s3.amazonaws.com/${orgFolder}/${agentS3Folder}/${filename}`;
  const start = Date.now();
  const resp = await fetch(url);
  const text = await resp.text();
  let rb;
  try {
    rb = JSON.parse(text);
  } catch  {
    rb = text;
  }
  return {
    api: 'phantombuster_s3',
    url: url.replace(orgFolder, '***'),
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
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
  // Security: require x-phantombuster-secret header
  const authError = requireWebhookSecret(req, 'x-phantombuster-secret', 'PHANTOMBUSTER_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const r = await callPB('/orgs/fetch-resources');
      const res = r.body;
      return json({
        proxy: 'phantombuster-proxy v2-hardened',
        plan: res?.planName || 'Free',
        resources: {
          dailyTimeUsed_ms: res?.dailyExecutionTime,
          monthlyTimeUsed_ms: res?.monthlyExecutionTime,
          dailyTimeLimit_ms: res?.plan?.dailyDuration,
          agents: res?.agentCount,
          agentsLimit: res?.plan?.agents
        },
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callPB('/agents/fetch-all');
      return json({
        ok: r.httpCode === 200,
        agents: Array.isArray(r.body) ? r.body.length : 0,
        ms: r.ms
      });
    }
    if (action === 'resources') return json(await callPB('/orgs/fetch-resources'));
    if (action === 'org') return json(await callPB('/orgs/fetch'));
    if (action === 'agents') return json(await callPB('/agents/fetch-all'));
    if (action === 'agent') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB(`/agents/fetch?id=${id}`));
    }
    if (action === 'agent_output') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB(`/agents/fetch-output?id=${id}`));
    }
    if (action === 'agent_deleted') return json(await callPB('/agents/fetch-deleted'));
    if (action === 'launch') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      let argument = undefined;
      if (req.method === 'POST') {
        const b = await req.json();
        argument = b.argument ? JSON.stringify(b.argument) : undefined;
      }
      return json(await callPB('/agents/launch', 'POST', {
        id,
        argument
      }));
    }
    if (action === 'stop') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB('/agents/stop', 'POST', {
        id
      }));
    }
    if (action === 'save_agent') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callPB('/agents/save', 'POST', await req.json()));
    }
    if (action === 'delete_agent') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB('/agents/delete', 'POST', {
        id
      }));
    }
    if (action === 'containers') {
      const agentId = url.searchParams.get('id');
      if (!agentId) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB(`/containers/fetch-all?agentId=${agentId}`));
    }
    if (action === 'container') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB(`/containers/fetch?id=${id}`));
    }
    if (action === 'container_result') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callPB(`/containers/fetch-result-object?id=${id}`));
    }
    if (action === 'results') {
      const s3 = url.searchParams.get('s3') || 'JtUq3kI7Tynk7v7TiDzHlg';
      const file = url.searchParams.get('file') || 'result.json';
      return json(await fetchS3(s3, file));
    }
    if (action === 'results_csv') {
      const s3 = url.searchParams.get('s3') || 'JtUq3kI7Tynk7v7TiDzHlg';
      return json(await fetchS3(s3, 'result.csv'));
    }
    if (action === 'running') return json(await callPB('/orgs/fetch-running-containers'));
    if (action === 'identities') return json(await callPB('/identities/search', 'POST', {}));
    if (action === 'leads_lists') return json(await callPB('/org-storage/lists/fetch-all'));
    if (action === 'leads_search') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callPB('/org-storage/leads-objects/search', 'POST', await req.json()));
    }
    if (action === 'leads_export') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callPB('/org-storage/leads/export', 'POST', await req.json()));
    }
    if (action === 'call') {
      const path = url.searchParams.get('path');
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callPB(path, method, body));
    }
    return json({
      proxy: 'phantombuster-proxy v2-hardened',
      auth: 'x-phantombuster-secret header required',
      actions: [
        'status',
        'test',
        'resources',
        'org',
        'agents',
        'agent',
        'agent_output',
        'agent_deleted',
        'launch',
        'stop',
        'save_agent',
        'delete_agent',
        'containers',
        'container',
        'container_result',
        'results',
        'results_csv',
        'running',
        'identities',
        'leads_lists',
        'leads_search',
        'leads_export',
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
