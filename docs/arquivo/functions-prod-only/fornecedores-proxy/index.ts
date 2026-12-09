import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// fornecedores-proxy v2-hardened
// verify_jwt=false + x-fornecedores-secret header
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
async function callAsia(funcao, params = {}) {
  const s = await getSession('asia_import');
  const body = new URLSearchParams({
    api_key: s.api_key,
    secret_key: s.api_secret,
    funcao,
    ...params
  });
  const start = Date.now();
  const resp = await fetch(s.base_url, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded'
    },
    body: body.toString()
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
    api: 'asia_import',
    funcao,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    sessionId: s.id
  };
}
async function callSoMarcas(estado = 'SP') {
  const s = await getSession('so_marcas');
  const url = `${s.base_url}/api-lista-preco-revenda-v1-0-0.php?estado=${estado}`;
  const start = Date.now();
  const resp = await fetch(url, {
    headers: {
      'Authorization': `Basic ${s.token}`,
      'Accept': 'application/json'
    }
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
    api: 'so_marcas',
    estado,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    count: Array.isArray(rb) ? rb.length : null,
    sessionId: s.id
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
  // Security: require x-fornecedores-secret header
  const authError = requireWebhookSecret(req, 'x-fornecedores-secret', 'FORNECEDORES_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      let asia = null, sm = null;
      try {
        const s = await getSession('asia_import');
        asia = {
          ok: true,
          id: s.id,
          last_used_at: s.last_used_at
        };
      } catch (e) {
        asia = {
          ok: false,
          error: e.message
        };
      }
      try {
        const s = await getSession('so_marcas');
        sm = {
          ok: true,
          id: s.id,
          user: s.api_key,
          last_used_at: s.last_used_at
        };
      } catch (e) {
        sm = {
          ok: false,
          error: e.message
        };
      }
      return json({
        proxy: 'fornecedores-proxy v2-hardened',
        asia_import: asia,
        so_marcas: sm,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString()
      };
      try {
        const r = await callAsia('listarProdutos2', {
          pagina: '1',
          por_pagina: '1'
        });
        results.asia = {
          ok: r.httpCode === 200,
          ms: r.ms,
          total: r.body?.total_produtos
        };
      } catch (e) {
        results.asia = {
          ok: false,
          error: e.message
        };
      }
      try {
        const r = await callSoMarcas('SP');
        results.so_marcas = {
          ok: r.httpCode === 200,
          ms: r.ms,
          total: r.count
        };
      } catch (e) {
        results.so_marcas = {
          ok: false,
          error: e.message
        };
      }
      return json(results);
    }
    if (action === 'asia_products') {
      const pagina = url.searchParams.get('page') || '1';
      const porPagina = url.searchParams.get('size') || '100';
      const nome = url.searchParams.get('nome') || '';
      const ref = url.searchParams.get('ref') || '';
      const params = {
        pagina,
        por_pagina: porPagina
      };
      if (nome) params.nome = nome;
      if (ref) params.referencia = ref;
      const r = await callAsia('listarProdutos2', params);
      return json({
        ...r,
        summary: {
          page: r.body?.pagina,
          totalPages: r.body?.total_paginas,
          totalProducts: r.body?.total_produtos,
          returned: r.body?.produtos?.length ?? 0,
          filters: {
            nome: nome || null,
            ref: ref || null
          }
        }
      });
    }
    if (action === 'asia_all') {
      const allProducts = [];
      let page = 1;
      let totalPages = 1;
      const start = Date.now();
      while(page <= totalPages && page <= 200){
        const r = await callAsia('listarProdutos2', {
          pagina: page.toString(),
          por_pagina: '100'
        });
        if (r.body?.produtos) allProducts.push(...r.body.produtos);
        totalPages = r.body?.total_paginas ?? 1;
        page++;
      }
      return json({
        api: 'asia_import',
        action: 'asia_all',
        total: allProducts.length,
        pages: totalPages,
        ms: Date.now() - start,
        products: allProducts
      });
    }
    if (action === 'sm_products') {
      const estado = url.searchParams.get('estado') || 'SP';
      const r = await callSoMarcas(estado);
      let products = Array.isArray(r.body) ? r.body : [];
      const q = url.searchParams.get('q');
      if (q) products = products.filter((p)=>(p.titulo || '').toLowerCase().includes(q.toLowerCase()) || (p.codigo || '').toLowerCase().includes(q.toLowerCase()));
      const ativos = url.searchParams.get('ativos');
      if (ativos === '1') products = products.filter((p)=>p.produto_ativo === 'sim');
      return json({
        ...r,
        body: products,
        count: products.length,
        summary: {
          total: Array.isArray(r.body) ? r.body.length : 0,
          filtered: products.length,
          estado,
          query: q || null,
          ativosOnly: ativos === '1'
        }
      });
    }
    return json({
      proxy: 'fornecedores-proxy v2-hardened',
      auth: 'x-fornecedores-secret header required',
      actions: [
        'status',
        'test',
        'asia_products',
        'asia_all',
        'sm_products'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
