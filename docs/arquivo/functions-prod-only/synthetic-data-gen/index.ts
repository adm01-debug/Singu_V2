import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M15 — Synthetic Data Generator (Distilabel-inspired) v2-hardened
// verify_jwt=true
const TEMPLATES = {
  sft: {
    system: 'Voc\u00ea \u00e9 um gerador de dados de treinamento para IA. Dado um texto de refer\u00eancia, crie pares de pergunta e resposta de alta qualidade em PT-BR. As perguntas devem ser naturais e as respostas devem ser baseadas APENAS no texto fornecido.',
    prompt: 'Texto de refer\u00eancia:\n{context}\n\nGere {count} pares de pergunta e resposta no formato JSON:\n[{{"instruction": "pergunta", "output": "resposta baseada no texto"}}]\n\nRetorne APENAS o JSON, sem markdown.'
  },
  dpo: {
    system: 'Voc\u00ea gera dados para treinamento DPO. Dado um texto, crie perguntas com uma resposta boa (chosen) e uma resposta ruim (rejected).',
    prompt: 'Texto:\n{context}\n\nGere {count} exemplos no formato JSON:\n[{{"prompt": "pergunta", "chosen": "resposta boa e precisa", "rejected": "resposta ruim ou imprecisa"}}]\n\nRetorne APENAS o JSON.'
  },
  orpo: {
    system: 'Voc\u00ea gera dados para treinamento ORPO. Crie exemplos com prompt, resposta preferida e resposta rejeitada.',
    prompt: 'Texto:\n{context}\n\nGere {count} exemplos ORPO no formato JSON:\n[{{"prompt": "pergunta", "chosen": "resposta ideal completa", "rejected": "resposta fraca ou incorreta"}}]\n\nRetorne APENAS o JSON.'
  },
  classification: {
    system: 'Voc\u00ea gera dados de classifica\u00e7\u00e3o. Dado um dom\u00ednio, crie exemplos com texto e label.',
    prompt: 'Dom\u00ednio: {domain}\nLabels poss\u00edveis: {labels}\n\nGere {count} exemplos no formato JSON:\n[{{"text": "texto do exemplo", "label": "uma das labels"}}]\n\nRetorne APENAS o JSON.'
  }
};
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    headers: {
      'Access-Control-Allow-Origin': '*',
      'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
      'Access-Control-Allow-Headers': 'Content-Type, Authorization'
    }
  });
  if (req.method === 'GET') {
    return new Response(JSON.stringify({
      templates: Object.keys(TEMPLATES),
      formats: [
        'sft',
        'dpo',
        'orpo',
        'classification'
      ],
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  try {
    const { context, format = 'sft', count = 5, domain, labels, model = 'claude-haiku-4-5-20251001' } = await req.json();
    if (!context && format !== 'classification') return new Response(JSON.stringify({
      error: 'context required'
    }), {
      status: 400
    });
    if (format === 'classification' && (!domain || !labels)) return new Response(JSON.stringify({
      error: 'domain and labels required for classification'
    }), {
      status: 400
    });
    const tmpl = TEMPLATES[format] || TEMPLATES.sft;
    let prompt = tmpl.prompt.replace('{context}', context || '').replace('{count}', String(count));
    if (format === 'classification') prompt = prompt.replace('{domain}', domain).replace('{labels}', labels.join(', '));
    const url = `${Deno.env.get('SUPABASE_URL')}/functions/v1/llm-gateway`;
    const r = await fetch(url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        model,
        provider: 'anthropic',
        messages: [
          {
            role: 'system',
            content: tmpl.system
          },
          {
            role: 'user',
            content: prompt
          }
        ],
        temperature: 0.7,
        max_tokens: 2000,
        workspace_id: ''
      })
    });
    let examples = [];
    if (r.ok) {
      const d = await r.json();
      const text = d.content || d.choices?.[0]?.message?.content || '[]';
      try {
        examples = JSON.parse(text.replace(/```json|```/g, '').trim());
      } catch  {
        examples = [
          {
            error: 'Failed to parse LLM output',
            raw: text.slice(0, 500)
          }
        ];
      }
    } else {
      const sentences = (context || '').split(/[.!?]+/).filter((s)=>s.trim().length > 20);
      examples = sentences.slice(0, count).map((s)=>{
        const clean = s.trim();
        return format === 'sft' ? {
          instruction: `O que significa: ${clean.slice(0, 50)}...?`,
          output: clean
        } : {
          prompt: `Explique: ${clean.slice(0, 50)}...`,
          chosen: clean,
          rejected: 'N\u00e3o sei responder essa pergunta.'
        };
      });
    }
    const csvHeader = format === 'sft' ? 'instruction,output' : format === 'classification' ? 'text,label' : 'prompt,chosen,rejected';
    const csvRows = examples.map((e)=>{
      if (format === 'sft') return `"${(e.instruction || '').replace(/"/g, '""')}","${(e.output || '').replace(/"/g, '""')}"`;
      if (format === 'classification') return `"${(e.text || '').replace(/"/g, '""')}","${(e.label || '').replace(/"/g, '""')}"`;
      return `"${(e.prompt || '').replace(/"/g, '""')}","${(e.chosen || '').replace(/"/g, '""')}","${(e.rejected || '').replace(/"/g, '""')}"`;
    });
    return new Response(JSON.stringify({
      examples,
      count: examples.length,
      format,
      csv: `${csvHeader}\n${csvRows.join('\n')}`,
      jsonl: examples.map((e)=>JSON.stringify(e)).join('\n'),
      tip: `Use this data with autotrain-config-generator to fine-tune a model`,
      version: 'v2-hardened'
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
