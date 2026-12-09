import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { requireWebhookSecret, corsHeaders } from "./_shared/auth.ts";
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
async function getSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'bitrix24').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active bitrix24 session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callBitrix(method, params = {}) {
  const s = await getSession();
  const url = `${s.base_url}/rest/1/${s.token}/${method}`;
  const start = Date.now();
  const resp = await fetch(url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json'
    },
    body: JSON.stringify(params)
  });
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  await touchSession(s.id);
  return {
    api: 'bitrix24',
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body,
    error: body?.error_description || body?.error || null
  };
}
const CORS = {
  ...corsHeaders,
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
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
  // 🔒 HARDENING: Validate webhook secret (constant-time comparison)
  const authError = requireWebhookSecret(req, 'BITRIX24_WEBHOOK_SECRET', 'x-bitrix-secret');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    // == STATUS ==
    if (action === 'status') {
      const s = await getSession();
      return json({
        proxy: 'bitrix24-proxy v2.0-hardened',
        portal: s.base_url,
        user: s.username,
        license: s.device_id,
        webhookActive: !!s.token,
        sessionId: s.id,
        last_used_at: s.last_used_at,
        ts: new Date().toISOString()
      });
    }
    // == TEST ==
    if (action === 'test') {
      const r = await callBitrix('profile');
      const p = r.body?.result || {};
      return json({
        ok: r.httpCode === 200 && !r.error,
        ms: r.ms,
        user: {
          id: p.ID,
          name: `${p.NAME} ${p.LAST_NAME}`,
          admin: p.ADMIN,
          email: p.EMAIL
        },
        error: r.error
      });
    }
    // == CRM COUNTS ==
    if (action === 'counts') {
      const entities = [
        'crm.company.list',
        'crm.contact.list',
        'crm.lead.list',
        'crm.deal.list'
      ];
      const results = {};
      for (const e of entities){
        const r = await callBitrix(e, {
          select: [
            'ID'
          ],
          start: 0
        });
        const name = e.split('.')[1];
        results[name] = r.body?.total ?? r.error;
      }
      return json({
        counts: results,
        ts: new Date().toISOString()
      });
    }
    // == CRM SHORTCUTS ==
    if (action === 'companies') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const q = url.searchParams.get('q');
      if (q) filter['%TITLE'] = q;
      const cnpj = url.searchParams.get('cnpj');
      if (cnpj) filter['UF_CRM_1732049444'] = cnpj;
      return json(await callBitrix('crm.company.list', {
        filter,
        start,
        order: {
          ID: 'DESC'
        }
      }));
    }
    if (action === 'contacts') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const q = url.searchParams.get('q');
      if (q) filter['%LAST_NAME'] = q;
      return json(await callBitrix('crm.contact.list', {
        filter,
        start,
        order: {
          ID: 'DESC'
        }
      }));
    }
    if (action === 'leads') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const status = url.searchParams.get('status');
      if (status) filter.STATUS_ID = status;
      return json(await callBitrix('crm.lead.list', {
        filter,
        start,
        order: {
          ID: 'DESC'
        }
      }));
    }
    if (action === 'deals') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const stage = url.searchParams.get('stage');
      if (stage) filter.STAGE_ID = stage;
      const cat = url.searchParams.get('category');
      if (cat) filter.CATEGORY_ID = cat;
      return json(await callBitrix('crm.deal.list', {
        filter,
        start,
        order: {
          ID: 'DESC'
        }
      }));
    }
    if (action === 'deal_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBitrix('crm.deal.get', {
        id
      }));
    }
    if (action === 'company_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBitrix('crm.company.get', {
        id
      }));
    }
    // == TASKS ==
    if (action === 'tasks') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const status = url.searchParams.get('status');
      if (status) filter.STATUS = status;
      const resp = url.searchParams.get('responsible');
      if (resp) filter.RESPONSIBLE_ID = resp;
      return json(await callBitrix('tasks.task.list', {
        filter,
        start,
        order: {
          ID: 'desc'
        }
      }));
    }
    // == SPA ==
    if (action === 'spa_list') {
      const entityTypeId = url.searchParams.get('entity');
      if (!entityTypeId) return json({
        error: 'Need ?entity=1690'
      }, 400);
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const stage = url.searchParams.get('stage');
      if (stage) filter.stageId = stage;
      return json(await callBitrix('crm.item.list', {
        entityTypeId: parseInt(entityTypeId),
        filter,
        start,
        order: {
          id: 'DESC'
        }
      }));
    }
    if (action === 'spa_get') {
      const entityTypeId = url.searchParams.get('entity');
      const id = url.searchParams.get('id');
      if (!entityTypeId || !id) return json({
        error: 'Need ?entity=1690&id=123'
      }, 400);
      return json(await callBitrix('crm.item.get', {
        entityTypeId: parseInt(entityTypeId),
        id: parseInt(id)
      }));
    }
    // == USERS ==
    if (action === 'users') {
      const filter = {
        ACTIVE: true
      };
      const dept = url.searchParams.get('dept');
      if (dept) filter.UF_DEPARTMENT = dept;
      return json(await callBitrix('user.get', {
        filter
      }));
    }
    // == ACTIVITY ==
    if (action === 'activities') {
      const start = parseInt(url.searchParams.get('start') || '0');
      const filter = {};
      const owner = url.searchParams.get('owner_id');
      if (owner) filter.OWNER_ID = owner;
      const ownerType = url.searchParams.get('owner_type');
      if (ownerType) filter.OWNER_TYPE_ID = ownerType;
      return json(await callBitrix('crm.activity.list', {
        filter,
        start,
        order: {
          ID: 'DESC'
        }
      }));
    }
    // == STAGES ==
    if (action === 'stages') {
      const entityTypeId = url.searchParams.get('entity') || '2'; // 2=deal
      return json(await callBitrix('crm.status.list', {
        filter: {
          ENTITY_ID: `DEAL_STAGE`
        }
      }));
    }
    if (action === 'categories') {
      const entityTypeId = url.searchParams.get('entity') || '2';
      return json(await callBitrix('crm.category.list', {
        entityTypeId: parseInt(entityTypeId)
      }));
    }
    // == GENERIC CALL ==
    if (action === 'call') {
      const method = url.searchParams.get('method');
      if (!method) return json({
        error: 'Need ?method=crm.deal.list'
      }, 400);
      let params = {};
      const p = url.searchParams.get('params');
      if (p) try {
        params = JSON.parse(p);
      } catch  {}
      if (req.method === 'POST') {
        try {
          params = {
            ...params,
            ...await req.json()
          };
        } catch  {}
      }
      return json(await callBitrix(method, params));
    }
    // == BATCH ==
    if (action === 'batch') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {halt, cmd}'
      }, 405);
      const body = await req.json();
      return json(await callBitrix('batch', body));
    }
    // == HELP ==
    return json({
      proxy: 'bitrix24-proxy v2.0-hardened',
      description: 'Proxy for Bitrix24 CRM via webhook — 64 scopes, admin access',
      auth: 'Header x-bitrix-secret required (constant-time validated)',
      portal: {
        url: 'promobrindes.bitrix24.com.br',
        license: 'br_pro100 (Pro 100)',
        user: 'Joaquim (ID:1, Admin)',
        scopes: 64
      },
      mcp: 'Also available via MCP: bitrix24-mcp-server.adm01.workers.dev',
      volumes: {
        companies: '51.223',
        leads: '12.061',
        contacts: '5.171',
        products: '1.592',
        tasks: '344',
        spas: '50+',
        activities: '87.132'
      },
      actions: {
        '-- STATUS --': '',
        status: 'Session info',
        test: 'Auth test (profile)',
        counts: 'Quick count of companies, contacts, leads, deals',
        '-- CRM READ --': '',
        companies: '?q=&cnpj=&start=0 — List companies',
        contacts: '?q=&start=0 — List contacts',
        leads: '?status=NEW&start=0 — List leads',
        deals: '?stage=&category=&start=0 — List deals',
        deal_get: '?id= — Get deal details',
        company_get: '?id= — Get company details',
        activities: '?owner_id=&owner_type=&start=0 — CRM activities',
        '-- SPA --': '',
        spa_list: '?entity=1690&stage=&start=0 — List SPA items',
        spa_get: '?entity=1690&id= — Get SPA item',
        '-- REFERENCE --': '',
        users: '?dept= — Active users',
        tasks: '?status=&responsible=&start=0 — Tasks',
        stages: '?entity=2 — Deal stages',
        categories: '?entity=2 — Deal categories/funnels',
        '-- GENERIC --': '',
        call: '?method=crm.deal.list&params={} — Any Bitrix24 REST method',
        batch: 'POST {halt:0, cmd:{}} — Batch up to 50 calls'
      }
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
