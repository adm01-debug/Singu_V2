import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
// mapbox-proxy v2-hardened
// verify_jwt=false + x-mapbox-secret header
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
async function getSession() {
  const { data, error } = await sb.from('uapi_sessions').select('*').eq('provider', 'mapbox').eq('is_active', true).limit(1).single();
  if (error || !data) throw new Error(`No active mapbox session: ${error?.message}`);
  return data;
}
async function touchSession(id) {
  await sb.from('uapi_sessions').update({
    last_used_at: new Date().toISOString()
  }).eq('id', id);
}
async function callMB(path) {
  const s = await getSession();
  const sep = path.includes('?') ? '&' : '?';
  const url = `${s.base_url}${path}${sep}access_token=${s.api_key}`;
  const start = Date.now();
  const resp = await fetch(url);
  const text = await resp.text();
  let rb;
  try {
    rb = JSON.parse(text);
  } catch  {
    rb = text;
  }
  await touchSession(s.id);
  return {
    api: 'mapbox',
    path: path.split('?')[0],
    httpCode: resp.status,
    ms: Date.now() - start,
    bytes: text.length,
    body: rb,
    rateLimit: resp.headers.get('x-rate-limit-limit'),
    rateRemaining: resp.headers.get('x-rate-limit-remaining')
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
  // Security: require x-mapbox-secret header
  const authError = requireWebhookSecret(req, 'x-mapbox-secret', 'MAPBOX_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const url = new URL(req.url);
    const action = url.searchParams.get('action') || 'help';
    if (action === 'status') {
      const s = await getSession();
      return json({
        proxy: 'mapbox-proxy v2-hardened',
        user: s.username,
        tokenType: 'public (pk.)',
        coordFormat: 'longitude,latitude (INVERTIDO!)',
        ts: new Date().toISOString()
      });
    }
    if (action === 'test') {
      const r = await callMB('/geocoding/v5/mapbox.places/test.json?limit=1');
      return json({
        ok: r.httpCode === 200,
        ms: r.ms,
        rateLimit: r.rateLimit
      });
    }
    if (action === 'geocode') {
      const q = url.searchParams.get('q');
      if (!q) return json({
        error: 'Need ?q='
      }, 400);
      const country = url.searchParams.get('country') || 'br';
      const limit = url.searchParams.get('limit') || '5';
      const types = url.searchParams.get('types') || '';
      let path = `/geocoding/v5/mapbox.places/${encodeURIComponent(q)}.json?country=${country}&limit=${limit}&language=pt`;
      if (types) path += `&types=${types}`;
      return json(await callMB(path));
    }
    if (action === 'reverse') {
      const lng = url.searchParams.get('lng');
      const lat = url.searchParams.get('lat');
      if (!lng || !lat) return json({
        error: 'Need ?lng=&lat='
      }, 400);
      const types = url.searchParams.get('types') || '';
      let path = `/geocoding/v5/mapbox.places/${lng},${lat}.json?language=pt`;
      if (types) path += `&types=${types}`;
      return json(await callMB(path));
    }
    if (action === 'directions') {
      const coords = url.searchParams.get('coords');
      if (!coords) return json({
        error: 'Need ?coords=lng,lat;lng,lat'
      }, 400);
      const profile = url.searchParams.get('profile') || 'driving';
      const steps = url.searchParams.get('steps') || 'false';
      const geo = url.searchParams.get('geometries') || 'geojson';
      const overview = url.searchParams.get('overview') || 'simplified';
      const alternatives = url.searchParams.get('alternatives') || 'false';
      return json(await callMB(`/directions/v5/mapbox/${profile}/${coords}?geometries=${geo}&overview=${overview}&steps=${steps}&alternatives=${alternatives}&language=pt`));
    }
    if (action === 'matrix') {
      const coords = url.searchParams.get('coords');
      if (!coords) return json({
        error: 'Need ?coords='
      }, 400);
      const profile = url.searchParams.get('profile') || 'driving';
      const annotations = url.searchParams.get('annotations') || 'duration,distance';
      return json(await callMB(`/directions-matrix/v1/mapbox/${profile}/${coords}?annotations=${annotations}`));
    }
    if (action === 'isochrone') {
      const lng = url.searchParams.get('lng');
      const lat = url.searchParams.get('lat');
      if (!lng || !lat) return json({
        error: 'Need ?lng=&lat='
      }, 400);
      const profile = url.searchParams.get('profile') || 'driving';
      const minutes = url.searchParams.get('minutes') || '15,30';
      return json(await callMB(`/isochrone/v1/mapbox/${profile}/${lng},${lat}?contours_minutes=${minutes}&polygons=true`));
    }
    if (action === 'optimize') {
      const coords = url.searchParams.get('coords');
      if (!coords) return json({
        error: 'Need ?coords='
      }, 400);
      const profile = url.searchParams.get('profile') || 'driving';
      const roundtrip = url.searchParams.get('roundtrip') || 'true';
      const source = url.searchParams.get('source') || 'any';
      const destination = url.searchParams.get('destination') || 'any';
      return json(await callMB(`/optimized-trips/v1/mapbox/${profile}/${coords}?roundtrip=${roundtrip}&source=${source}&destination=${destination}&geometries=geojson&overview=simplified&language=pt`));
    }
    if (action === 'static') {
      const lng = url.searchParams.get('lng') || '-46.633';
      const lat = url.searchParams.get('lat') || '-23.550';
      const zoom = url.searchParams.get('zoom') || '12';
      const w = url.searchParams.get('w') || '600';
      const h = url.searchParams.get('h') || '400';
      const style = url.searchParams.get('style') || 'streets-v12';
      const marker = url.searchParams.get('marker');
      let overlay = '';
      if (marker) overlay = `pin-l+ff0000(${lng},${lat})/`;
      const s = await getSession();
      const imgUrl = `${s.base_url}/styles/v1/mapbox/${style}/static/${overlay}${lng},${lat},${zoom},0/${w}x${h}?access_token=${s.api_key}`;
      return json({
        url: imgUrl
      });
    }
    if (action === 'match') {
      const coords = url.searchParams.get('coords');
      if (!coords) return json({
        error: 'Need ?coords='
      }, 400);
      const profile = url.searchParams.get('profile') || 'driving';
      return json(await callMB(`/matching/v5/mapbox/${profile}/${coords}?geometries=geojson&overview=simplified`));
    }
    if (action === 'tilequery') {
      const lng = url.searchParams.get('lng');
      const lat = url.searchParams.get('lat');
      if (!lng || !lat) return json({
        error: 'Need ?lng=&lat='
      }, 400);
      const tileset = url.searchParams.get('tileset') || 'mapbox.mapbox-streets-v8';
      const radius = url.searchParams.get('radius') || '100';
      const limit = url.searchParams.get('limit') || '10';
      return json(await callMB(`/v4/${tileset}/tilequery/${lng},${lat}.json?radius=${radius}&limit=${limit}`));
    }
    if (action === 'call') {
      const path = url.searchParams.get('path');
      if (!path) return json({
        error: 'Need ?path='
      }, 400);
      return json(await callMB(path));
    }
    return json({
      proxy: 'mapbox-proxy v2-hardened',
      auth: 'x-mapbox-secret header required',
      actions: [
        'status',
        'test',
        'geocode',
        'reverse',
        'directions',
        'matrix',
        'isochrone',
        'optimize',
        'static',
        'match',
        'tilequery',
        'call'
      ]
    });
  } catch (err) {
    return json({
      error: err.message,
      ts: new Date().toISOString()
    }, 500);
  }
});
