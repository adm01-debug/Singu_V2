import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// bigquery-cnpj-proxy v2-hardened
// verify_jwt=false + x-bigquery-secret header
const SUPABASE_URL = Deno.env.get('SUPABASE_URL');
const SUPABASE_SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
const sb = createClient(SUPABASE_URL, SUPABASE_SERVICE_KEY);
function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let result = 0;
  for(let i = 0; i < a.length; i++)result |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return result === 0;
}
function requireWebhookSecret(req, headerName, envKey) {
  const secret = Deno.env.get(envKey);
  if (!secret) return new Response(JSON.stringify({
    error: `${envKey} not configured`
  }), {
    status: 500,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  const provided = req.headers.get(headerName);
  if (!provided || !constantTimeEqual(provided, secret)) return new Response(JSON.stringify({
    error: 'Unauthorized'
  }), {
    status: 401,
    headers: {
      'Content-Type': 'application/json'
    }
  });
  return null;
}
const SA_EMAIL = 'claude-ai@cnpj-matching.iam.gserviceaccount.com';
const SA_KEY = `-----BEGIN PRIVATE KEY-----
MIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQDGOv3mNIyai3kS
aQlz1NXDoeLcavQPXT8uYWEOAygEgN0NGi2Pr4SMuTnGpLmJgw8ALNQRsIjGm20Y
RvsFgeR0v5VYk5pe7rjNIUQCFrOXe5wWKTHrQWXreXN9RBvcs+d5CcXuRH8fGws3
b7t29XdpAi0QR7FCWL7MwNjpW/YGazzc0if/WMqDSz1FGrnoPOv5+1YQtwFZkquD
ybOc0kI6H8puARwKW4Qfbn4ykrSbmTGG8ipDK1eZ6ePiNHcfXBq5sk+Ou7CAxXSG
gQPcbEaCvLy+wF52otfthlU9gGsMxoo9He2ILwX9WhObaSXlODtEQqeJMN4WA45Q
6D96N7DHAgMBAAECggEAXHRuMDzpKTmM5fvMd1RYwS5Tl3dgznuwuKqdcEIjm3oY
34AKqP31ZgcL/eydRpg0WmIOJRP/rxYV22FbubVb/uHOP6pUMRvJYI8333uEFs6F
vcZH7JArf5i9NzsZfaYA+3CF+vvCiJj98cSwnCqfn3/u0a2GbMnkb64wXSLRjCsL
cXui01IZpBvEaiO0XdgQ4n42xz2c96OOKJNVncPY8K/fphOdDr4eOlYcxwnYxveZ
miCEU/YOBrAvKTgcOUfSrfyC0F4UJUfuWHIdgJwym5wukOblIgYg3hu6ToP9kInq
pKCWMNFTTK8pp70T9YgVJnBRYjTNxTIQwREykjGXMQKBgQD9pm1EvblZp5CA9FoQ
RRhpqM1C30Pt2SEaLZ6kzk35AjkvkHfmH4xc+t/TX5HHBCt6g8cUvhi+ghNnyMQM
+tZzHLiLx6CBvXLvP1TPhi3lxV7MN1lapVvC9LaMTJuZM8phtN5empTDmn6z91iq
4XwACwh0hUjMTv6i9Cpi+gfPFwKBgQDIESDIR73TipVDzTG5LmOSf1n9/eSO4xHP
0HmoRdAp1ygMzC4vDyS47hLqJdD+iTvRtNR9PyL9BQI3j9dKqUj7Jy1XPqq/+z86
Mg8lra3LmJj0LPR3nhyKhRHtuysyGWCza/NngLVUw/JQh1gLeAQVrn4i1HwTa0Dz
/vglslC50QKBgQCaCw3HNpWvTiVjO4LK6LuHx51I5IDDnR8OX/A91JDkDiaerVUz
q6s5+J4gJ6VHwU+KaydngH9Ui3ivie0OmPPOGv403bqrsFtx0vt1wN508aW9zkt0
0oHk52tJz2ib5Skep5J4z9ZS6KvULf5qYOBGwmyTHzLz6XGZk0F+tKwzZwKBgEAy
Jse9JW8Mh8rCu9LEzNSEIrc6Ua17tQpuxaq2BA546HP6zFLzVAA2/EC/s6kJFfW7
RXeO28Y+ZjC36ggd+7oDHyxggl+p2ebtiyi26w5qP6ISDruXM2dLPa5/oWOo+vt3
hxnOFeFGIqmuVBUSBJWEcRrx/YIppyTjynImHnsRAoGBAKGaxSxRsJ4ggdDyxXih
TRKeEdo5Diwd2dq84P8Ldn7BgXHvthOcY2a8hxFTMqnlZzovx+Th+hv6p2I16qYs
XJMUItcqKKLk4hwgWJWiJgg3F8H0G039WEjNUiCcsMR0w+oNpLBRzjReySrYHRar
Fxpsti5KH23YFaMwgjiB3qBs
-----END PRIVATE KEY-----`;
const PROJECT = 'cnpj-matching';
const DATASET = 'cnpj_matching';
let cachedToken = null;
async function getAccessToken() {
  if (cachedToken && Date.now() < cachedToken.expires - 60000) return cachedToken.token;
  const now = Math.floor(Date.now() / 1000);
  const header = btoa(JSON.stringify({
    alg: 'RS256',
    typ: 'JWT'
  })).replace(/=/g, '');
  const payload = btoa(JSON.stringify({
    iss: SA_EMAIL,
    scope: 'https://www.googleapis.com/auth/bigquery',
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600
  })).replace(/=/g, '');
  const key = await crypto.subtle.importKey('pkcs8', pemToBuffer(SA_KEY), {
    name: 'RSASSA-PKCS1-v1_5',
    hash: 'SHA-256'
  }, false, [
    'sign'
  ]);
  const sig = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, new TextEncoder().encode(`${header}.${payload}`));
  const jwt = `${header}.${payload}.${arrayToBase64url(new Uint8Array(sig))}`;
  const resp = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-www-form-urlencoded'
    },
    body: `grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Ajwt-bearer&assertion=${jwt}`
  });
  const data = await resp.json();
  cachedToken = {
    token: data.access_token,
    expires: Date.now() + (data.expires_in || 3600) * 1000
  };
  return data.access_token;
}
function pemToBuffer(pem) {
  const b64 = pem.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----| |\n/g, '');
  const bin = atob(b64);
  const buf = new Uint8Array(bin.length);
  for(let i = 0; i < bin.length; i++)buf[i] = bin.charCodeAt(i);
  return buf.buffer;
}
function arrayToBase64url(arr) {
  return btoa(String.fromCharCode(...arr)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '');
}
async function queryBQ(sql, maxResults = 100) {
  const token = await getAccessToken();
  const start = Date.now();
  const resp = await fetch(`https://bigquery.googleapis.com/bigquery/v2/projects/${PROJECT}/queries`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${token}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      query: sql,
      useLegacySql: false,
      maxResults
    })
  });
  const data = await resp.json();
  const schema = (data.schema?.fields || []).map((f)=>f.name);
  const rows = (data.rows || []).map((r)=>{
    const obj = {};
    r.f.forEach((f, i)=>{
      obj[schema[i]] = f.v;
    });
    return obj;
  });
  return {
    ms: Date.now() - start,
    totalRows: data.totalRows,
    rows,
    schema,
    jobComplete: data.jobComplete
  };
}
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  'Access-Control-Allow-Headers': '*',
  'Content-Type': 'application/json'
};
function json(data, status = 200) {
  return new Response(JSON.stringify(data, null, 2), {
    status,
    headers: CORS
  });
}
Deno.serve(async (req)=>{
  if (req.method === 'OPTIONS') return new Response(null, {
    status: 204,
    headers: CORS
  });
  // Security: require x-bigquery-secret header
  const authError = requireWebhookSecret(req, 'x-bigquery-secret', 'BIGQUERY_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const r = await queryBQ(`SELECT COUNT(*) as total FROM \`${PROJECT}.${DATASET}.empresas_busca\``);
      return json({
        proxy: 'bigquery-cnpj-proxy v2-hardened',
        project: PROJECT,
        dataset: DATASET,
        tables: 36,
        empresas_busca: r.rows[0]?.total,
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await queryBQ('SELECT 1 as ok');
      return json({
        ok: r.rows[0]?.ok === '1',
        ms: r.ms
      });
    }
    if (action === 'tables') {
      const token = await getAccessToken();
      const resp = await fetch(`https://bigquery.googleapis.com/bigquery/v2/projects/${PROJECT}/datasets/${DATASET}/tables?maxResults=50`, {
        headers: {
          'Authorization': `Bearer ${token}`
        }
      });
      const data = await resp.json();
      return json({
        tables: (data.tables || []).map((t)=>({
            id: t.tableReference.tableId,
            rows: t.numRows,
            mb: (parseInt(t.numBytes || '0') / 1024 / 1024).toFixed(1)
          }))
      });
    }
    if (action === 'schema') {
      const table = url.searchParams.get('table') || 'empresas_busca';
      const token = await getAccessToken();
      const resp = await fetch(`https://bigquery.googleapis.com/bigquery/v2/projects/${PROJECT}/datasets/${DATASET}/tables/${table}`, {
        headers: {
          'Authorization': `Bearer ${token}`
        }
      });
      const data = await resp.json();
      return json({
        table,
        rows: data.numRows,
        mb: (parseInt(data.numBytes || '0') / 1024 / 1024).toFixed(1),
        fields: (data.schema?.fields || []).map((f)=>({
            name: f.name,
            type: f.type
          }))
      });
    }
    if (action === 'search') {
      const q = url.searchParams.get('q');
      if (!q) return json({
        error: 'Need ?q=empresa name'
      }, 400);
      const limit = url.searchParams.get('limit') || '20';
      return json(await queryBQ(`SELECT * FROM \`${PROJECT}.${DATASET}.empresas_busca\` WHERE LOWER(nome_busca) LIKE '%${q.toLowerCase().replace(/'/g, "''")}%' OR LOWER(nome_crm) LIKE '%${q.toLowerCase().replace(/'/g, "''")}%' LIMIT ${limit}`));
    }
    if (action === 'matches') {
      const type = url.searchParams.get('type') || 'seguros';
      const limit = url.searchParams.get('limit') || '20';
      return json(await queryBQ(`SELECT * FROM \`${PROJECT}.${DATASET}.matches_${type}\` LIMIT ${limit}`));
    }
    if (action === 'municipios') {
      const q = url.searchParams.get('q') || '';
      const uf = url.searchParams.get('uf') || '';
      let sql = `SELECT * FROM \`${PROJECT}.${DATASET}.municipios_norm\``;
      const where = [];
      if (q) where.push(`LOWER(municipio) LIKE '%${q.toLowerCase()}%'`);
      if (uf) where.push(`uf = '${uf.toUpperCase()}'`);
      if (where.length) sql += ` WHERE ${where.join(' AND ')}`;
      sql += ' LIMIT 50';
      return json(await queryBQ(sql));
    }
    if (action === 'query') {
      if (req.method !== 'POST') return json({
        error: 'POST required with {sql:"SELECT..."}'
      }, 405);
      const b = await req.json();
      if (!b.sql) return json({
        error: 'Need {sql:"SELECT..."}'
      }, 400);
      const limit = parseInt(url.searchParams.get('limit') || '100');
      return json(await queryBQ(b.sql, limit));
    }
    return json({
      proxy: 'bigquery-cnpj-proxy v2-hardened',
      auth: 'x-bigquery-secret header required',
      project: PROJECT,
      dataset: DATASET,
      actions: [
        'status',
        'test',
        'tables',
        'schema',
        'search',
        'matches',
        'municipios',
        'query'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
