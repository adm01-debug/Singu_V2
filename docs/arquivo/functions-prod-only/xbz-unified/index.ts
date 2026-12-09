import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// XBZ Unified Proxy v2-hardened
// verify_jwt=false + x-xbz-secret header
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
const BASE = 'https://api.minhaxbz.com.br:5001';
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let r = 0;
  for(let i = 0; i < a.length; i++)r |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return r === 0;
}
function requireWebhookSecret(req) {
  const secret = Deno.env.get('XBZ_WEBHOOK_SECRET');
  if (!secret) return new Response(JSON.stringify({
    error: 'XBZ_WEBHOOK_SECRET not configured'
  }), {
    status: 500,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  const provided = req.headers.get('x-xbz-secret');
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
async function callOficial(endpoint, method = 'GET', body = null, queryAuth = false) {
  const s = await getSession('xbz_oficial');
  let url = `${BASE}/api/clientes/${endpoint}`;
  const headers = {
    'Content-Type': 'application/json'
  };
  if (queryAuth) url += `${url.includes('?') ? '&' : '?'}cnpj=${s.api_key}&token=${s.api_secret}`;
  else {
    headers['cnpj'] = s.api_key;
    headers['token'] = s.api_secret;
  }
  const start = Date.now();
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
    api: 'oficial',
    endpoint,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    sessionId: s.id
  };
}
async function callRuiz(endpoint, extraParams = {}) {
  const s = await getSession('xbz_ruiz');
  const params = new URLSearchParams({
    user: s.username,
    passwd: s.token,
    browserFingerPrint: 'xbz',
    ...extraParams
  });
  const url = `${BASE}/api/ruiz/${endpoint}?${params.toString()}`;
  const start = Date.now();
  const resp = await fetch(url);
  const text = await resp.text();
  let rb;
  try {
    rb = JSON.parse(text);
  } catch  {
    rb = text;
  }
  await touchSession(s.id);
  return {
    api: 'ruiz',
    endpoint,
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    sessionId: s.id
  };
}
async function callCarrinho(endpoint, method = 'GET', body = null, extraParams = {}) {
  const s = await getSession('xbz_ruiz');
  const params = new URLSearchParams({
    _usuario: s.username,
    _senha: s.token,
    ...extraParams
  });
  const url = `${BASE}/api/carrinho/${endpoint}?${params.toString()}`;
  const start = Date.now();
  const headers = {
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
    api: 'carrinho',
    endpoint,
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
      let oficial = null, ruiz = null;
      try {
        const s = await getSession('xbz_oficial');
        oficial = {
          ok: true,
          id: s.id,
          cnpj: s.api_key,
          last_used_at: s.last_used_at,
          note: '36 req/day limit'
        };
      } catch (e) {
        oficial = {
          ok: false,
          error: e.message
        };
      }
      try {
        const s = await getSession('xbz_ruiz');
        ruiz = {
          ok: true,
          id: s.id,
          user: s.username,
          last_used_at: s.last_used_at,
          note: 'No rate limit'
        };
      } catch (e) {
        ruiz = {
          ok: false,
          error: e.message
        };
      }
      return json({
        proxy: 'xbz-unified v2-hardened',
        oficial,
        ruiz,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const results = {
        ts: new Date().toISOString(),
        version: 'v2-hardened'
      };
      try {
        const r = await callRuiz('GetDashboard');
        results.ruiz = {
          ok: r.httpCode === 200,
          ms: r.ms
        };
      } catch (e) {
        results.ruiz = {
          ok: false,
          error: e.message
        };
      }
      try {
        const r = await callCarrinho('CarrinhoResumo');
        results.carrinho = {
          ok: r.httpCode === 200,
          ms: r.ms
        };
      } catch (e) {
        results.carrinho = {
          ok: false,
          error: e.message
        };
      }
      try {
        const r = await callOficial('EntregaTipoListar');
        results.oficial = {
          ok: r.httpCode === 200,
          ms: r.ms
        };
      } catch (e) {
        results.oficial = {
          ok: false,
          error: e.message
        };
      }
      return json(results);
    }
    if (action === 'dashboard') return json({
      ...await callRuiz('GetDashboard'),
      version: 'v2-hardened'
    });
    if (action === 'login') return json({
      ...await callRuiz('getToken'),
      version: 'v2-hardened'
    });
    if (action === 'pickup_token') return json({
      ...await callRuiz('GetPessoaToken'),
      version: 'v2-hardened'
    });
    if (action === 'products') {
      const busca = url.searchParams.get('q') || 'a';
      const cor = url.searchParams.get('cor') || '0';
      const cat = url.searchParams.get('cat') || '0';
      const sub = url.searchParams.get('sub') || '0';
      const tema = url.searchParams.get('tema') || '0';
      const qty = url.searchParams.get('qty') || '0';
      const filtro = url.searchParams.get('filtro') || '0';
      const pMin = url.searchParams.get('preco_min') || '0';
      const pMax = url.searchParams.get('preco_max') || '0';
      const r = await callRuiz('consultaEstoque', {
        webToken: 'xbz',
        browserId: '0',
        web_tipo_id: cat,
        web_sub_tipo_id: sub,
        cor_id: cor,
        tema_id: tema,
        quantidade: qty,
        filtro_id: filtro,
        busca,
        preco_minimo: pMin,
        preco_maximo: pMax
      });
      const count = Array.isArray(r.body) ? r.body.length : 0;
      return json({
        ...r,
        summary: {
          total: count,
          query: busca,
          filters: {
            cor,
            cat,
            sub,
            tema,
            qty,
            filtro,
            pMin,
            pMax
          }
        },
        version: 'v2-hardened'
      });
    }
    if (action === 'colors') {
      const resp = await fetch(`${BASE}/api/ruiz/produtosCores`);
      const body = await resp.json();
      return json({
        api: 'ruiz',
        endpoint: 'produtosCores',
        httpCode: resp.status,
        body,
        count: body.length,
        version: 'v2-hardened'
      });
    }
    if (action === 'fiscal') {
      const produtoId = url.searchParams.get('produto_id');
      const pessoaId = url.searchParams.get('pessoa_id') || '17617';
      if (!produtoId) return json({
        error: 'Missing ?produto_id='
      }, 400);
      const resp = await fetch(`${BASE}/api/ruiz/getSt?produto_id=${produtoId}&pessoa_id=${pessoaId}`);
      const body = await resp.json();
      return json({
        api: 'ruiz',
        endpoint: 'getSt',
        httpCode: resp.status,
        body,
        version: 'v2-hardened'
      });
    }
    if (action === 'orders') {
      const periodo = url.searchParams.get('periodo') || '1';
      const financeiro = url.searchParams.get('financeiro') || '0';
      const logistico = url.searchParams.get('logistico') || '0';
      const pessoa = url.searchParams.get('pessoa') || '0';
      const listagem = url.searchParams.get('listagem') || '2';
      const entregues = url.searchParams.get('entregues') || '0';
      const numero = url.searchParams.get('numero') || '';
      const r = await callRuiz('consultaPedidos', {
        idPeriodoSelecionado: periodo,
        idStatusFinanceiroSelecionado: financeiro,
        idStatusLogisticoSelecionado: logistico,
        idPessoaEmissao: pessoa,
        idTipoListagemSelecionada: listagem,
        idMostraEntregues: entregues,
        numeroPedido: numero
      });
      const count = Array.isArray(r.body) ? r.body.length : 0;
      return json({
        ...r,
        summary: {
          total: count,
          filters: {
            periodo,
            financeiro,
            logistico,
            entregues,
            numero
          }
        },
        version: 'v2-hardened'
      });
    }
    if (action === 'orders_pending') {
      const r = await callRuiz('consultaPedidos', {
        idPeriodoSelecionado: '1',
        idStatusFinanceiroSelecionado: '3',
        idStatusLogisticoSelecionado: '0',
        idPessoaEmissao: '0',
        idTipoListagemSelecionada: '2',
        idMostraEntregues: '0',
        numeroPedido: ''
      });
      return json({
        ...r,
        summary: {
          total: Array.isArray(r.body) ? r.body.length : 0,
          filter: 'payment_pending'
        },
        version: 'v2-hardened'
      });
    }
    if (action === 'cart') return json({
      ...await callCarrinho('CarrinhoResumo'),
      version: 'v2-hardened'
    });
    if (action === 'cart_items') return json({
      ...await callCarrinho('CarrinhoItemListar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_delivery_types') return json({
      ...await callCarrinho('EntregaTipoListar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_payment_types') return json({
      ...await callCarrinho('PagamentoTipoListar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_group') return json({
      ...await callCarrinho('PessoasMesmoGrupoListar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_seller') return json({
      ...await callCarrinho('VendedorCarregar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_credit') return json({
      ...await callCarrinho('CreditoLimiteConsultar'),
      version: 'v2-hardened'
    });
    if (action === 'cart_add') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json({
        ...await callCarrinho('CarrinhoItemLancar', 'POST', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'cart_update') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json({
        ...await callCarrinho('CarrinhoItemAlterar', 'PUT', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'cart_update_qty') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json({
        ...await callCarrinho('CarrinhoItemAlterarQuantidade', 'PUT', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'cart_remove') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json({
        ...await callCarrinho('CarrinhoItemRemover', 'DELETE', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'cart_checkout') return json({
      ...await callCarrinho('GerarPedidos', 'PUT'),
      version: 'v2-hardened'
    });
    if (action === 'cart_cancel') {
      const numero = url.searchParams.get('numero');
      if (!numero) return json({
        error: 'Missing ?numero='
      }, 400);
      return json({
        ...await callCarrinho('CancelarPedido', 'GET', null, {
          _pedido_numero: numero
        }),
        version: 'v2-hardened'
      });
    }
    if (action === 'oficial_products') return json({
      ...await callOficial('GetListaDeProdutos', 'GET', null, true),
      version: 'v2-hardened'
    });
    if (action === 'oficial_orders') return json({
      ...await callOficial('PedidosListar'),
      version: 'v2-hardened'
    });
    if (action === 'oficial_delivery') return json({
      ...await callOficial('EntregaTipoListar'),
      version: 'v2-hardened'
    });
    if (action === 'oficial_payment') return json({
      ...await callOficial('PagamentoTipoListar'),
      version: 'v2-hardened'
    });
    if (action === 'oficial_companies') return json({
      ...await callOficial('EmpresasGravacaoTransportadoraListar'),
      version: 'v2-hardened'
    });
    if (action === 'oficial_order_create') {
      if (req.method !== 'POST') return json({
        error: 'POST required'
      }, 405);
      return json({
        ...await callOficial('PedidoEnviar', 'POST', await req.json()),
        version: 'v2-hardened'
      });
    }
    if (action === 'oficial_order_cancel') {
      const pedidoId = url.searchParams.get('pedido_id');
      if (!pedidoId) return json({
        error: 'Missing ?pedido_id='
      }, 400);
      return json({
        ...await callOficial(`PedidoCancelar?pedidoId=${pedidoId}`, 'PUT'),
        version: 'v2-hardened'
      });
    }
    if (action === 'ruiz_call') {
      const endpoint = url.searchParams.get('endpoint');
      if (!endpoint) return json({
        error: 'Missing ?endpoint='
      }, 400);
      const ep = url.searchParams.get('extra_params');
      let extra = {};
      if (ep) try {
        extra = JSON.parse(ep);
      } catch  {}
      return json({
        ...await callRuiz(endpoint, extra),
        version: 'v2-hardened'
      });
    }
    if (action === 'carrinho_call') {
      const endpoint = url.searchParams.get('endpoint');
      const method = (url.searchParams.get('http_method') || 'GET').toUpperCase();
      if (!endpoint) return json({
        error: 'Missing ?endpoint='
      }, 400);
      let body = null;
      if (req.method === 'POST' && method !== 'GET') body = await req.json();
      return json({
        ...await callCarrinho(endpoint, method, body),
        version: 'v2-hardened'
      });
    }
    return json({
      proxy: 'xbz-unified v2-hardened',
      description: 'Unified XBZ proxy',
      auth: 'x-xbz-secret header required',
      controllers: {
        '/api/ruiz/': 'No limit',
        '/api/carrinho/': 'No limit',
        '/api/clientes/': '36 req/day'
      }
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
