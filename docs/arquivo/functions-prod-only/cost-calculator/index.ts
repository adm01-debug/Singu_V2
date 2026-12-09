import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'POST, OPTIONS',
        'Access-Control-Allow-Headers': 'Content-Type, Authorization'
      }
    });
  }
  try {
    const { workspace_id, agent_id, period_days = 30, budget_usd = 100, usd_to_brl = 5.50 } = await req.json();
    const supabase = createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));
    const { data: pricing } = await supabase.from('model_pricing_v2').select('*');
    const priceMap = new Map((pricing || []).map((p)=>[
        p.model,
        p
      ]));
    const since = new Date();
    since.setDate(since.getDate() - period_days);
    let query = supabase.from('usage_records').select('*').gte('created_at', since.toISOString()).order('created_at', {
      ascending: false
    });
    if (workspace_id) query = query.eq('workspace_id', workspace_id);
    if (agent_id) query = query.eq('agent_id', agent_id);
    const { data: records } = await query;
    if (!records?.length) {
      return new Response(JSON.stringify({
        total_cost_usd: 0,
        total_cost_brl: 0,
        total_tokens: 0,
        total_requests: 0,
        by_model: {},
        by_day: [],
        budget_status: {
          limit: budget_usd,
          used: 0,
          percentage: 0,
          alert_level: 'ok'
        },
        version: 'v2-hardened'
      }), {
        headers: {
          'Content-Type': 'application/json',
          'Access-Control-Allow-Origin': '*'
        }
      });
    }
    const byModel = {};
    const byDay = {};
    let totalCost = 0;
    let totalTokens = 0;
    for (const r of records){
      const cost = r.cost_usd || 0;
      const tokens = (r.input_tokens || 0) + (r.output_tokens || 0);
      const model = r.model || 'unknown';
      const day = (r.created_at || '').slice(0, 10);
      totalCost += cost;
      totalTokens += tokens;
      if (!byModel[model]) byModel[model] = {
        cost: 0,
        tokens: 0,
        requests: 0
      };
      byModel[model].cost += cost;
      byModel[model].tokens += tokens;
      byModel[model].requests++;
      if (!byDay[day]) byDay[day] = {
        cost: 0,
        requests: 0
      };
      byDay[day].cost += cost;
      byDay[day].requests++;
    }
    const percentage = totalCost / budget_usd * 100;
    const alertLevel = percentage >= 100 ? 'critical' : percentage >= 80 ? 'warning' : percentage >= 50 ? 'info' : 'ok';
    const result = {
      total_cost_usd: Math.round(totalCost * 10000) / 10000,
      total_cost_brl: Math.round(totalCost * usd_to_brl * 100) / 100,
      total_tokens: totalTokens,
      total_requests: records.length,
      by_model: byModel,
      by_day: Object.entries(byDay).map(([date, data])=>({
          date,
          ...data
        })).sort((a, b)=>a.date.localeCompare(b.date)),
      budget_status: {
        limit: budget_usd,
        used: Math.round(totalCost * 10000) / 10000,
        percentage: Math.round(percentage * 10) / 10,
        alert_level: alertLevel
      }
    };
    return new Response(JSON.stringify({
      ...result,
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  } catch (error) {
    return new Response(JSON.stringify({
      error: error instanceof Error ? error.message : 'Error'
    }), {
      status: 500
    });
  }
});
