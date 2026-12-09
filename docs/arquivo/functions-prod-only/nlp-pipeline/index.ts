import "jsr:@supabase/functions-js/edge-runtime.d.ts";
function extract(text) {
  const es = [];
  const seen = new Set();
  const lower = text.toLowerCase();
  const add = (t, v, c)=>{
    const k = `${t}:${v}`;
    if (!seen.has(k)) {
      seen.add(k);
      es.push({
        type: t,
        value: v,
        confidence: c
      });
    }
  };
  let m;
  // QUANTITY
  const qm = [];
  const produtos = 'canetas?|copos?|camisetas?|bon[e\u00e9]s?|sacolas?|mochilas?|chaveiros?|cadernos?|squeezes?|garrafas?|ecobags?|necessaires?|mousepads?|pendrives?|agendas?|blocos?|power\\s*banks?|fones?|t[e\u00e9]rmicos?|tumblers?|polos?|jaquetas?|coletes?|aventais?|kits?';
  const q1 = new RegExp(`(\\d+(?:\\.\\d{3})*)\\s*(?:unid(?:ade)?s?|p[c\u00e7]s?|pe[c\u00e7]as?|caixas?|kits?|pacotes?|und|un\\b)`, 'gi');
  while((m = q1.exec(text)) !== null)qm.push({
    v: parseInt(m[1].replace(/\./g, ''))
  });
  const q2 = /(?:quero|preciso\s+de?|solicito|necessito|or[c\u00e7]amento\s+(?:para|de))\s+(\d+(?:\.\d{3})*)/gi;
  while((m = q2.exec(text)) !== null)qm.push({
    v: parseInt(m[1].replace(/\./g, ''))
  });
  const q3 = new RegExp(`(\\d+(?:\\.\\d{3})*)\\s*(?:${produtos})`, 'gi');
  while((m = q3.exec(text)) !== null){
    qm.push({
      v: parseInt(m[1].replace(/\./g, ''))
    });
    add('product', m[0].replace(/^\d+(?:\.\d{3})*\s*/, '').toLowerCase().trim(), 0.85);
  }
  if (qm.length > 0) add('quantity', String(qm.reduce((a, b)=>a.v > b.v ? a : b).v), 0.9);
  // COLORS com canonical acentuado
  const colorMap = {
    'azul marinho': 'azul marinho',
    'azul royal': 'azul royal',
    'azul claro': 'azul claro',
    'azul': 'azul',
    'verde escuro': 'verde escuro',
    'verde': 'verde',
    'pret[oa]s?': 'preto',
    'branc[oa]s?': 'branco',
    'vermelh[oa]s?': 'vermelho',
    'amarel[oa]s?': 'amarelo',
    'ros[aA]s?': 'rosa',
    'laranja': 'laranja',
    'rox[oa]s?': 'roxo',
    'prat[aA]s?': 'prata',
    'dourad[oa]s?': 'dourado',
    'cinz[aA]s?': 'cinza',
    'marr[o\u00f5]ns?': 'marrom',
    'bege': 'bege',
    'pink': 'pink',
    'turquesa': 'turquesa',
    'coral': 'coral',
    'vinh[oa]s?': 'vinho',
    'champagne': 'champagne',
    'nude': 'nude'
  };
  for (const [p, c] of Object.entries(colorMap)){
    if (new RegExp(p, 'i').test(lower)) add('color', c, 0.85);
  }
  // FIX v2.4: MATERIALS com nomes can\u00f4nicos ACENTUADOS
  const matMap = {
    'algod[a\u00e3]o': 'algod\u00e3o',
    'poli[e\u00e9]ster': 'poli\u00e9ster',
    'nylon': 'nylon',
    'couro sint[e\u00e9]tico': 'couro sint\u00e9tico',
    'couro': 'couro',
    'metal': 'metal',
    'pl[a\u00e1]stico': 'pl\u00e1stico',
    'acr[i\u00ed]lico': 'acr\u00edlico',
    'bambu': 'bambu',
    'madeira': 'madeira',
    'silicone': 'silicone',
    'cer[a\u00e2]mica': 'cer\u00e2mica',
    'vidro': 'vidro',
    '\\bpet\\b': 'PET',
    'ecol[o\u00f3]gico': 'ecol\u00f3gico',
    'reciclado': 'reciclado',
    '\\btnt\\b': 'TNT',
    'juta': 'juta',
    'lona': 'lona',
    'inox': 'inox',
    '\\babs\\b': 'ABS'
  };
  for (const [p, c] of Object.entries(matMap)){
    if (new RegExp(p, 'i').test(lower)) add('material', c, 0.85);
  }
  // DEADLINE
  const d1 = /(?:prazo|entrega|data\s+limite)[:\s]*(?:at[e\u00e9]\s*)?(\d{1,2}[\/\-]\d{1,2}(?:[\/\-]\d{2,4})?)/gi;
  while((m = d1.exec(text)) !== null)add('deadline', m[1], 0.85);
  const d2 = /(?:at[e\u00e9]|para)\s+(?:o\s+dia\s+)?(\d{1,2}[\/\-]\d{1,2}(?:[\/\-]\d{2,4})?)/gi;
  while((m = d2.exec(text)) !== null)add('deadline', m[1], 0.8);
  const d3 = /(?:em|para|at[e\u00e9])\s+(\d{1,2})\s+(dias?|semanas?|meses?)/gi;
  while((m = d3.exec(text)) !== null)add('deadline', `${m[1]} ${m[2]}`, 0.8);
  if (/urgente|express|emerg[e\u00ea]ncia|para ontem/i.test(text)) add('deadline', 'URGENTE', 0.95);
  // ENGRAVING com canonical acentuado
  const methMap = {
    'laser': 'laser',
    'serigrafia': 'serigrafia',
    'sublima[c\u00e7][a\u00e3]o': 'sublima\u00e7\u00e3o',
    'bordado': 'bordado',
    'hot\\s*stamping': 'hot stamping',
    'tampografia': 'tampografia',
    '\\buv\\b': 'UV',
    'transfer': 'transfer',
    'silk': 'silk'
  };
  for (const [p, c] of Object.entries(methMap)){
    if (new RegExp(p, 'i').test(lower)) add('engraving_method', c, 0.85);
  }
  const eg = [
    /(?:com\s+(?:a\s+)?logo(?:tipo|marca)?|com\s+grava[c\u00e7][a\u00e3]o)\s*["']?([^"'\n,.!?]{2,40})["']?/gi
  ];
  for (const p of eg)while((m = p.exec(text)) !== null){
    const v = (m[1] || '').trim();
    if (v.length >= 2 && v.length <= 50) add('engraving', v, 0.8);
  }
  // PRICE
  const pr = [
    /R\$\s*(\d+(?:[.,]\d{1,2})?)/g,
    /(\d+(?:[.,]\d{2}))\s*(?:reais|por\s*(?:unid|pe[c\u00e7]a|p[c\u00e7]))/gi
  ];
  for (const p of pr)while((m = p.exec(text)) !== null)add('price', m[1], 0.9);
  // CONTACTS
  const ph = /(?:\+55\s?)?\(?\d{2}\)?\s?\d{4,5}[-\s]?\d{4}/g;
  while((m = ph.exec(text)) !== null)add('phone', m[0].replace(/\s/g, ''), 0.9);
  const cpf = /\b(\d{3}\.\d{3}\.\d{3}-\d{2})\b/g;
  while((m = cpf.exec(text)) !== null)add('cpf', m[1], 0.9);
  const cnpj = /\b(\d{2}\.\d{3}\.\d{3}\/\d{4}-\d{2})\b/g;
  while((m = cnpj.exec(text)) !== null)add('cnpj', m[1], 0.9);
  const em = /\b([A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,})\b/g;
  while((m = em.exec(text)) !== null)add('email', m[1], 0.9);
  return es;
}
function order(entities) {
  const o = {};
  const by = (t)=>entities.filter((e)=>e.type === t);
  const f = (t)=>by(t)[0]?.value;
  if (f('product')) o.product = f('product');
  if (f('quantity')) o.quantity = parseInt(f('quantity'));
  if (by('color').length) o.colors = by('color').map((c)=>c.value);
  if (f('engraving') || f('engraving_method')) {
    o.engraving = f('engraving') || '';
    if (f('engraving_method')) o.engraving_method = f('engraving_method');
  }
  if (f('deadline')) o.deadline = f('deadline');
  if (f('material')) o.material = f('material');
  if (f('phone')) o.phone = f('phone');
  if (f('email')) o.email = f('email');
  if (f('cpf')) o.cpf = f('cpf');
  if (f('cnpj')) o.cnpj = f('cnpj');
  if (f('price')) o.unit_price = parseFloat(f('price').replace(',', '.'));
  if (o.quantity && o.unit_price) o.estimated_total = Math.round(o.quantity * o.unit_price * 100) / 100;
  return o;
}
function sentiment(text) {
  const l = text.toLowerCase();
  const u = [
    'urgente',
    'emerg\u00eancia',
    'para ontem',
    'cancelar agora',
    'acidente',
    'imediato'
  ];
  const n = [
    'ruim',
    'mal',
    'n\u00e3o gostei',
    'errado',
    'defeito',
    'quebrado',
    'atraso',
    'demora',
    'falta',
    'nunca mais',
    'decepcionado',
    'p\u00e9ssimo',
    'horr\u00edvel',
    'absurdo',
    'insatisfeito',
    'problema'
  ];
  const p = [
    '\u00f3timo',
    'excelente',
    'perfeito',
    'adorei',
    'parab\u00e9ns',
    'recomendo',
    'maravilhoso',
    'incr\u00edvel',
    'satisfeito',
    'obrigado',
    'top',
    'show',
    'sensacional'
  ];
  if (u.some((w)=>l.includes(w))) return {
    label: 'urgent',
    score: 0.95,
    emoji: '\ud83d\udea8'
  };
  const ng = n.filter((w)=>l.includes(w)).length;
  const ps = p.filter((w)=>l.includes(w)).length;
  if (ng > ps) return {
    label: 'negative',
    score: Math.min(0.95, 0.7 + ng * 0.05),
    emoji: '\ud83d\ude1f'
  };
  if (ps > ng) return {
    label: 'positive',
    score: Math.min(0.95, 0.7 + ps * 0.05),
    emoji: '\ud83d\ude0a'
  };
  return {
    label: 'neutral',
    score: 0.5,
    emoji: '\ud83d\ude10'
  };
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  if (req.method === 'GET') return new Response(JSON.stringify({
    service: 'nlp-pipeline',
    version: 'v2.5-hardened',
    status: 'healthy'
  }), {
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*'
    }
  });
  let body;
  try {
    body = await req.json();
  } catch  {
    return new Response(JSON.stringify({
      error: 'Invalid JSON body'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  const start = Date.now();
  try {
    const { text, pipeline = [
      'ner',
      'sentiment'
    ] } = body;
    if (!text) return new Response(JSON.stringify({
      error: 'text required'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
    const result = {
      text: text.slice(0, 200) + (text.length > 200 ? '...' : '')
    };
    if (pipeline.includes('ner')) {
      const entities = extract(text);
      result.ner = {
        entities,
        structured_order: order(entities),
        entity_count: entities.length
      };
    }
    if (pipeline.includes('sentiment')) result.sentiment = sentiment(text);
    result.processing_time_ms = Date.now() - start;
    result.version = 'v2.5-hardened';
    return new Response(JSON.stringify(result), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error'
    }), {
      status: 500,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
});
