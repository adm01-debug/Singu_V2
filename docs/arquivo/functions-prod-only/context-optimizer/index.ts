import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M32+M35 Context Optimizer v1.2-hardened
// verify_jwt=true
const contextCache = new Map();
const CACHE_TTL = 300_000;
function selectRelevantTools(query, allTools, maxTools = 5) {
  const ql = query.toLowerCase();
  const qt = new Set(ql.split(/\s+/));
  return allTools.map((tool)=>{
    let r = 0;
    const tt = `${tool.name} ${tool.description} ${(tool.keywords || []).join(' ')}`.toLowerCase();
    const tts = new Set(tt.split(/\s+/));
    r += [
      ...qt
    ].filter((t)=>tts.has(t)).length * 2;
    for (const kw of tool.keywords || [])if (ql.includes(kw.toLowerCase())) r += 3;
    if (ql.includes(tool.name.toLowerCase())) r += 5;
    for (const w of tool.description.toLowerCase().split(/\s+/))if (w.length > 3 && ql.includes(w)) r += 1;
    return {
      ...tool,
      relevance: r
    };
  }).filter((t)=>t.relevance > 0).sort((a, b)=>b.relevance - a.relevance).slice(0, maxTools).map(({ name, description, relevance })=>({
      name,
      description,
      relevance
    }));
}
function getCached(id) {
  const e = contextCache.get(id);
  if (!e) return null;
  if (Date.now() - e.timestamp > CACHE_TTL) {
    contextCache.delete(id);
    return null;
  }
  e.hits++;
  return e.context;
}
function setCache(id, ctx) {
  if (contextCache.size > 1000) {
    const old = [
      ...contextCache.entries()
    ].sort((a, b)=>a[1].timestamp - b[1].timestamp).slice(0, 100);
    for (const [k] of old)contextCache.delete(k);
  }
  contextCache.set(id, {
    context: ctx,
    timestamp: Date.now(),
    hits: 0
  });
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
    service: 'context-optimizer',
    version: 'v1.2-hardened',
    actions: [
      'select_tools',
      'cache_context',
      'get_context',
      'build_context',
      'cache_stats'
    ],
    cache_size: contextCache.size,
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
    const { action } = body;
    switch(action){
      case 'select_tools':
        {
          const { query, tools, max_tools = 5 } = body;
          if (!query || !tools) return new Response(JSON.stringify({
            error: 'query and tools required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          const sel = selectRelevantTools(query, tools, max_tools);
          const allTok = tools.reduce((s, t)=>s + Math.ceil((t.name + t.description).length / 4), 0);
          const selTok = sel.reduce((s, t)=>s + Math.ceil((t.name + t.description).length / 4), 0);
          return new Response(JSON.stringify({
            selected_tools: sel,
            total_available: tools.length,
            loaded: sel.length,
            tokens_saved: allTok - selTok,
            savings_percent: Math.round((1 - selTok / allTok) * 100),
            version: 'v1.2-hardened'
          }), {
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
        }
      case 'cache_context':
        {
          const { session_id, context } = body;
          if (!session_id || !context) return new Response(JSON.stringify({
            error: 'session_id and context required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          setCache(session_id, context);
          return new Response(JSON.stringify({
            cached: true,
            session_id,
            cache_size: contextCache.size
          }), {
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
        }
      case 'get_context':
        {
          const { session_id } = body;
          if (!session_id) return new Response(JSON.stringify({
            error: 'session_id required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          const c = getCached(session_id);
          return new Response(JSON.stringify({
            found: !!c,
            context: c,
            cache_size: contextCache.size
          }), {
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
        }
      case 'build_context':
        {
          const { system_prompt, tools, query, session_id, max_tools = 5 } = body;
          const sel = tools ? selectRelevantTools(query || '', tools, max_tools) : [];
          const cc = session_id ? getCached(session_id) : null;
          let ctx = (system_prompt || '') + '\n\n';
          if (sel.length > 0) {
            ctx += 'Tools:\n';
            for (const t of sel)ctx += `- ${t.name}: ${t.description}\n`;
            ctx += '\n';
          }
          if (cc) ctx += `Context:\n${cc}\n\n`;
          const est = Math.ceil(ctx.length / 4);
          return new Response(JSON.stringify({
            context: ctx,
            tokenEstimate: est,
            selected_tools: sel.length,
            cached_context: !!cc
          }), {
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
        }
      case 'cache_stats':
        return new Response(JSON.stringify({
          size: contextCache.size,
          entries: [
            ...contextCache.entries()
          ].map(([k, v])=>({
              session_id: k,
              age_ms: Date.now() - v.timestamp,
              hits: v.hits,
              size: v.context.length
            }))
        }), {
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
      default:
        return new Response(JSON.stringify({
          error: 'action required'
        }), {
          status: 400,
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
    }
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
