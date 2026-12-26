import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// BigQuery Proxy v3-hardened
// verify_jwt=false + x-bigquery-secret header
const SA = {
  project_id: "cnpj-matching",
  client_email: "claude-ai@cnpj-matching.iam.gserviceaccount.com",
  private_key: Deno.env.get("GCP_SA_PRIVATE_KEY") ?? "",
};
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
async function getAccessToken() {
  const now = Math.floor(Date.now() / 1000);
  const enc = (o)=>btoa(JSON.stringify(o)).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
  const header = enc({
    alg: "RS256",
    typ: "JWT"
  });
  const payload = enc({
    iss: SA.client_email,
    scope: "https://www.googleapis.com/auth/bigquery",
    aud: "https://oauth2.googleapis.com/token",
    exp: now + 3600,
    iat: now
  });
  const sigInput = `${header}.${payload}`;
  const pemBody = SA.private_key.replace(/-----BEGIN PRIVATE KEY-----|-----END PRIVATE KEY-----/g, "").replace(/\n/g, "").trim();
  const binaryKey = Uint8Array.from(atob(pemBody), (c)=>c.charCodeAt(0));
  const key = await crypto.subtle.importKey("pkcs8", binaryKey, {
    name: "RSASSA-PKCS1-v1_5",
    hash: "SHA-256"
  }, false, [
    "sign"
  ]);
  const sig = await crypto.subtle.sign("RSASSA-PKCS1-v1_5", key, new TextEncoder().encode(sigInput));
  const sigB64 = btoa(String.fromCharCode(...new Uint8Array(sig))).replace(/=/g, "").replace(/\+/g, "-").replace(/\//g, "_");
  const jwt = `${sigInput}.${sigB64}`;
  const res = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: {
      "Content-Type": "application/x-www-form-urlencoded"
    },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt
    })
  });
  const d = await res.json();
  if (!d.access_token) throw new Error(JSON.stringify(d));
  return d.access_token;
}
Deno.serve(async (req)=>{
  const corsHeaders = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "*",
    "Content-Type": "application/json"
  };
  if (req.method === "OPTIONS") return new Response(null, {
    headers: corsHeaders
  });
  // Security: require x-bigquery-secret header
  const authError = requireWebhookSecret(req, 'x-bigquery-secret', 'BIGQUERY_WEBHOOK_SECRET');
  if (authError) return authError;
  try {
    const body = await req.json();
    const { query, params, timeout_ms } = body;
    if (!query) return new Response(JSON.stringify({
      error: "query is required"
    }), {
      status: 400,
      headers: corsHeaders
    });
    const token = await getAccessToken();
    const bqRes = await fetch(`https://bigquery.googleapis.com/bigquery/v2/projects/${SA.project_id}/queries`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${token}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        query,
        queryParameters: params || [],
        useLegacySql: false,
        timeoutMs: timeout_ms || 30000,
        location: "US"
      })
    });
    const data = await bqRes.json();
    if (data.rows && data.schema) {
      const fields = data.schema.fields.map((f)=>f.name);
      const rows = data.rows.map((r)=>Object.fromEntries(fields.map((k, i)=>[
            k,
            r.f[i].v
          ])));
      return new Response(JSON.stringify({
        ok: true,
        rows,
        totalRows: data.totalRows,
        fields,
        version: 'v3-hardened'
      }), {
        headers: corsHeaders
      });
    }
    return new Response(JSON.stringify({
      ok: true,
      data,
      version: 'v3-hardened'
    }), {
      headers: corsHeaders
    });
  } catch (err) {
    return new Response(JSON.stringify({
      ok: false,
      error: String(err)
    }), {
      status: 500,
      headers: corsHeaders
    });
  }
});
