export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-bitrix-secret, x-evolution-secret, x-lux-secret, x-cron-secret"
};
/** Standard JSON error response with CORS headers. */ export function jsonError(message, status) {
  return new Response(JSON.stringify({
    error: message
  }), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json"
    }
  });
}
/** Constant-time string comparison to mitigate timing attacks. */ function constantTimeEqual(a, b) {
  if (a.length !== b.length) return false;
  let mismatch = 0;
  for(let i = 0; i < a.length; i++){
    mismatch |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return mismatch === 0;
}
/**
 * requireWebhookSecret — Validates a shared secret in a custom header for
 * third-party webhooks (Bitrix24, Evolution API, n8n, etc.).
 * Constant-time comparison prevents timing attacks.
 */ export function requireWebhookSecret(req, envVarName, headerName) {
  const expected = Deno.env.get(envVarName);
  if (!expected) {
    console.error(`[security] ${envVarName} not configured — webhook is OPEN`);
    return jsonError("Webhook secret not configured on server", 503);
  }
  const got = req.headers.get(headerName) ?? "";
  if (!constantTimeEqual(got, expected)) {
    console.warn(`[security] Invalid webhook secret on ${headerName}`);
    return jsonError("Invalid webhook secret", 401);
  }
  return null;
}
/**
 * sanitizePhone — Strips all non-digits and limits to E.164 length.
 * Returns empty string if result is too short to be valid.
 */ export function sanitizePhone(raw) {
  if (!raw) return "";
  let phone = String(raw).replace(/\D/g, "").slice(0, 15);
  if (phone.startsWith("55") && phone.length > 11) {
    phone = phone.substring(2);
  }
  return phone.length >= 8 ? phone : "";
}
