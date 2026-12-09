import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M09 — HuggingFace Space as Tool v2-hardened
// verify_jwt=true
const POPULAR_SPACES = [
  {
    id: 'black-forest-labs/FLUX.1-schnell',
    name: 'FLUX Image Gen',
    type: 'image_gen',
    description: 'Gera imagens a partir de texto'
  },
  {
    id: 'Qwen/Qwen2.5-Max-Demo',
    name: 'Qwen Chat',
    type: 'chat',
    description: 'Chat com Qwen 2.5'
  },
  {
    id: 'stabilityai/stable-diffusion-3.5-large',
    name: 'SD 3.5',
    type: 'image_gen',
    description: 'Stable Diffusion 3.5'
  },
  {
    id: 'facebook/musicgen',
    name: 'MusicGen',
    type: 'audio',
    description: 'Gera musica a partir de texto'
  },
  {
    id: 'openai/whisper-large-v3',
    name: 'Whisper',
    type: 'transcription',
    description: 'Transcreve audio para texto'
  },
  {
    id: 'microsoft/phi-3.5-mini-instruct',
    name: 'Phi 3.5',
    type: 'chat',
    description: 'Chat com Phi 3.5'
  },
  {
    id: 'BAAI/bge-m3',
    name: 'BGE-M3 Embed',
    type: 'embedding',
    description: 'Gera embeddings multilingual'
  },
  {
    id: 'deepset/roberta-base-squad2',
    name: 'QA Roberta',
    type: 'qa',
    description: 'Question answering'
  }
];
async function callGradioSpace(spaceId, inputs, hfToken) {
  const apiUrl = `https://${spaceId.replace('/', '-').toLowerCase()}.hf.space/api/predict`;
  const altUrl = `https://api-inference.huggingface.co/models/${spaceId}`;
  const headers = {
    'Content-Type': 'application/json'
  };
  if (hfToken) headers['Authorization'] = `Bearer ${hfToken}`;
  try {
    const r = await fetch(apiUrl, {
      method: 'POST',
      headers,
      body: JSON.stringify({
        data: Array.isArray(inputs) ? inputs : [
          inputs
        ]
      })
    });
    if (r.ok) {
      const d = await r.json();
      return {
        source: 'gradio',
        data: d.data || d
      };
    }
  } catch  {}
  try {
    const r = await fetch(altUrl, {
      method: 'POST',
      headers,
      body: JSON.stringify({
        inputs: typeof inputs === 'string' ? inputs : JSON.stringify(inputs)
      })
    });
    if (r.ok) {
      const d = await r.json();
      return {
        source: 'inference_api',
        data: d
      };
    }
    return {
      source: 'error',
      error: `Status ${r.status}: ${await r.text()}`
    };
  } catch (e) {
    return {
      source: 'error',
      error: e instanceof Error ? e.message : 'Failed'
    };
  }
}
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
      spaces: POPULAR_SPACES,
      total: POPULAR_SPACES.length,
      usage: 'POST with {space_id, inputs, hf_token?}',
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  try {
    const { space_id, inputs, hf_token } = await req.json();
    if (!space_id) return new Response(JSON.stringify({
      error: 'space_id required',
      available: POPULAR_SPACES.map((s)=>s.id)
    }), {
      status: 400
    });
    const token = hf_token || Deno.env.get('HUGGINGFACE_API_KEY') || '';
    const start = Date.now();
    const result = await callGradioSpace(space_id, inputs, token);
    return new Response(JSON.stringify({
      ...result,
      space_id,
      latency_ms: Date.now() - start,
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
