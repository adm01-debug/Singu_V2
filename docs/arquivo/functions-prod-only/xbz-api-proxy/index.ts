import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// XBZ API Proxy v3-hardened
// verify_jwt=false + x-xbz-secret header
const BASE = 'https://api.minhaxbz.com.br:5001/api/clientes';
const H = {
  'cnpj': '36835552000167',
  'token': '6009EC5414',
  'Content-Type': 'application/json'
};
const sleep = (ms)=>new Promise((r)=>setTimeout(r, ms));
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let result = 0;
  for(let i = 0; i < a.length; i++)result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return result === 0;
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
async function doGet(path) {
  const start = Date.now();
  const resp = await fetch(BASE + path, {
    method: 'GET',
    headers: H
  });
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  return {
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    headers: Object.fromEntries(resp.headers.entries()),
    body
  };
}
async function doPost(path, payload) {
  const start = Date.now();
  const resp = await fetch(BASE + path, {
    method: 'POST',
    headers: H,
    body: JSON.stringify(payload)
  });
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  return {
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body
  };
}
async function doPut(path) {
  const start = Date.now();
  const resp = await fetch(BASE + path, {
    method: 'PUT',
    headers: H
  });
  const text = await resp.text();
  let body;
  try {
    body = JSON.parse(text);
  } catch  {
    body = text;
  }
  return {
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body,
    headers: Object.fromEntries(resp.headers.entries())
  };
}
function summarizeArray(body, key) {
  const s = {
    count: body.length,
    fields: Object.keys(body[0] || {}),
    fieldTypes: body[0] ? Object.fromEntries(Object.entries(body[0]).map(([k, v])=>[
        k,
        v === null ? 'null' : typeof v
      ])) : {},
    first: body[0] || null,
    last: body.length > 1 ? body[body.length - 1] : null
  };
  if (key === 'produtos' && body.length > 100) {
    let ce = 0, se = 0, ci = 0, pMn = 1e9, pMx = 0, pS = 0;
    const cores = {}, cats = {}, ncms = {}, nf = {};
    const fam = new Set();
    let repo = 0;
    const faixas = {
      ate5: 0,
      '5a10': 0,
      '10a25': 0,
      '25a50': 0,
      '50a100': 0,
      acima100: 0
    };
    body.forEach((p)=>{
      if (p.QuantidadeDisponivel > 0) ce++;
      else se++;
      if (p.ImageLink?.trim()) ci++;
      const pr = p.PrecoVenda || 0;
      if (pr < pMn) pMn = pr;
      if (pr > pMx) pMx = pr;
      pS += pr;
      if (pr <= 5) faixas.ate5++;
      else if (pr <= 10) faixas['5a10']++;
      else if (pr <= 25) faixas['10a25']++;
      else if (pr <= 50) faixas['25a50']++;
      else if (pr <= 100) faixas['50a100']++;
      else faixas.acima100++;
      const c = p.CorWebPrincipal || 'N/A';
      cores[c] = (cores[c] || 0) + 1;
      const cat = (p.Nome || '').split(' ')[0] || 'N/A';
      cats[cat] = (cats[cat] || 0) + 1;
      if (p.Ncm) ncms[p.Ncm] = (ncms[p.Ncm] || 0) + 1;
      if (p.CodigoAmigavel) fam.add(p.CodigoAmigavel);
      if (p.ReposicaoDataPrevista && p.ReposicaoDataPrevista !== '0001-01-01T00:00:00') repo++;
      for (const [k, v] of Object.entries(p)){
        if (v === null || v === '' || v === undefined) nf[k] = (nf[k] || 0) + 1;
      }
    });
    s.stats = {
      total: body.length,
      comEstoque: ce,
      semEstoque: se,
      pctComEstoque: (ce / body.length * 100).toFixed(1) + '%',
      comImagem: ci,
      precoMin: pMn,
      precoMax: pMx,
      precoMedio: (pS / body.length).toFixed(2),
      familiasUnicas: fam.size,
      comReposicao: repo
    };
    s.faixasPreco = faixas;
    s.topCores = Object.entries(cores).sort((a, b)=>b[1] - a[1]).slice(0, 20);
    s.topCategorias = Object.entries(cats).sort((a, b)=>b[1] - a[1]).slice(0, 20);
    s.topNcms = Object.entries(ncms).sort((a, b)=>b[1] - a[1]).slice(0, 10);
    s.nullFields = Object.fromEntries(Object.entries(nf).sort((a, b)=>b[1] - a[1]).map(([k, v])=>[
        k,
        `${v}/${body.length} (${(v / body.length * 100).toFixed(1)}%)`
      ]));
    const st = Math.floor(body.length / 5);
    s.samples = [
      body[0],
      body[st],
      body[st * 2],
      body[st * 3],
      body[body.length - 1]
    ];
  }
  if (key === 'empresas' && body.length > 0) {
    let sT = 0, sG = 0, amb = 0, cpf = 0, cnpj = 0, nv = 0, cn = 0;
    body.forEach((e)=>{
      if (e.transportadora && !e.gravacao) sT++;
      if (!e.transportadora && e.gravacao) sG++;
      if (e.transportadora && e.gravacao) amb++;
      if (e.cnpjCpf?.length === 11) cpf++;
      if (e.cnpjCpf?.length === 14) cnpj++;
      if (!e.nomeFantasia?.trim()) nv++;
      if (e.codigoSistema === null) cn++;
    });
    s.empresaStats = {
      total: body.length,
      soTransp: sT,
      soGrav: sG,
      ambos: amb,
      cpf,
      cnpj,
      nomeFantasiaVazio: nv,
      codSistemaNulo: cn
    };
  }
  if (key === 'pedidos' && body.length > 0) {
    s.first3 = body.slice(0, 3);
    s.lastOrder = body[body.length - 1];
    const sm = {};
    body.forEach((p)=>{
      for (const [k, v] of Object.entries(p)){
        if (typeof v === 'string' && k.toLowerCase().includes('status')) sm[`${k}=${v}`] = (sm[`${k}=${v}`] || 0) + 1;
      }
    });
    s.statusDist = sm;
  }
  return s;
}
Deno.serve(async (req)=>{
  const corsHeaders = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': '*',
    'Content-Type': 'application/json'
  };
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: corsHeaders
  });
  // Security: require x-xbz-secret header
  const authError = requireWebhookSecret(req);
  if (authError) return authError;
  const url = new URL(req.url);
  const batch = url.searchParams.get('batch') || '1';
  const results = {
    batch,
    ts: new Date().toISOString(),
    version: 'v3-hardened'
  };
  if (batch === '1') {
    const r1 = await doGet('/EntregaTipoListar');
    await sleep(3000);
    results.entrega = {
      ...r1,
      summary: Array.isArray(r1.body) ? summarizeArray(r1.body, 'entrega') : null
    };
    const r2 = await doGet('/PagamentoTipoListar');
    await sleep(3000);
    results.pagamento = {
      ...r2,
      summary: Array.isArray(r2.body) ? summarizeArray(r2.body, 'pagamento') : null
    };
    const r3 = await doGet('/GetListaDeProdutos');
    await sleep(3000);
    results.produtos = {
      httpCode: r3.httpCode,
      ms: r3.ms,
      bytes: r3.bytes,
      headers: r3.headers,
      summary: Array.isArray(r3.body) ? summarizeArray(r3.body, 'produtos') : {
        rawPreview: String(r3.body).substring(0, 500)
      }
    };
  } else if (batch === '2') {
    const r1 = await doGet('/EmpresasGravacaoTransportadoraListar');
    await sleep(3000);
    results.empresas = {
      httpCode: r1.httpCode,
      ms: r1.ms,
      bytes: r1.bytes,
      summary: Array.isArray(r1.body) ? summarizeArray(r1.body, 'empresas') : null
    };
    const r2 = await doGet('/PedidosListar');
    await sleep(3000);
    results.pedidos = {
      httpCode: r2.httpCode,
      ms: r2.ms,
      bytes: r2.bytes,
      summary: Array.isArray(r2.body) ? summarizeArray(r2.body, 'pedidos') : {
        rawPreview: String(r2.body).substring(0, 500)
      }
    };
  } else if (batch === '3') {
    for (const t of [
      'caneta',
      'garrafa',
      'X000019',
      '06520',
      '',
      'xyznonexistent999',
      'PRETO'
    ]){
      const r = await doGet(`/ProdutosListar?termo=${t}`);
      await sleep(3000);
      results[`busca_${t || 'vazio'}`] = {
        httpCode: r.httpCode,
        ms: r.ms,
        bytes: r.bytes,
        count: Array.isArray(r.body) ? r.body.length : 'N/A',
        first: Array.isArray(r.body) && r.body.length > 0 ? r.body[0] : null,
        fieldsSame: Array.isArray(r.body) && r.body.length > 0 ? Object.keys(r.body[0]) : []
      };
    }
    const rn = await doGet('/ProdutosListar');
    results.busca_sem_param = {
      httpCode: rn.httpCode,
      ms: rn.ms,
      bytes: rn.bytes,
      bodyPreview: String(rn.body).substring(0, 300)
    };
  } else if (batch === '4') {
    const tests = [
      [
        'post_body_vazio',
        {}
      ],
      [
        'post_sku_inv',
        {
          produtoCodigoXbz: 'INVALIDO999',
          quantidade: 1,
          pagamentoTipoId: 4,
          entregaTipoId: 10
        }
      ],
      [
        'post_qtd0',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 0,
          pagamentoTipoId: 4,
          entregaTipoId: 10
        }
      ],
      [
        'post_qtd_neg',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: -1,
          pagamentoTipoId: 4,
          entregaTipoId: 10
        }
      ],
      [
        'post_sem_entrega',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 1,
          pagamentoTipoId: 4
        }
      ],
      [
        'post_sem_pag',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 1,
          entregaTipoId: 10
        }
      ],
      [
        'post_entrega999',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 1,
          pagamentoTipoId: 4,
          entregaTipoId: 999
        }
      ],
      [
        'post_transp30_sem_emp',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 1,
          pagamentoTipoId: 4,
          entregaTipoId: 30
        }
      ],
      [
        'post_pag999',
        {
          produtoCodigoXbz: 'X000019',
          quantidade: 1,
          pagamentoTipoId: 999,
          entregaTipoId: 10
        }
      ]
    ];
    for (const [k, payload] of tests){
      const r = await doPost('/PedidoEnviar', payload);
      await sleep(4000);
      results[k] = {
        httpCode: r.httpCode,
        ms: r.ms,
        input: payload,
        response: r.body
      };
    }
  } else if (batch === '5') {
    for (const p of [
      '/PedidoCancelar?pedidoId=999999',
      '/PedidoCancelar',
      '/PedidoCancelar?pedidoId=0'
    ]){
      const r = await doPut(p);
      await sleep(3000);
      results['put_' + p.split('=').pop().replace(/[^a-zA-Z0-9]/g, '')] = {
        httpCode: r.httpCode,
        ms: r.ms,
        body: r.body,
        headers: r.headers
      };
    }
    for (const d of [
      '/ProdutoDetalhes?codigoXbz=X000019',
      '/ProdutoEstoque?codigoXbz=X000019',
      '/ClienteDados',
      '/CategoriaListar',
      '/CorListar',
      '/NcmListar',
      '/FamiliaListar',
      '/FreteCalcular',
      '/CepConsultar?cep=01001000',
      '/ProdutoImagemListar'
    ]){
      const r = await doGet(d);
      await sleep(1500);
      results['disc_' + d.split('?')[0].replace('/', '')] = {
        httpCode: r.httpCode,
        exists: r.httpCode !== 404,
        bodyPreview: Array.isArray(r.body) ? `array[${r.body.length}]` : String(r.body).substring(0, 200)
      };
    }
    let r;
    r = await fetch(BASE + '/EntregaTipoListar', {
      headers: {
        'cnpj': '36835552000167'
      }
    });
    results.auth_only_cnpj = {
      httpCode: r.status
    };
    await sleep(2000);
    r = await fetch(BASE + '/EntregaTipoListar', {
      headers: {
        'token': '6009EC5414'
      }
    });
    results.auth_only_token = {
      httpCode: r.status
    };
    await sleep(2000);
    r = await fetch(BASE + '/EntregaTipoListar', {
      headers: {
        'CNPJ': '36835552000167',
        'TOKEN': '6009EC5414'
      }
    });
    results.auth_uppercase = {
      httpCode: r.status
    };
  }
  return new Response(JSON.stringify(results, null, 2), {
    headers: corsHeaders
  });
});
