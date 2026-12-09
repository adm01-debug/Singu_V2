import "jsr:@supabase/functions-js/edge-runtime.d.ts";
// BigQuery Proxy v3-hardened
// verify_jwt=false + x-bigquery-secret header
const SA = {
  project_id: "cnpj-matching",
  client_email: "claude-ai@cnpj-matching.iam.gserviceaccount.com",
  private_key: "-----BEGIN PRIVATE KEY-----\nMIIEvgIBADANBgkqhkiG9w0BAQEFAASCBKgwggSkAgEAAoIBAQDGOv3mNIyai3kS\naQlz1NXDoeLcavQPXT8uYWEOAygEgN0NGi2Pr4SMuTnGpLmJgw8ALNQRsIjGm20Y\nRvsFgeR0v5VYk5pe7rjNIUQCFrOXe5wWKTHrQWXreXN9RBvcs+d5CcXuRH8fGws3\nb7t29XdpAi0QR7FCWL7MwNjpW/YGazzc0if/WMqDSz1FGrnoPOv5+1YQtwFZkquD\nybOc0kI6H8puARwKW4Qfbn4ykrSbmTGG8ipDK1eZ6ePiNHcfXBq5sk+Ou7CAxXSG\ngQPcbEaCvLy+wF52otfthlU9gGsMxoo9He2ILwX9WhObaSXlODtEQqeJMN4WA45Q\n6D96N7DHAgMBAAECggEAXHRuMDzpKTmM5fvMd1RYwS5Tl3dgznuwuKqdcEIjm3oY\n34AKqP31ZgcL/eydRpg0WmIOJRP/rxYV22FbubVb/uHOP6pUMRvJYI8333uEFs6F\nvcZH7JArf5i9NzsZfaYA+3CF+vvCiJj98cSwnCqfn3/u0a2GbMnkb64wXSLRjCsL\ncXui01IZpBvEaiO0XdgQ4n42xz2c96OOKJNVncPY8K/fphOdDr4eOlYcxwnYxveZ\nmiCEU/YOBrAvKTgcOUfSrfyC0F4UJUfuWHIdgJwym5wukOblIgYg3hu6ToP9kInq\npKCWMNFTTK8pp70T9YgVJnBRYjTNxTIQwREykjGXMQKBgQD9pm1EvblZp5CA9FoQ\nRRhpqM1C30Pt2SEaLZ6kzk35AjkvkHfmH4xc+t/TX5HHBCt6g8cUvhi+ghNnyMQM\n+tZzHLiLx6CBvXLvP1TPhi3lxV7MN1lapVvC9LaMTJuZM8phtN5empTDmn6z91iq\n4XwACwh0hUjMTv6i9Cpi+gfPFwKBgQDIESDIR73TipVDzTG5LmOSf1n9/eSO4xHP\n0HmoRdAp1ygMzC4vDyS47hLqJdD+iTvRtNR9PyL9BQI3j9dKqUj7Jy1XPqq/+z86\nMg8lra3LmJj0LPR3nhyKhRHtuysyGWCza/NngLVUw/JQh1gLeAQVrn4i1HwTa0Dz\n/vglslC50QKBgQCaCw3HNpWvTiVjO4LK6LuHx51I5IDDnR8OX/A91JDkDiaerVUz\nq6s5+J4gJ6VHwU+KaydngH9Ui3ivie0OmPPOGv403bqrsFtx0vt1wN508aW9zkt0\n0oHk52tJz2ib5Skep5J4z9ZS6KvULf5qYOBGwmyTHzLz6XGZk0F+tKwzZwKBgEAy\nJse9JW8Mh8rCu9LEzNSEIrc6Ua17tQpuxaq2BA546HP6zFLzVAA2/EC/s6kJFfW7\nRXeO28Y+ZjC36ggd+7oDHyxggl+p2ebtiyi26w5qP6ISDruXM2dLPa5/oWOo+vt3\nhxnOFeFGIqmuVBUSBJWEcRrx/YIppyTjynImHnsRAoGBAKGaxSxRsJ4ggdDyxXih\nTRKeEdo5Diwd2dq84P8Ldn7BgXHvthOcY2a8hxFTMqnlZzovx+Th+hv6p2I16qYs\nXJMUItcqKKLk4hwgWJWiJgg3F8H0G039WEjNUiCcsMR0w+oNpLBRzjReySrYHRar\nFxpsti5KH23YFaMwgjiB3qBs\n-----END PRIVATE KEY-----\n"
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
