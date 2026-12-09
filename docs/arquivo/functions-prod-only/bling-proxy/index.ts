import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// bling-proxy v2-hardened
// verify_jwt=false + x-bling-secret header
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
const ACCOUNTS = {
  bm: 'bling_bm',
  pb: 'bling_pb',
  jq: 'bling_jq'
};
async function getSession(account) {
  const provider = ACCOUNTS[account] || ACCOUNTS['bm'];
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', provider).eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No session for ${provider}: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callBling(path, account, method = 'GET', body) {
  const s = await getSession(account);
  if (s.token === 'PENDING_ACCESS_TOKEN') throw new Error(`Token pendente para ${s.label}`);
  const url = `${s.base_url}${path}`;
  const start = Date.now();
  const headers = {
    'Authorization': `Bearer ${s.token}`,
    'Content-Type': 'application/json',
    'Accept': 'application/json'
  };
  const opts = {
    method,
    headers
  };
  if (body && method !== 'GET' && method !== 'DELETE') opts.body = JSON.stringify(body);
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
    api: 'bling',
    account: s.label,
    path,
    method,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb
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
  // Security: require x-bling-secret header
  const authError = requireWebhookSecret(req, 'x-bling-secret', 'BLING_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    const acct = url.searchParams.get('account') || 'bm';
    if (action === 'status') {
      const results = {};
      for (const [k] of Object.entries(ACCOUNTS)){
        try {
          const s = await getSession(k);
          results[k] = {
            label: s.label,
            tokenReady: s.token !== 'PENDING_ACCESS_TOKEN'
          };
        } catch (e) {
          results[k] = {
            error: e.message.substring(0, 50)
          };
        }
      }
      return json({
        proxy: 'bling-proxy v2-hardened',
        accounts: results,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      try {
        const r = await callBling('/contatos?limite=1', acct);
        return json({
          ok: r.httpCode === 200,
          account: acct,
          ms: r.ms
        });
      } catch (e) {
        return json({
          ok: false,
          error: e.message
        });
      }
    }
    if (action === 'update_token') {
      const access = url.searchParams.get('access_token');
      const refresh = url.searchParams.get('refresh_token');
      const clientId = url.searchParams.get('client_id');
      const clientSecret = url.searchParams.get('client_secret');
      if (!access) return json({
        error: 'Need ?access_token='
      }, 400);
      const s = await getSession(acct);
      const updates = {
        token: access,
        last_refreshed_at: new Date().toISOString()
      };
      if (refresh) updates.x_sign_js = refresh;
      if (clientId) updates.api_key = clientId;
      if (clientSecret) updates.api_secret = clientSecret;
      await sb.from('uapi_sessions').update(updates).eq('id', s.id);
      try {
        const r = await callBling('/contatos?limite=1', acct);
        return json({
          ok: r.httpCode === 200,
          message: r.httpCode === 200 ? 'Token updated!' : `Saved but got HTTP ${r.httpCode}`,
          account: acct
        });
      } catch (e) {
        return json({
          ok: false,
          error: e.message
        });
      }
    }
    if (action === 'refresh') {
      const s = await getSession(acct);
      if (!s.api_key || s.api_key === 'PENDING_CLIENT_ID') return json({
        error: 'client_id not configured'
      }, 400);
      if (!s.x_sign_js) return json({
        error: 'refresh_token not stored'
      }, 400);
      const basic = btoa(`${s.api_key}:${s.api_secret}`);
      const resp = await fetch('https://www.bling.com.br/Api/v3/oauth/token', {
        method: 'POST',
        headers: {
          'Authorization': `Basic ${basic}`,
          'Content-Type': 'application/x-www-form-urlencoded'
        },
        body: `grant_type=refresh_token&refresh_token=${s.x_sign_js}`
      });
      const data = await resp.json();
      if (data.access_token) {
        await sb.from('uapi_sessions').update({
          token: data.access_token,
          x_sign_js: data.refresh_token || s.x_sign_js,
          last_refreshed_at: new Date().toISOString()
        }).eq('id', s.id);
        return json({
          ok: true,
          message: 'Token refreshed!',
          account: acct,
          expiresIn: data.expires_in
        });
      }
      return json({
        ok: false,
        error: data
      });
    }
    if (action === 'contatos') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'criterio',
        'pesquisa',
        'cpf_cnpj',
        'uf',
        'situacao',
        'tipoPessoa'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/contatos${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'contato_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/contatos/${id}`, acct));
    }
    if (action === 'contato_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callBling('/contatos', acct, 'POST', await req.json()));
    }
    if (action === 'pedidos') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'idsSituacoes[]',
        'dataInicial',
        'dataFinal',
        'idContato',
        'numero'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/pedidos/vendas${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'pedido_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/pedidos/vendas/${id}`, acct));
    }
    if (action === 'pedido_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callBling('/pedidos/vendas', acct, 'POST', await req.json()));
    }
    if (action === 'pedido_situacao') {
      const id = url.searchParams.get('id');
      const sit = url.searchParams.get('situacao');
      if (!id || !sit) return json({
        error: 'Need ?id=&situacao='
      }, 400);
      return json(await callBling(`/pedidos/vendas/${id}/situacoes/${sit}`, acct, 'PATCH'));
    }
    if (action === 'pedido_nfe') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/pedidos/vendas/${id}/gerar-nfe`, acct, 'POST'));
    }
    if (action === 'pedido_contas') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/pedidos/vendas/${id}/lancar-contas`, acct, 'POST'));
    }
    if (action === 'produtos') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'nome',
        'criterio',
        'tipo',
        'situacao',
        'dataInclusaoInicial',
        'dataInclusaoFinal'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/produtos${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'produto_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/produtos/${id}`, acct));
    }
    if (action === 'estoque') {
      const ids = url.searchParams.get('produtos');
      if (!ids) return json({
        error: 'Need ?produtos=id1,id2'
      }, 400);
      const params = ids.split(',').map((id)=>`idsProdutos[]=${id}`).join('&');
      return json(await callBling(`/estoques/saldos?${params}`, acct));
    }
    if (action === 'contas_receber') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'situacao',
        'dataVencimentoInicial',
        'dataVencimentoFinal'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/contas/receber${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'contas_pagar') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'situacao',
        'dataVencimentoInicial',
        'dataVencimentoFinal'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/contas/pagar${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'nfe_list') {
      const params = [];
      const p = url.searchParams;
      [
        'pagina',
        'limite',
        'situacao',
        'dataEmissaoInicial',
        'dataEmissaoFinal'
      ].forEach((k)=>{
        const v = p.get(k);
        if (v) params.push(`${k}=${encodeURIComponent(v)}`);
      });
      return json(await callBling(`/nfe${params.length ? '?' + params.join('&') : ''}`, acct));
    }
    if (action === 'nfe_get') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/nfe/${id}`, acct));
    }
    if (action === 'nfe_enviar') {
      const id = url.searchParams.get('id');
      if (!id) return json({
        error: 'Need ?id='
      }, 400);
      return json(await callBling(`/nfe/${id}/enviar`, acct, 'POST'));
    }
    if (action === 'logisticas') return json(await callBling('/logisticas', acct));
    if (action === 'remessas') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json(await callBling('/logisticas/remessas', acct, 'POST', await req.json()));
    }
    if (action === 'situacoes') {
      const modulo = url.searchParams.get('modulo') || '98310';
      return json(await callBling(`/situacoes/modulos/${modulo}`, acct));
    }
    if (action === 'call') {
      const path = url.searchParams.get('path');
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json(await callBling(path, acct, method, body));
    }
    return json({
      proxy: 'bling-proxy v2-hardened',
      auth: 'x-bling-secret header required',
      actions: [
        'status',
        'test',
        'update_token',
        'refresh',
        'contatos',
        'contato_get',
        'contato_create',
        'pedidos',
        'pedido_get',
        'pedido_create',
        'pedido_situacao',
        'pedido_nfe',
        'pedido_contas',
        'produtos',
        'produto_get',
        'estoque',
        'contas_receber',
        'contas_pagar',
        'nfe_list',
        'nfe_get',
        'nfe_enviar',
        'logisticas',
        'remessas',
        'situacoes',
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
