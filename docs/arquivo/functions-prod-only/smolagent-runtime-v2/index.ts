import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
async function discoverMCP(servers) {
  const t = [];
  for (const s of servers){
    try {
      const h = {
        'Content-Type': 'application/json'
      };
      if (s.auth?.token) h['Authorization'] = `Bearer ${s.auth.token}`;
      const ir = await fetch(s.url, {
        method: 'POST',
        headers: h,
        body: JSON.stringify({
          jsonrpc: '2.0',
          id: 1,
          method: 'initialize',
          params: {
            protocolVersion: '2024-11-05',
            capabilities: {
              tools: {
                listChanged: true
              }
            },
            clientInfo: {
              name: 'nexus',
              version: '2.0'
            }
          }
        })
      });
      if (!ir.ok) continue;
      const tr = await fetch(s.url, {
        method: 'POST',
        headers: h,
        body: JSON.stringify({
          jsonrpc: '2.0',
          id: 2,
          method: 'tools/list',
          params: {}
        })
      });
      if (!tr.ok) continue;
      const td = await tr.json();
      for (const tool of td.result?.tools || [])t.push({
        name: `${s.name}__${tool.name}`,
        description: tool.description || '',
        source: 'mcp',
        server: s
      });
    } catch  {}
  }
  return t;
}
async function callMCP(name, input, servers) {
  const [sn, ...tn] = name.split('__');
  const s = servers.find((x)=>x.name === sn);
  if (!s) throw new Error(`Server ${sn} not found`);
  const h = {
    'Content-Type': 'application/json'
  };
  if (s.auth?.token) h['Authorization'] = `Bearer ${s.auth.token}`;
  const r = await fetch(s.url, {
    method: 'POST',
    headers: h,
    body: JSON.stringify({
      jsonrpc: '2.0',
      id: Date.now(),
      method: 'tools/call',
      params: {
        name: tn.join('__'),
        arguments: input
      }
    })
  });
  const d = await r.json();
  return d.result?.content?.[0]?.text || d.result;
}
async function execCode(code, sb) {
  const s = Date.now();
  const blocked = [
    'os.system',
    'subprocess',
    'shutil.rmtree',
    '__import__'
  ];
  for (const b of blocked)if (code.includes(b)) return {
    output: '',
    error: `Blocked: ${b}`,
    ms: Date.now() - s
  };
  const k = Deno.env.get('E2B_API_KEY');
  if (!k) return {
    output: '',
    error: 'E2B_API_KEY not set',
    ms: Date.now() - s
  };
  try {
    const cr = await fetch('https://api.e2b.dev/v1/sandboxes', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${k}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        template: 'python-3.11',
        timeout: sb.timeout || 30
      })
    });
    if (!cr.ok) return {
      output: '',
      error: `E2B ${cr.status}`,
      ms: Date.now() - s
    };
    const box = await cr.json();
    const er = await fetch(`https://api.e2b.dev/v1/sandboxes/${box.id}/code/execution`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${k}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        code,
        language: 'python'
      })
    });
    const r = await er.json();
    try {
      await fetch(`https://api.e2b.dev/v1/sandboxes/${box.id}`, {
        method: 'DELETE',
        headers: {
          Authorization: `Bearer ${k}`
        }
      });
    } catch  {}
    return {
      output: r.stdout || '',
      error: r.stderr || undefined,
      ms: Date.now() - s
    };
  } catch (e) {
    return {
      output: '',
      error: String(e),
      ms: Date.now() - s
    };
  }
}
async function callLLM(msgs, c) {
  try {
    const r = await fetch(`${Deno.env.get('SUPABASE_URL')}/functions/v1/llm-gateway`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        model: c.model,
        provider: c.provider,
        messages: msgs,
        temperature: c.temp,
        max_tokens: 4096,
        workspace_id: c.workspace_id
      })
    });
    const d = await r.json();
    return {
      text: d.content || d.choices?.[0]?.message?.content || '',
      tokens: d.usage?.total_tokens || 0,
      cost: d.cost_usd || 0
    };
  } catch  {
    return {
      text: 'LLM gateway unavailable. Configure llm-gateway edge function.',
      tokens: 0,
      cost: 0
    };
  }
}
async function run(query, c) {
  const s = Date.now(), steps = [];
  let tok = 0, cost = 0;
  const mcp = await discoverMCP(c.mcp_servers || []);
  const all = [
    ...c.tools || [],
    ...mcp
  ];
  const desc = all.map((t)=>`- ${t.name}: ${t.description}`).join('\n');
  const sys = c.agent_type === 'code_agent' ? `${c.system_prompt}\nYou are a CodeAgent. Write Python code.\nTools:\n${desc}\nEnd with final_answer("answer").` : c.system_prompt;
  const msgs = [
    {
      role: 'system',
      content: sys
    },
    {
      role: 'user',
      content: query
    }
  ];
  for(let i = 0; i < c.max_iter; i++){
    const t = Date.now();
    const llm = await callLLM(msgs, c);
    tok += llm.tokens;
    cost += llm.cost;
    const txt = llm.text;
    const fa = txt.match(/final_answer\(["'](.+?)["']\)/s);
    if (fa) {
      steps.push({
        n: i + 1,
        type: 'final',
        content: fa[1],
        ms: Date.now() - t,
        tokens: llm.tokens
      });
      return {
        answer: fa[1],
        steps,
        tokens: tok,
        cost,
        ms: Date.now() - s
      };
    }
    steps.push({
      n: i + 1,
      type: 'think',
      content: txt.slice(0, 500),
      ms: Date.now() - t,
      tokens: llm.tokens
    });
    if (txt.includes('```python') && c.sandbox.enabled) {
      const cm = txt.match(/```python\n([\s\S]*?)```/);
      if (cm) {
        const r = await execCode(cm[1], c.sandbox);
        msgs.push({
          role: 'assistant',
          content: txt
        }, {
          role: 'user',
          content: `Result: ${r.error || r.output}\nUse final_answer() when done.`
        });
        continue;
      }
    }
    msgs.push({
      role: 'assistant',
      content: txt
    }, {
      role: 'user',
      content: 'Continue. Use final_answer() when done.'
    });
  }
  return {
    answer: 'Max iterations. ' + (steps.at(-1)?.content || '').slice(0, 200),
    steps,
    tokens: tok,
    cost,
    ms: Date.now() - s
  };
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  try {
    const { config, query } = await req.json();
    if (!query) return new Response(JSON.stringify({
      error: 'query required'
    }), {
      status: 400
    });
    const c = {
      agent_id: config?.agent_id || 'default',
      workspace_id: config?.workspace_id || '',
      agent_type: config?.agent_type || 'code_agent',
      model: config?.model || 'claude-sonnet-4-20250514',
      provider: config?.provider || 'anthropic',
      temp: config?.temperature || 0.3,
      max_iter: config?.max_iterations || 10,
      system_prompt: config?.system_prompt || 'You are a helpful AI agent.',
      tools: config?.tools || [],
      mcp_servers: config?.mcp_servers || [],
      sandbox: {
        enabled: config?.sandbox?.enabled ?? true,
        provider: config?.sandbox?.provider || 'e2b',
        timeout: config?.sandbox?.timeout_seconds || 30
      }
    };
    const result = await run(query, c);
    try {
      const sb = createClient(Deno.env.get('SUPABASE_URL'), Deno.env.get('SUPABASE_SERVICE_ROLE_KEY'));
      await sb.from('agent_sessions').insert({
        agent_id: c.agent_id,
        workspace_id: c.workspace_id,
        query,
        answer: result.answer,
        steps_count: result.steps.length,
        total_tokens: result.tokens,
        cost_usd: result.cost,
        duration_ms: result.ms
      });
    } catch  {}
    return new Response(JSON.stringify({
      ...result,
      version: 'v2.2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  } catch (e) {
    return new Response(JSON.stringify({
      error: e instanceof Error ? e.message : 'Error'
    }), {
      status: 500
    });
  }
});
