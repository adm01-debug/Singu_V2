import "jsr:@supabase/functions-js/edge-runtime.d.ts";
function analyzeTextLayout(text) {
  const sections = [];
  const lines = text.split('\n');
  let pos = 0;
  for(let i = 0; i < lines.length; i++){
    const line = lines[i].trim();
    if (!line) {
      pos++;
      continue;
    }
    if (line === line.toUpperCase() && line.length < 100 && line.length > 3 && !/^\d/.test(line) && !/[|\-=_]{3,}/.test(line)) {
      sections.push({
        type: line.length < 40 ? 'title' : 'heading',
        content: line,
        level: line.length < 40 ? 1 : 2,
        confidence: 0.7,
        position: pos
      });
    } else if (/^(\d+\.)+\s+/.test(line) || /^#{1,6}\s/.test(line)) {
      const level = line.startsWith('#') ? line.match(/^#+/)?.[0].length || 1 : line.match(/^(\d+\.)+/)?.[0].split('.').length || 1;
      sections.push({
        type: 'heading',
        content: line.replace(/^#+\s*/, ''),
        level,
        confidence: 0.85,
        position: pos
      });
    } else if (line.includes('|') && line.split('|').length >= 3 || line.includes('\t')) {
      let tc = line;
      while(i + 1 < lines.length && (lines[i + 1].includes('|') || lines[i + 1].includes('\t') || /^[\-=+|]+$/.test(lines[i + 1].trim()))){
        i++;
        tc += '\n' + lines[i];
      }
      sections.push({
        type: 'table',
        content: tc,
        confidence: 0.8,
        position: pos
      });
    } else if (/^[\-\*\u2022]\s/.test(line) || /^\d+[.)\-]\s/.test(line)) {
      let lc = line;
      while(i + 1 < lines.length && (/^[\-\*\u2022]\s/.test(lines[i + 1].trim()) || /^\d+[.)\-]\s/.test(lines[i + 1].trim()))){
        i++;
        lc += '\n' + lines[i].trim();
      }
      sections.push({
        type: 'list',
        content: lc,
        confidence: 0.85,
        position: pos
      });
    } else if (/!\[/.test(line) || /\[.*?\]\(.*?\.(png|jpg|svg)/i.test(line)) {
      sections.push({
        type: 'image',
        content: line,
        confidence: 0.9,
        position: pos
      });
    } else {
      let para = line;
      while(i + 1 < lines.length && lines[i + 1].trim() && !/^[\-\*\u2022#\d]/.test(lines[i + 1].trim()) && !lines[i + 1].includes('|')){
        i++;
        para += ' ' + lines[i].trim();
      }
      if (para.length > 20) sections.push({
        type: 'paragraph',
        content: para,
        confidence: 0.9,
        position: pos
      });
    }
    pos++;
  }
  return sections;
}
function smartChunk(sections, max = 1000) {
  const chunks = [];
  let h = '', c = '', s = 0;
  for (const sec of sections){
    if (sec.type === 'title' || sec.type === 'heading') {
      if (c.length > 50) chunks.push({
        content: c.trim(),
        metadata: {
          type: 'section',
          heading: h,
          position: s
        }
      });
      h = sec.content;
      c = sec.content + '\n\n';
      s = sec.position;
    } else if (sec.type === 'table') {
      if (c.length > 50) chunks.push({
        content: c.trim(),
        metadata: {
          type: 'section',
          heading: h,
          position: s
        }
      });
      c = '';
      chunks.push({
        content: sec.content,
        metadata: {
          type: 'table',
          heading: h,
          position: sec.position
        }
      });
    } else {
      if (c.length + sec.content.length > max) {
        if (c.length > 50) chunks.push({
          content: c.trim(),
          metadata: {
            type: 'section',
            heading: h,
            position: s
          }
        });
        c = sec.content + '\n\n';
        s = sec.position;
      } else c += sec.content + '\n\n';
    }
  }
  if (c.length > 50) chunks.push({
    content: c.trim(),
    metadata: {
      type: 'section',
      heading: h,
      position: s
    }
  });
  return chunks;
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
    service: 'doc-layout-analyzer',
    version: 'v1.2-hardened',
    types: [
      'title',
      'heading',
      'paragraph',
      'table',
      'list',
      'image'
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
    const { text, max_chunk_size = 1000, analyze_only = false } = body;
    if (!text) return new Response(JSON.stringify({
      error: 'text required'
    }), {
      status: 400,
      headers: {
        'Content-Type': 'application/json',
        'Access-Control-Allow-Origin': '*'
      }
    });
    const sections = analyzeTextLayout(text);
    const result = {
      sections,
      section_count: sections.length,
      types: {},
      version: 'v1.2-hardened'
    };
    for (const s of sections)result.types[s.type] = (result.types[s.type] || 0) + 1;
    if (!analyze_only) {
      const chunks = smartChunk(sections, max_chunk_size);
      result.chunks = chunks;
      result.chunk_count = chunks.length;
      result.avg_chunk_size = chunks.length ? Math.round(chunks.reduce((s, c)=>s + c.content.length, 0) / chunks.length) : 0;
    }
    return new Response(JSON.stringify(result), {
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
