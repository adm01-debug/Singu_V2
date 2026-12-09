import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// Smart Model Router v1.3-hardened
// verify_jwt=true
const MODELS = [
  {
    id: 'youtu-llm-1.96b',
    tier: 'nano',
    ci: 0.005,
    co: 0.01,
    s: 'routing'
  },
  {
    id: 'nemotron-3-nano-30b-a3b',
    tier: 'fast',
    ci: 0.01,
    co: 0.03,
    s: 'reasoning,agentic'
  },
  {
    id: 'glm-4.7-flash',
    tier: 'fast',
    ci: 0.01,
    co: 0.04,
    s: 'coding'
  },
  {
    id: 'qwen3-30b-a3b',
    tier: 'premium',
    ci: 0.03,
    co: 0.12,
    s: 'general'
  },
  {
    id: 'qwen3.5-397b-a17b',
    tier: 'flagship',
    ci: 0.15,
    co: 0.60,
    s: 'best quality'
  },
  {
    id: 'glm-5',
    tier: 'flagship',
    ci: 0.10,
    co: 0.40,
    s: 'complex reasoning'
  },
  {
    id: 'claude-sonnet-4-20250514',
    tier: 'flagship',
    ci: 3.00,
    co: 15.00,
    s: 'highest quality'
  },
  {
    id: 'claude-haiku-4-5-20251001',
    tier: 'fast',
    ci: 0.80,
    co: 4.00,
    s: 'fast anthropic'
  }
];
function analyze(q) {
  const f = [];
  let s = 0;
  if (q.length > 1000) {
    s += 3;
    f.push('long input');
  } else if (q.length > 300) {
    s += 1;
    f.push('medium input');
  }
  if (/\b(?:analy[sz]|analis|compar|research|explain|debug|architect|design|optimi[sz]|refactor|review|audit|estrat[eé]g|planejar?|planej|implementa|desenvolv|projetar?|projet)/i.test(q)) {
    s += 3;
    f.push('complex task');
  }
  if (/\b(?:code|function|class|api|sql|regex|algorithm|implement|build|create|c[oó]digo|programa|script|calcul)/i.test(q)) {
    s += 2;
    f.push('coding');
  }
  if (/\b(?:formula|equa[tç]|statistic|probability|matrix|m[eé]dia|somat[oó]ri|c[aá]lcul)/i.test(q)) {
    s += 2;
    f.push('math');
  }
  if (/(?:step.by.step|primeiro.*depois|then.*after|multi|etapa|fase|passo.a.passo)/i.test(q)) {
    s += 2;
    f.push('multi-step');
  }
  if (/\b(?:budget|projection|forecast|strateg|recommendation|recomenda|previs[aã]o|or[cç]amento|proje[cç])/i.test(q)) {
    s += 2;
    f.push('strategic');
  }
  if (/^(?:oi|ol[aá]|bom dia|boa [tn]|obrigad|ok|sim|n[aã]o|certo|beleza|hi|hello|hey)\b/i.test(q) && q.length < 30) {
    s -= 3;
    f.push('greeting');
  }
  if (/^(?:o que [eé]|qual |quando |onde |quem |what is|where|when|who)/i.test(q) && q.length < 100) {
    s -= 1;
    f.push('simple question');
  }
  return {
    level: s <= 1 ? 'simple' : s <= 4 ? 'medium' : 'complex',
    score: Math.max(0, Math.min(10, s)),
    factors: f
  };
}
function route(q, prov) {
  const a = analyze(q);
  let md, alt;
  switch(a.level){
    case 'simple':
      md = MODELS[0];
      alt = MODELS.filter((x)=>x.tier === 'fast').slice(0, 2);
      break;
    case 'medium':
      md = MODELS[1];
      alt = MODELS.filter((x)=>x.tier === 'premium' || x.tier === 'fast');
      break;
    case 'complex':
      md = prov === 'anthropic' ? MODELS[6] : MODELS[4];
      alt = MODELS.filter((x)=>x.tier === 'flagship' && x.id !== md.id);
      break;
  }
  const cost = Math.round((md.ci * 500 + md.co * 1000) / 1e6 * 1e6) / 1e6;
  return {
    recommended_model: md.id,
    tier: md.tier,
    estimated_cost_per_query: cost,
    complexity: {
      level: a.level,
      score: a.score,
      factors: a.factors
    },
    alternatives: alt.map((x)=>({
        model: x.id,
        tier: x.tier,
        cost: Math.round((x.ci * 500 + x.co * 1000) / 1e6 * 1e6) / 1e6
      })),
    version: 'v1.3-hardened'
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
    models: MODELS,
    total: MODELS.length,
    version: 'v1.3-hardened'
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
      error: 'Invalid JSON'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  try {
    const { query, preferred_provider } = body;
    if (!query) return new Response(JSON.stringify({
      error: 'query required'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
    return new Response(JSON.stringify(route(query, preferred_provider)), {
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
