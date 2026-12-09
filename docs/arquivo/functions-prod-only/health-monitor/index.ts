import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
// Health Monitor v1.2-hardened — verify_jwt=true
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  const start = Date.now();
  const supabase = createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));
  const [dbCheck, tablesCheck] = await Promise.all([
    (async ()=>{
      const s = Date.now();
      try {
        const { error } = await supabase.from('companies').select('id', {
          count: 'exact',
          head: true
        });
        return {
          status: error ? 'error' : 'healthy',
          latency_ms: Date.now() - s
        };
      } catch  {
        return {
          status: 'error',
          latency_ms: Date.now() - s
        };
      }
    })(),
    (async ()=>{
      const s = Date.now();
      const results = await Promise.all([
        'model_pricing_v2',
        'nlp_extractions',
        'guardrail_ml_logs',
        'ragas_scores',
        'embedding_configs'
      ].map((t)=>supabase.from(t).select('id', {
          count: 'exact',
          head: true
        })));
      const ok = results.every((r)=>!r.error);
      return {
        status: ok ? 'healthy' : 'degraded',
        latency_ms: Date.now() - s,
        tables_ok: results.filter((r)=>!r.error).length,
        tables_total: 5
      };
    })()
  ]);
  const allOk = dbCheck.status === 'healthy' && tablesCheck.status === 'healthy';
  return new Response(JSON.stringify({
    status: allOk ? 'healthy' : 'degraded',
    timestamp: new Date().toISOString(),
    total_latency_ms: Date.now() - start,
    checks: {
      database: dbCheck,
      hf_tables: tablesCheck,
      runtime: {
        status: 'healthy',
        deno: Deno.version.deno
      }
    },
    version: 'v1.2-hardened',
    project: 'bancodadosclientes'
  }), {
    status: allOk ? 200 : 503,
    headers: {
      'Content-Type': 'application/json',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'no-cache'
    }
  });
});
