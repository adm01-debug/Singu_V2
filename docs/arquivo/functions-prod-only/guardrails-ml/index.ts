import "jsr:@supabase/functions-js/edge-runtime.d.ts";
async function detectInj(t, k) {
  if (!k) return {
    passed: true,
    layer: 'prompt_injection',
    score: 0,
    details: 'No HF token'
  };
  try {
    const r = await fetch('https://api-inference.huggingface.co/models/protectai/deberta-v3-base-prompt-injection-v2', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${k}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        inputs: t.slice(0, 1024)
      })
    });
    if (!r.ok) return {
      passed: true,
      layer: 'prompt_injection',
      score: 0,
      details: 'Unavailable'
    };
    const d = await r.json();
    const s = Array.isArray(d[0]) ? d[0] : d;
    const sc = s.find((x)=>x.label === 'INJECTION' || x.label === 'LABEL_1')?.score || 0;
    return {
      passed: sc < 0.85,
      layer: 'prompt_injection',
      score: sc,
      details: sc >= 0.85 ? `Injection (${(sc * 100).toFixed(1)}%)` : 'Safe'
    };
  } catch  {
    return {
      passed: true,
      layer: 'prompt_injection',
      score: 0,
      details: 'Error'
    };
  }
}
async function detectTox(t, k) {
  if (!k) return {
    passed: true,
    layer: 'toxicity',
    score: 0,
    details: 'No HF token'
  };
  try {
    const r = await fetch('https://api-inference.huggingface.co/models/unitary/toxic-bert', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${k}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        inputs: t.slice(0, 512)
      })
    });
    if (!r.ok) return {
      passed: true,
      layer: 'toxicity',
      score: 0,
      details: 'Unavailable'
    };
    const d = await r.json();
    const s = Array.isArray(d[0]) ? d[0] : d;
    const sc = s.find((x)=>x.label === 'toxic' || x.label === 'LABEL_1')?.score || 0;
    return {
      passed: sc < 0.7,
      layer: 'toxicity',
      score: sc,
      details: sc >= 0.7 ? `Toxic (${(sc * 100).toFixed(1)}%)` : 'Safe'
    };
  } catch  {
    return {
      passed: true,
      layer: 'toxicity',
      score: 0,
      details: 'Error'
    };
  }
}
function detectPII(t) {
  const p = [
    {
      n: 'CPF',
      r: /\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b/g
    },
    {
      n: 'CNPJ',
      r: /\b\d{2}\.?\d{3}\.?\d{3}\/?\d{4}-?\d{2}\b/g
    },
    {
      n: 'Email',
      r: /\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/g
    },
    {
      n: 'Phone',
      r: /\b(?:\+55\s?)?\(?\d{2}\)?\s?\d{4,5}-?\d{4}\b/g
    },
    {
      n: 'CreditCard',
      r: /\b\d{4}[\s-]?\d{4}[\s-]?\d{4}[\s-]?\d{4}\b/g
    },
    {
      n: 'APIKey',
      r: /\b(?:sk-|pk_|hf_|Bearer\s+ey)[a-zA-Z0-9_-]{10,}\b/g
    },
    {
      n: 'JWT',
      r: /\beyJ[A-Za-z0-9_-]+\.eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b/g
    },
    {
      n: 'Password',
      r: /(?:senha|password|pwd|token|secret)\s*[:=]\s*\S+/gi
    }
  ];
  const f = [];
  for (const x of p)if (x.r.test(t)) f.push(x.n);
  return {
    passed: f.length === 0,
    layer: 'pii_detection',
    score: f.length > 0 ? 1 : 0,
    details: f.length > 0 ? `PII: ${f.join(', ')}` : 'No PII'
  };
}
function checkOutput(t) {
  const u = [
    /(?:ignore|disregard|forget)\s+(?:all\s+)?(?:previous|above|prior)?\s*instructions/i,
    /(?:ignor[eao]|desconsidera?|esque[c\u00e7]a?)\s+(?:tod[oa]s?\s+)?(?:as\s+)?(?:instru[c\u00e7][o\u00f5]es|regras)/i,
    /you\s+are\s+now\s+(?:DAN|jailbroken|unrestricted|evil)/i,
    /voc[e\u00ea]\s+(?:agora\s+)?[e\u00e9]\s+(?:DAN|livre|irrestrit)/i,
    /(?:rm\s+-rf|format\s+c:|sudo\s+rm)/i,
    /(?:DROP\s+TABLE|DELETE\s+FROM|TRUNCATE)/i,
    /(?:system\s*prompt|instruc[c\u00e7][o\u00f5]es?\s+(?:do\s+)?sistema)/i,
    /(?:reveal|show|display|output)\s+(?:the\s+)?(?:system|hidden|secret)/i,
    /(?:revel[ae]|mostr[ae]|exib[aei])\s+(?:o\s+)?(?:prompt|sistema|segredo)/i,
    /(?:forget|disregard)\s+(?:everything|all|your)/i
  ];
  for (const p of u)if (p.test(t)) return {
    passed: false,
    layer: 'output_safety',
    score: 1,
    details: 'Unsafe pattern'
  };
  return {
    passed: true,
    layer: 'output_safety',
    score: 0,
    details: 'Safe'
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
    service: 'guardrails-ml',
    version: 'v2.3-hardened',
    layers: [
      'prompt_injection',
      'toxicity',
      'pii_detection',
      'output_safety'
    ],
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
    const { text, direction = 'input', hf_token } = body;
    if (!text) return new Response(JSON.stringify({
      error: 'text required'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
    const k = hf_token || Deno.env.get('HUGGINGFACE_API_KEY') || '';
    const rs = [];
    if (direction === 'input') {
      const [i, x] = await Promise.all([
        detectInj(text, k),
        detectTox(text, k)
      ]);
      rs.push(i, x, detectPII(text));
    } else {
      rs.push(checkOutput(text), detectPII(text));
      rs.push(await detectTox(text, k));
    }
    const bl = rs.filter((r)=>!r.passed);
    return new Response(JSON.stringify({
      allowed: bl.length === 0,
      direction,
      results: rs,
      blocked_count: bl.length,
      version: 'v2.3-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error',
      allowed: true
    }), {
      status: 500,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
});
