import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M02 — Qwen3-Reranker-8B + BGE-Reranker + RRF Fusion v2-hardened
// verify_jwt=true
const RERANKERS = {
  "qwen3-reranker-8b": {
    endpoint: "https://api-inference.huggingface.co/models/Qwen/Qwen3-Reranker-8B",
    maxPairs: 100,
    cost: 0.03
  },
  "bge-reranker-v2-m3": {
    endpoint: "https://api-inference.huggingface.co/models/BAAI/bge-reranker-v2-m3",
    maxPairs: 200,
    cost: 0.01
  }
};
function rrf(embRank, rerankRank, k = 60) {
  return 1 / (k + embRank) + 1 / (k + rerankRank);
}
async function rerank(query, docs, model, token) {
  const cfg = RERANKERS[model];
  if (!cfg) throw new Error(`Unknown reranker: ${model}`);
  const pairs = docs.map((d)=>[
      query,
      (d.content || "").slice(0, 2048)
    ]);
  const scores = [];
  for(let i = 0; i < pairs.length; i += cfg.maxPairs){
    const batch = pairs.slice(i, i + cfg.maxPairs);
    const r = await fetch(cfg.endpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        inputs: batch,
        parameters: {
          truncation: true
        }
      })
    });
    if (!r.ok) throw new Error(`Reranker ${r.status}`);
    const result = await r.json();
    if (Array.isArray(result)) {
      result.forEach((item, idx)=>{
        const sc = typeof item === "number" ? item : item?.score ?? item?.[0]?.score ?? 0;
        scores.push({
          index: i + idx,
          score: sc
        });
      });
    }
  }
  return scores;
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
    const { query, documents, model = "qwen3-reranker-8b", top_k = 5, min_score = 0, hf_token } = await req.json();
    if (!query || !documents?.length) return new Response(JSON.stringify({
      error: "query and documents required"
    }), {
      status: 400
    });
    const token = hf_token || Deno.env.get("HUGGINGFACE_API_KEY") || "";
    if (!token) return new Response(JSON.stringify({
      error: "HF token required"
    }), {
      status: 400
    });
    const scores = await rerank(query, documents, model, token);
    const embRanked = [
      ...documents
    ].map((d, i)=>({
        ...d,
        oi: i,
        es: d.score || 0
      })).sort((a, b)=>b.es - a.es);
    const rerankSorted = [
      ...scores
    ].sort((a, b)=>b.score - a.score);
    const results = documents.map((doc, i)=>{
      const rs = scores.find((s)=>s.index === i)?.score || 0;
      const er = embRanked.findIndex((d)=>d.oi === i) + 1;
      const rr = rerankSorted.findIndex((s)=>s.index === i) + 1;
      return {
        id: doc.id,
        content: doc.content,
        original_score: doc.score || 0,
        rerank_score: rs,
        combined_score: rrf(er, rr),
        rank: 0,
        metadata: doc.metadata
      };
    });
    results.sort((a, b)=>b.combined_score - a.combined_score);
    results.forEach((r, i)=>r.rank = i + 1);
    const filtered = results.filter((r)=>r.rerank_score >= min_score).slice(0, top_k);
    const tokens = documents.reduce((s, d)=>s + Math.ceil((query.length + (d.content || "").length) / 4), 0);
    return new Response(JSON.stringify({
      results: filtered,
      model,
      total_candidates: documents.length,
      returned: filtered.length,
      latency_ms: Date.now() - start,
      version: "v2-hardened",
      usage: {
        total_tokens: tokens,
        cost_usd: tokens / 1e6 * (RERANKERS[model]?.cost || 0.03)
      }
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
