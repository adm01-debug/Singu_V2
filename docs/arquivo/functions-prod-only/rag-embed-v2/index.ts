import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M01 — Qwen3-Embedding-8B + BGE-M3 + Jina v3 v2-hardened
// verify_jwt=true
const PROVIDERS = {
  "qwen3-embedding-8b": {
    endpoint: "https://api-inference.huggingface.co/models/Qwen/Qwen3-Embedding-8B",
    defaultDim: 1024,
    batch: 32
  },
  "bge-m3": {
    endpoint: "https://api-inference.huggingface.co/models/BAAI/bge-m3",
    defaultDim: 1024,
    batch: 64
  },
  "jina-v3": {
    endpoint: "https://api-inference.huggingface.co/models/jinaai/jina-embeddings-v3",
    defaultDim: 1024,
    batch: 32
  }
};
const COST = {
  "qwen3-embedding-8b": 0.02,
  "bge-m3": 0.01,
  "jina-v3": 0.02
};
const TASK_PREFIX = {
  "retrieval.query": "Represent this query for retrieval: ",
  "retrieval.passage": "Represent this passage for retrieval: ",
  "classification": "Classify: ",
  "clustering": ""
};
async function embed(texts, provider, dim, task, token) {
  const cfg = PROVIDERS[provider];
  if (!cfg) throw new Error(`Unknown provider: ${provider}`);
  const prefix = TASK_PREFIX[task] || "";
  const processed = texts.map((t)=>`${prefix}${t}`);
  const allEmb = [];
  let totalTok = 0;
  for(let i = 0; i < processed.length; i += cfg.batch){
    const batch = processed.slice(i, i + cfg.batch);
    const r = await fetch(cfg.endpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        inputs: batch,
        parameters: {
          dimension: dim,
          normalize: true
        }
      })
    });
    if (!r.ok) {
      const e = await r.text();
      throw new Error(`API ${r.status}: ${e}`);
    }
    const result = await r.json();
    if (Array.isArray(result)) {
      if (Array.isArray(result[0])) allEmb.push(...result);
      else if (result[0]?.embedding) allEmb.push(...result.map((x)=>x.embedding));
    }
    totalTok += batch.reduce((s, t)=>s + Math.ceil(t.length / 4), 0);
  }
  const truncated = allEmb.map((emb)=>{
    if (emb.length <= dim) return emb;
    const t = emb.slice(0, dim);
    const n = Math.sqrt(t.reduce((s, v)=>s + v * v, 0));
    return t.map((v)=>v / n);
  });
  return {
    embeddings: truncated,
    total_tokens: totalTok
  };
}
Deno.serve(async (req)=>{
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization"
      }
    });
  }
  const start = Date.now();
  try {
    const { texts, provider = "qwen3-embedding-8b", dimension, task = "retrieval.passage", hf_token } = await req.json();
    if (!texts?.length) return new Response(JSON.stringify({
      error: "texts required"
    }), {
      status: 400
    });
    if (texts.length > 1000) return new Response(JSON.stringify({
      error: "Max 1000 texts"
    }), {
      status: 400
    });
    const token = hf_token || Deno.env.get("HUGGINGFACE_API_KEY") || "";
    if (!token) return new Response(JSON.stringify({
      error: "HF token required"
    }), {
      status: 400
    });
    const dim = dimension || PROVIDERS[provider]?.defaultDim || 1024;
    const result = await embed(texts, provider, dim, task, token);
    const cost = result.total_tokens / 1_000_000 * (COST[provider] || 0.02);
    return new Response(JSON.stringify({
      embeddings: result.embeddings,
      model: provider,
      dimension: dim,
      usage: {
        total_tokens: result.total_tokens,
        cost_usd: cost
      },
      latency_ms: Date.now() - start,
      version: "v2-hardened"
    }), {
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*"
      }
    });
  } catch (error) {
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : "Error"
    }), {
      status: 500
    });
  }
});
