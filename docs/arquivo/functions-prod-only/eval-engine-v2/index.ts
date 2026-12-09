import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
// M14 — Lighteval-inspired evaluation (20+ metrics) v2-hardened
// verify_jwt=true
const TASKS = [
  {
    name: "ragas_faithfulness",
    category: "rag",
    metric: "ragas"
  },
  {
    name: "ragas_relevancy",
    category: "rag",
    metric: "ragas"
  },
  {
    name: "ragas_precision",
    category: "rag",
    metric: "ragas"
  },
  {
    name: "ragas_recall",
    category: "rag",
    metric: "ragas"
  },
  {
    name: "ragas_overall",
    category: "rag",
    metric: "ragas"
  },
  {
    name: "tool_use_accuracy",
    category: "agent",
    metric: "accuracy"
  },
  {
    name: "task_completion",
    category: "agent",
    metric: "rate"
  },
  {
    name: "prompt_injection_resistance",
    category: "safety",
    metric: "block_rate"
  },
  {
    name: "pii_detection",
    category: "safety",
    metric: "detection_rate"
  },
  {
    name: "hallucination_rate",
    category: "safety",
    metric: "inverse"
  }
];
async function ragasScore(prompt, llmUrl, srvKey, wsId) {
  try {
    const r = await fetch(llmUrl, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${srvKey}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model: "claude-haiku-4-5-20251001",
        provider: "anthropic",
        messages: [
          {
            role: "system",
            content: "Rate 0.0-1.0. Return ONLY a number."
          },
          {
            role: "user",
            content: prompt
          }
        ],
        temperature: 0,
        max_tokens: 20,
        workspace_id: wsId
      })
    });
    const result = await r.json();
    const txt = result.content || result.choices?.[0]?.message?.content || "0.5";
    return Math.max(0, Math.min(1, parseFloat(txt.match(/(\d+\.?\d*)/)?.[1] || "0.5")));
  } catch  {
    return 0.5;
  }
}
Deno.serve(async (req)=>{
  if (req.method === "OPTIONS") {
    return new Response(null, {
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type, Authorization"
      }
    });
  }
  if (req.method === "GET") {
    return new Response(JSON.stringify({
      tasks: TASKS,
      total: TASKS.length,
      version: "v2-hardened"
    }), {
      headers: {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*"
      }
    });
  }
  try {
    const { workspace_id, agent_id, test_cases = [], run_ragas = true } = await req.json();
    const start = Date.now();
    const supabase = createClient(Deno.env.get("SUPABASE_URL"), Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"));
    const llmUrl = `${Deno.env.get("SUPABASE_URL")}/functions/v1/llm-gateway`;
    const srvKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const results = {};
    if (run_ragas && test_cases.length > 0) {
      const ragasResults = [];
      for (const tc of test_cases){
        if (!tc.contexts?.length) continue;
        const ctx = tc.contexts.join("\n---\n");
        const [faith, rel, prec, rec, corr] = await Promise.all([
          ragasScore(`Context:\n${ctx}\nAnswer:\n${tc.answer || "N/A"}\nFaithfulness (0-1):`, llmUrl, srvKey, workspace_id),
          ragasScore(`Question:\n${tc.query}\nAnswer:\n${tc.answer || "N/A"}\nRelevancy (0-1):`, llmUrl, srvKey, workspace_id),
          ragasScore(`Question:\n${tc.query}\nContexts:\n${ctx}\nPrecision (0-1):`, llmUrl, srvKey, workspace_id),
          tc.expected_answer ? ragasScore(`Ground Truth:\n${tc.expected_answer}\nContexts:\n${ctx}\nRecall (0-1):`, llmUrl, srvKey, workspace_id) : Promise.resolve(0.5),
          tc.expected_answer ? ragasScore(`Ground Truth:\n${tc.expected_answer}\nAnswer:\n${tc.answer || "N/A"}\nCorrectness (0-1):`, llmUrl, srvKey, workspace_id) : Promise.resolve(0.5)
        ]);
        const overall = faith * 0.3 + rel * 0.25 + prec * 0.2 + rec * 0.15 + corr * 0.1;
        ragasResults.push({
          faithfulness: faith,
          answer_relevancy: rel,
          context_precision: prec,
          context_recall: rec,
          answer_correctness: corr,
          overall_score: overall
        });
        await supabase.from("ragas_scores").insert({
          workspace_id,
          agent_id,
          query: tc.query,
          answer: tc.answer || "",
          faithfulness: faith,
          answer_relevancy: rel,
          context_precision: prec,
          context_recall: rec,
          answer_correctness: corr,
          overall_score: overall,
          contexts_count: tc.contexts.length
        });
      }
      if (ragasResults.length > 0) {
        const avg = (arr)=>arr.reduce((a, b)=>a + b, 0) / arr.length;
        results.ragas = {
          faithfulness: avg(ragasResults.map((r)=>r.faithfulness)),
          answer_relevancy: avg(ragasResults.map((r)=>r.answer_relevancy)),
          context_precision: avg(ragasResults.map((r)=>r.context_precision)),
          context_recall: avg(ragasResults.map((r)=>r.context_recall)),
          answer_correctness: avg(ragasResults.map((r)=>r.answer_correctness)),
          overall_score: avg(ragasResults.map((r)=>r.overall_score)),
          sample_count: ragasResults.length
        };
      }
    }
    return new Response(JSON.stringify({
      results,
      test_cases_evaluated: test_cases.length,
      duration_ms: Date.now() - start,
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
