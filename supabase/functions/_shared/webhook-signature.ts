export function isValidIdempotencyKey(value: string): boolean {
  return /^[A-Za-z0-9_-]{16,128}$/.test(value);
}

function timingSafeEqual(expected: string, received: string): boolean {
  if (expected.length !== received.length) return false;
  let diff = 0;
  for (let index = 0; index < expected.length; index++) {
    diff |= expected.charCodeAt(index) ^ received.charCodeAt(index);
  }
  return diff === 0;
}

async function hmacSha256Hex(secret: string, message: string): Promise<string> {
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const digest = await crypto.subtle.sign("HMAC", key, enc.encode(message));
  return Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

export async function verifyWebhookHmac(
  secret: string,
  timestamp: string,
  idempotencyKey: string,
  rawBody: string,
  signature: string,
): Promise<boolean> {
  try {
    const hex = await hmacSha256Hex(secret, `${timestamp}.${idempotencyKey}.${rawBody}`);
    return timingSafeEqual(`sha256=${hex}`, signature);
  } catch {
    return false;
  }
}

/**
 * Stripe assina `t=<timestamp>,v1=<hex>` sobre `${t}.${rawBody}` (Stripe-Signature).
 * Aceita múltiplos v1 durante rotação de segredo.
 */
export async function verifyStripeSignature(
  secret: string,
  rawBody: string,
  header: string,
  toleranceSeconds: number,
  nowMs: number = Date.now(),
): Promise<{ valid: boolean; timestamp: string }> {
  try {
    let timestamp = "";
    const candidates: string[] = [];
    for (const part of header.split(",")) {
      const [key, value] = part.split("=", 2).map((piece) => piece.trim());
      if (key === "t") timestamp = value;
      else if (key === "v1" && value) candidates.push(value.toLowerCase());
    }
    if (!timestamp || candidates.length === 0) return { valid: false, timestamp };
    const ts = Number(timestamp);
    if (!Number.isFinite(ts)) return { valid: false, timestamp };
    if (Math.abs(nowMs - ts * 1000) > toleranceSeconds * 1000) return { valid: false, timestamp };
    const hex = await hmacSha256Hex(secret, `${timestamp}.${rawBody}`);
    return { valid: candidates.some((candidate) => timingSafeEqual(hex, candidate)), timestamp };
  } catch {
    return { valid: false, timestamp: "" };
  }
}

/**
 * GitHub assina `sha256=<hex>` sobre o corpo cru (X-Hub-Signature-256).
 */
export async function verifyGithubSignature(
  secret: string,
  rawBody: string,
  header: string,
): Promise<boolean> {
  try {
    const hex = await hmacSha256Hex(secret, rawBody);
    return timingSafeEqual(`sha256=${hex}`, header.trim().toLowerCase());
  } catch {
    return false;
  }
}

export type NativeSignatureProvider = "stripe" | "github" | "lovable";

/**
 * Detecta o provedor pela assinatura nativa presente no request.
 * GitHub é reconhecido pelo header, Stripe pelo formato `t=...,v1=...`;
 * qualquer outra coisa cai no HMAC próprio (Lovable/incoming-webhook).
 */
export function detectSignatureProvider(headers: Headers): NativeSignatureProvider {
  if (headers.get("x-hub-signature-256")) return "github";
  const stripe = headers.get("stripe-signature");
  if (stripe && /\bt=\d+\b/.test(stripe)) return "stripe";
  return "lovable";
}
