import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// M27 Sentence Similarity v1.2-hardened
// verify_jwt=true
function jaccard(a, b) {
  const ta = new Set(a.toLowerCase().split(/\s+/));
  const tb = new Set(b.toLowerCase().split(/\s+/));
  const inter = new Set([
    ...ta
  ].filter((x)=>tb.has(x)));
  const union = new Set([
    ...ta,
    ...tb
  ]);
  return union.size === 0 ? 0 : inter.size / union.size;
}
function levenshtein(a, b) {
  const m = a.length, n = b.length;
  if (m === 0) return n === 0 ? 1 : 0;
  if (n === 0) return 0;
  const d = Array.from({
    length: m + 1
  }, ()=>Array(n + 1).fill(0));
  for(let i = 0; i <= m; i++)d[i][0] = i;
  for(let j = 0; j <= n; j++)d[0][j] = j;
  for(let i = 1; i <= m; i++)for(let j = 1; j <= n; j++){
    d[i][j] = Math.min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
  }
  return 1 - d[m][n] / Math.max(m, n);
}
function similarity(a, b) {
  const j = jaccard(a, b);
  const l = levenshtein(a.toLowerCase(), b.toLowerCase());
  return {
    score: j * 0.4 + l * 0.6,
    jaccard: j,
    levenshtein: l,
    method: 'jaccard+levenshtein'
  };
}
function findDuplicates(texts, threshold = 0.7) {
  const dupes = [];
  for(let i = 0; i < texts.length; i++)for(let j = i + 1; j < texts.length; j++){
    const sim = similarity(texts[i].content, texts[j].content);
    if (sim.score >= threshold) dupes.push({
      pair: [
        texts[i].id,
        texts[j].id
      ],
      score: sim.score,
      texts: [
        texts[i].content.slice(0, 100),
        texts[j].content.slice(0, 100)
      ]
    });
  }
  return dupes.sort((a, b)=>b.score - a.score);
}
function resolveEntities(entities, threshold = 0.65) {
  const groups = [];
  const used = new Set();
  for(let i = 0; i < entities.length; i++){
    if (used.has(i)) continue;
    const g = {
      canonical: entities[i].name,
      matches: [
        {
          source: entities[i].source,
          name: entities[i].name,
          score: 1
        }
      ],
      type: entities[i].type
    };
    used.add(i);
    for(let j = i + 1; j < entities.length; j++){
      if (used.has(j) || entities[i].type !== entities[j].type) continue;
      const sim = similarity(entities[i].name, entities[j].name);
      if (sim.score >= threshold) {
        g.matches.push({
          source: entities[j].source,
          name: entities[j].name,
          score: sim.score
        });
        used.add(j);
      }
    }
    if (g.matches.length > 1) groups.push(g);
  }
  return groups;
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
    service: 'sentence-similarity',
    version: 'v1.2-hardened',
    actions: [
      'compare',
      'find_duplicates',
      'resolve_entities'
    ],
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
    let result;
    switch(action){
      case 'compare':
        {
          const { text_a, text_b } = body;
          if (!text_a || !text_b) return new Response(JSON.stringify({
            error: 'text_a and text_b required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          result = similarity(text_a, text_b);
          break;
        }
      case 'find_duplicates':
        {
          const { texts, threshold = 0.7 } = body;
          if (!texts?.length) return new Response(JSON.stringify({
            error: 'texts required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          result = {
            duplicates: findDuplicates(texts, threshold),
            total_compared: texts.length * (texts.length - 1) / 2
          };
          break;
        }
      case 'resolve_entities':
        {
          const { entities, threshold = 0.65 } = body;
          if (!entities?.length) return new Response(JSON.stringify({
            error: 'entities required'
          }), {
            status: 400,
            headers: {
              'Content-Type': 'application/json',
              'Access-Control-Allow-Origin': '*'
            }
          });
          result = {
            resolved: resolveEntities(entities, threshold),
            total_entities: entities.length
          };
          break;
        }
      default:
        return new Response(JSON.stringify({
          error: 'action required: compare, find_duplicates, resolve_entities'
        }), {
          status: 400,
          headers: {
            'Content-Type': 'application/json',
            'Access-Control-Allow-Origin': '*'
          }
        });
    }
    return new Response(JSON.stringify({
      ...result,
      version: 'v1.2-hardened'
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
      status: 500,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
  }
});
