import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M21 Multimodal Embedding + M22 Whisper v3 + M23 TEI v2-hardened
// verify_jwt=true
const HF_MODELS = {
  multimodal_embed: 'https://api-inference.huggingface.co/models/eagerworks/eager-embed-v1',
  whisper: 'https://api-inference.huggingface.co/models/openai/whisper-large-v3',
  caption: 'https://api-inference.huggingface.co/models/Salesforce/blip2-opt-2.7b',
  ocr: 'https://api-inference.huggingface.co/models/microsoft/trocr-large-printed',
  classify: 'https://api-inference.huggingface.co/models/facebook/bart-large-mnli'
};
async function callHF(model, body, token, isBlob = false) {
  const headers = {
    Authorization: `Bearer ${token}`
  };
  if (!isBlob) headers['Content-Type'] = 'application/json';
  const r = await fetch(model, {
    method: 'POST',
    headers,
    body: isBlob ? body : JSON.stringify(body)
  });
  if (!r.ok) return {
    error: `HF API ${r.status}: ${await r.text()}`
  };
  return r.json();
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
      actions: [
        'transcribe',
        'caption',
        'classify',
        'embed_multimodal'
      ],
      models: Object.keys(HF_MODELS),
      description: 'M21 Multimodal Embedding + M22 Whisper v3 + M23 TEI pipeline',
      version: 'v2-hardened'
    }), {
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
  try {
    const { action, text, image_url, audio_base64, labels, hf_token } = await req.json();
    const token = hf_token || Deno.env.get('HUGGINGFACE_API_KEY') || '';
    if (!token) return new Response(JSON.stringify({
      error: 'HF token required'
    }), {
      status: 400
    });
    const start = Date.now();
    let result;
    switch(action){
      case 'transcribe':
        {
          if (!audio_base64) return new Response(JSON.stringify({
            error: 'audio_base64 required'
          }), {
            status: 400
          });
          const audioBytes = Uint8Array.from(atob(audio_base64), (c)=>c.charCodeAt(0));
          result = await callHF(HF_MODELS.whisper, audioBytes.buffer, token, true);
          break;
        }
      case 'caption':
        {
          if (!image_url) return new Response(JSON.stringify({
            error: 'image_url required'
          }), {
            status: 400
          });
          result = await callHF(HF_MODELS.caption, {
            inputs: image_url
          }, token);
          break;
        }
      case 'classify':
        {
          if (!text || !labels) return new Response(JSON.stringify({
            error: 'text and labels required'
          }), {
            status: 400
          });
          result = await callHF(HF_MODELS.classify, {
            inputs: text,
            parameters: {
              candidate_labels: labels
            }
          }, token);
          break;
        }
      case 'embed_multimodal':
        {
          if (!text && !image_url) return new Response(JSON.stringify({
            error: 'text or image_url required'
          }), {
            status: 400
          });
          result = await callHF(HF_MODELS.multimodal_embed, {
            inputs: text || image_url
          }, token);
          break;
        }
      default:
        return new Response(JSON.stringify({
          error: 'action required: transcribe, caption, classify, embed_multimodal'
        }), {
          status: 400
        });
    }
    return new Response(JSON.stringify({
      action,
      result,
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
