import { createClient } from "npm:@supabase/supabase-js@2";

/**
 * Timing-safe string comparison using crypto.subtle HMAC-SHA-256.
 *
 * Design rationale
 * ─────────────────
 * • A new ephemeral HMAC key is generated on every call, so an attacker
 *   cannot pre-compute target digests offline.
 * • Both inputs are zero-padded to the same byte length before signing,
 *   so the underlying cryptographic operation always processes identical-size
 *   buffers regardless of input length.
 * • Both HMAC-SHA-256 digests are exactly 32 bytes, so the constant-time
 *   XOR accumulator loop runs exactly 32 iterations on every call — it
 *   never short-circuits.
 * • A raw byte-length XOR is OR-ed into the accumulator *before* the loop;
 *   this ensures strings of different byte lengths never compare as equal
 *   without leaking which side is longer through early termination.
 *
 * NOTE: This function is async because crypto.subtle.sign() returns a
 * Promise.  All callers (requireCronSecret, requireWebhookSecret,
 * withAuthOrServiceRole) have been updated to await it accordingly.
 *
 * @param a - First string (typically the value extracted from the request)
 * @param b - Second string (typically the expected secret from env)
 * @returns Promise resolving to true iff `a` and `b` are byte-for-byte equal
 */
export async function timingSafeStringEqual(a: string, b: string): Promise<boolean> {
  const enc = new TextEncoder();
  const aBytes: Uint8Array = enc.encode(a);
  const bBytes: Uint8Array = enc.encode(b);

  // Pad both to the same length so sign() always receives identical-size input.
  // Zero-padding is safe: the raw length difference is captured separately below.
  const maxLen = Math.max(aBytes.length, bBytes.length);
  const aPadded = new Uint8Array(maxLen);
  const bPadded = new Uint8Array(maxLen);
  aPadded.set(aBytes);
  bPadded.set(bBytes);

  // Generate a fresh ephemeral key on every call.
  // Non-extractable, sign-only — prevents any key-reuse or extraction attack.
  const key: CryptoKey = await crypto.subtle.generateKey(
    { name: "HMAC", hash: "SHA-256" },
    false,     // non-extractable
    ["sign"],
  );

  // Sign both padded buffers concurrently for efficiency.
  // Each resulting MAC is exactly 32 bytes (SHA-256 output size).
  const [macA, macB]: [ArrayBuffer, ArrayBuffer] = await Promise.all([
    crypto.subtle.sign("HMAC", key, aPadded),
    crypto.subtle.sign("HMAC", key, bPadded),
  ]);

  const macABytes = new Uint8Array(macA); // always 32 bytes
  const macBBytes = new Uint8Array(macB); // always 32 bytes

  // Seed the accumulator with the raw byte-length difference so that strings
  // of unequal length can never pass even if the padded MACs somehow collide
  // (astronomically unlikely, but defence-in-depth).
  let diff: number = aBytes.length ^ bBytes.length;
  for (let i = 0; i < macABytes.length; i++) {
    diff |= macABytes[i]! ^ macBBytes[i]!;
  }
  return diff === 0;
}

// Allowed origins for CORS — restrict to known app domains.
// ALLOWED_ORIGINS[0] e o padrao devolvido a quem nao esta na lista, entao precisa ser o
// site canonico de producao: https://singu-v2.vercel.app responde 200 com o app
// (<title>SINGU - CRM Inteligente</title>), conferido ao vivo em 01/12/2026, e e o mesmo
// valor do campo `homepage` do package.json e da allowlist que ja existia aqui.
const ALLOWED_ORIGINS = [
  "https://singu-v2.vercel.app",
  "http://localhost:8080",
  "http://localhost:3000",
];

function getOrigin(req?: Request): string {
  if (!req) return ALLOWED_ORIGINS[0];
  const origin = req.headers.get("Origin") || "";
  const isKnownOrigin = ALLOWED_ORIGINS.includes(origin);
  // So os previews da Vercel do proprio projeto. Os sufixos `.lovable.app` e
  // `.lovableproject.com` que existiam aqui liberavam qualquer app de terceiro
  // hospedado naquelas plataformas multi-tenant.
  const isAllowedPreviewOrigin = /^https:\/\/singu-v2-[a-z0-9-]+-promo-brindes-2027\.vercel\.app$/.test(origin);

  if (isKnownOrigin || isAllowedPreviewOrigin) {
    return origin;
  }

  return ALLOWED_ORIGINS[0];
}

export const corsHeaders = {
  "Access-Control-Allow-Origin": ALLOWED_ORIGINS[0],
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-webhook-idempotency-key",
};

/** Returns CORS headers scoped to the request's origin */
export function scopedCorsHeaders(req: Request) {
  return {
    "Access-Control-Allow-Origin": getOrigin(req),
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-trace-id, x-request-id, x-webhook-idempotency-key",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}

/** Resolve CORS headers — scoped when req is provided, static fallback otherwise */
export function resolveCors(req?: Request) {
  if (req) return scopedCorsHeaders(req);
  return corsHeaders;
}

/**
 * authenticateRequest — Validates JWT from the Authorization header.
 * Returns the authenticated user ID or throws "UNAUTHORIZED".
 */
export async function authenticateRequest(req: Request): Promise<string> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    throw new Error("UNAUTHORIZED");
  }
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    {
      auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
      global: { headers: { Authorization: authHeader } },
    }
  );
  const { data: { user }, error } = await supabase.auth.getUser();
  if (error || !user?.id) throw new Error("UNAUTHORIZED");
  return user.id;
}

/** Standard JSON error response with CORS headers (scoped when req provided). */
export function jsonError(message: string, status: number, req?: Request): Response {
  return new Response(
    JSON.stringify({ error: message }),
    { status, headers: { ...resolveCors(req), "Content-Type": "application/json" } }
  );
}

/**
 * jsonConflict — Resposta padronizada HTTP 409 para conflitos de versão (optimistic locking).
 * Emite payload JSON estruturado para o frontend reconhecer via campo `error: "CONCURRENT_EDIT"`.
 */
export function jsonConflict(
  payload: { entity: string; id: string; attemptedVersion: number; traceId?: string },
  req?: Request,
): Response {
  return new Response(
    JSON.stringify({
      error: "CONCURRENT_EDIT",
      entity: payload.entity,
      id: payload.id,
      attemptedVersion: payload.attemptedVersion,
      traceId: payload.traceId,
    }),
    { status: 409, headers: { ...resolveCors(req), "Content-Type": "application/json" } },
  );
}

/** Standard JSON success response with CORS headers (scoped when req provided). */
export function jsonOk(data: unknown, req?: Request): Response {
  return new Response(
    JSON.stringify(data),
    { headers: { ...resolveCors(req), "Content-Type": "application/json" } }
  );
}

/**
 * handleCorsAndMethod — Guards OPTIONS preflight and enforces POST-only.
 * Returns a Response to send immediately, or null to continue processing.
 */
export function handleCorsAndMethod(req: Request): Response | null {
  const headers = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") {
    return new Response(null, { headers });
  }
  if (req.method !== "POST") {
    return jsonError("Method not allowed", 405, req);
  }
  return null;
}

/**
 * withAuth — Runs authenticateRequest and returns 401 on failure, ou 403 quando a
 * politica de IP/pais da conta (SEGU-063) recusa o acesso.
 * Returns the user ID on success, or a Response to send on failure.
 */
export async function withAuth(req: Request): Promise<string | Response> {
  let userId: string;
  try {
    userId = await authenticateRequest(req);
  } catch {
    return jsonError("Unauthorized", 401, req);
  }
  return (await assertAccessAllowed(userId, req)) ?? userId;
}

// ─── Sentinel value for service-role callers ───
const SERVICE_ROLE_SENTINEL = "__SERVICE_ROLE__" as const;

export interface AuthenticatedCaller { userId: string; email: string | null }

/**
 * withAuthCaller - mesma validacao da withAuth, devolvendo tambem o e-mail do JWT.
 * Existe para funcoes que precisam repassar a identidade ao banco (ask-crm/AUDC-01).
 */
export async function withAuthCaller(req: Request): Promise<AuthenticatedCaller | Response> {
  const userId = await withAuth(req);
  if (userId instanceof Response) return userId;
  const authHeader = req.headers.get("Authorization") ?? "";
  const token = authHeader.startsWith("Bearer ") ? authHeader.slice(7) : "";
  try {
    const parts = token.split(".");
    if (parts.length !== 3) return { userId, email: null };
    const b64 = parts[1].replace(/-/g, "+").replace(/_/g, "/");
    const payload = JSON.parse(atob(b64));
    const email = typeof payload?.email === "string" ? payload.email : null;
    return { userId, email };
  } catch {
    return { userId, email: null };
  }
}

/**
 * isServiceRoleCaller — checks if the auth result came from a service-role key.
 */
export function isServiceRoleCaller(authResult: string): boolean {
  return authResult === SERVICE_ROLE_SENTINEL;
}

/**
 * withAuthOrServiceRole — Accepts either a verified user JWT or the exact
 * service_role secret configured in the function environment.
 */
// ---------------------------------------------------------------------------
// SEGU-063: politica de acesso por conta (IP/pais) também no servidor.
// O navegador chamava validate-access, mas quem garante o bloqueio é aqui:
// toda edge que usa withAuth ou withAuthOrServiceRole passa por esta checagem
// depois de validar o JWT. Sem settings ou sem restrição ligada, nada muda.
// Com a restrição ligada e IP/pais desconhecido a recusa é fail-closed --
// dado ausente é exatamente o que o cliente controlaria.
type RegraDeAcesso = { enable_ip_restriction?: boolean | null; enable_geo_blocking?: boolean | null };

const regrasDeAcesso = new Map<string, Promise<RegraDeAcesso | null>>();

async function regrasDoUsuario(userId: string, fetcher: typeof fetch): Promise<RegraDeAcesso | null> {
  const emCache = regrasDeAcesso.get(userId);
  if (emCache) return await emCache;
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) return null;
  const consulta = (async () => {
    try {
      const resp = await fetcher(
        `${url}/rest/v1/access_security_settings?user_id=eq.${encodeURIComponent(userId)}&select=enable_ip_restriction,enable_geo_blocking&limit=1`,
        { headers: { apikey: key, Authorization: `Bearer ${key}` } },
      );
      if (!resp.ok) return null;
      const linhas = await resp.json();
      return Array.isArray(linhas) && linhas.length > 0 ? linhas[0] as RegraDeAcesso : null;
    } catch {
      return null;
    }
  })();
  regrasDeAcesso.set(userId, consulta);
  // Cache curto: mudança de política vale em até 30s, e o custo por request fica zero.
  setTimeout(() => regrasDeAcesso.delete(userId), 30_000);
  return await consulta;
}

async function allowlistDoUsuario(userId: string, tabela: "ip_whitelist" | "geo_allowed_countries", coluna: string, fetcher: typeof fetch): Promise<string[]> {
  const url = Deno.env.get("SUPABASE_URL");
  const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !key) return [];
  try {
    const resp = await fetcher(
      `${url}/rest/v1/${tabela}?user_id=eq.${encodeURIComponent(userId)}&is_active=eq.true&select=${coluna}`,
      { headers: { apikey: key, Authorization: `Bearer ${key}` } },
    );
    if (!resp.ok) return [];
    const linhas = await resp.json();
    return Array.isArray(linhas) ? linhas.map((l) => String(l[coluna]).toUpperCase()) : [];
  } catch {
    return [];
  }
}

function mensagemDeRecusa(motivo: string): string {
  switch (motivo) {
    case "ip_blocked": return "Acesso negado: este endereco de IP nao esta liberado nesta conta.";
    case "geo_blocked": return "Acesso negado: acesso fora dos paises liberados nesta conta.";
    default: return "Nao foi possivel validar a politica de acesso desta conta.";
  }
}

function motivoDaRecusa(
  regras: RegraDeAcesso,
  ip: string | null,
  pais: string | null,
  ips: string[],
  paises: string[],
): string | null {
  if (regras.enable_ip_restriction) {
    if (!ip) return "ip_indisponivel";
    // A lista chega em maiusculas; IPv6 vem em minusculas no X-Forwarded-For.
    if (ips.length > 0 && !ips.includes(ip.toUpperCase())) return "ip_blocked";
  }
  if (regras.enable_geo_blocking) {
    if (!pais) return "geo_indisponivel";
    if (paises.length > 0 && !paises.includes(pais)) return "geo_blocked";
  }
  return null;
}

/**
 * assertAccessAllowed — devolve null quando o acesso é permitido, ou a
 * resposta 403 pronta quando a política da conta recusa este IP/país.
 */
export async function assertAccessAllowed(userId: string, req: Request): Promise<Response | null> {
  // Chamada interna (service role) não tem usuário: não é usuário da política.
  if (userId === SERVICE_ROLE_SENTINEL) return null;
  const fetcher = globalThis.fetch.bind(globalThis);
  const regras = await regrasDoUsuario(userId, fetcher);
  if (!regras || (!regras.enable_ip_restriction && !regras.enable_geo_blocking)) return null;

  const xff = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim();
  // cf-connecting-ip primeiro: o cliente consegue forjar o inicio do X-Forwarded-For.
  const ip = req.headers.get("cf-connecting-ip")?.trim() || xff || req.headers.get("x-real-ip")?.trim() || null;
  const paisBruto = (req.headers.get("cf-ipcountry") ?? req.headers.get("x-sb-country"))?.trim().toUpperCase() ?? "";
  const pais = /^[A-Z]{2}$/.test(paisBruto) ? paisBruto : null;

  const ips = regras.enable_ip_restriction ? await allowlistDoUsuario(userId, "ip_whitelist", "ip_address", fetcher) : [];
  const paises = regras.enable_geo_blocking ? await allowlistDoUsuario(userId, "geo_allowed_countries", "country_code", fetcher) : [];

  const motivo = motivoDaRecusa(regras, ip, pais, ips, paises);
  if (!motivo) return null;

  await logAccessBlocked(userId, req, motivo, ip, pais);
  return new Response(
    JSON.stringify({ error: mensagemDeRecusa(motivo), code: "ACCESS_BLOCKED", reason: motivo }),
    { status: 403, headers: { ...resolveCors(req), "Content-Type": "application/json" } },
  );
}

async function logAccessBlocked(userId: string, req: Request, motivo: string, ip: string | null, pais: string | null): Promise<void> {
  try {
    const { bestEffortWrite } = await import("./best-effort-write.ts");
    const { createClient } = await import("npm:@supabase/supabase-js@2");
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
    const cidade = req.headers.get("x-sb-city")?.slice(0, 100) ?? null;
    await bestEffortWrite(supabase.from("access_blocked_log").insert({
      user_id: userId,
      ip_address: ip,
      country_code: pais,
      city: cidade,
      user_agent: req.headers.get("user-agent")?.slice(0, 512) ?? null,
      attempted_endpoint: new URL(req.url).pathname.slice(0, 200),
      block_reason: motivo,
      reason: motivo,
    }), "access blocked log error:");
  } catch { /* log de bloqueio é best effort */ }
}

export async function withAuthOrServiceRole(req: Request): Promise<string | Response> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader?.startsWith("Bearer ")) {
    return jsonError("Unauthorized", 401, req);
  }
  const token = authHeader.slice("Bearer ".length);
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (serviceRoleKey && await timingSafeStringEqual(token, serviceRoleKey)) {
    return SERVICE_ROLE_SENTINEL;
  }

  let userId: string;
  try {
    userId = await authenticateRequest(req);
  } catch {
    return jsonError("Unauthorized", 401, req);
  }
  // SEGU-063: politica de IP/pais da conta vale para toda escrita autenticada,
  // nao so para o espelho do navegador (validate-access).
  return (await assertAccessAllowed(userId, req)) ?? userId;
}

/**
 * requireCronCaller - aceita qualquer uma das credenciais internas de cron usadas pelas funcoes:
 * o segredo agendado (x-cron-secret), a chave de servico (x-internal-key ou
 * Authorization Bearer service role) e a chave legada de pg_cron (x-cron-key). Todas por
 * comparacao de tempo constante. EF-15: exigir dois headers na mesma chamada recusava o proprio cron.
 */
export async function requireCronCaller(req: Request): Promise<Response | null> {
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
  const authHeader = req.headers.get('Authorization') ?? '';
  const bearer = authHeader.startsWith('Bearer ') ? authHeader.slice('Bearer '.length) : '';
  const candidatos = [
    [req.headers.get('x-cron-secret') ?? '', cronSecret],
    [req.headers.get('x-internal-key') ?? '', serviceRoleKey],
    [bearer, serviceRoleKey],
    [req.headers.get('x-cron-key') ?? '', cronSecret],
  ] as const;
  for (const [enviado, esperado] of candidatos) {
    if (enviado && esperado && await timingSafeStringEqual(enviado, esperado)) return null;
  }
  return jsonError('Unauthorized', 401, req);
}

/**
 * requireCronSecret — Validates `x-cron-secret` header against CRON_SECRET env.
 * Returns a 401 Response on failure, or null to continue.
 *
 * Async because the underlying secret comparison uses crypto.subtle.
 * Callers must await this function.
 */
/**
 * requireInternalCaller — aceita chamada de confiança entre funcoes.
 *
 * Uma funcao interna (cron, worker, orquestrador) pode se autenticar de duas
 * formas, ambas com segredo guardado no servidor:
 *   - `x-internal-key` igual a `SUPABASE_SERVICE_ROLE_KEY`;
 *   - `x-cron-secret` igual a `CRON_SECRET`.
 *
 * Nenhuma delas expõe o segredo no cliente: a chave so existe no ambiente das
 * Edge Functions. Retorna `null` quando a chamada e interna e um `Response`
 * 401/500 caso contrario — mesmo contrato de `requireCronSecret`.
 */
export async function requireInternalCaller(req: Request): Promise<Response | null> {
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const internalKey = req.headers.get("x-internal-key") ?? "";
  if (serviceKey && internalKey && await timingSafeStringEqual(internalKey, serviceKey)) {
    return null;
  }
  return await requireCronSecret(req);
}

export async function requireCronSecret(req: Request): Promise<Response | null> {
  const secret = Deno.env.get("CRON_SECRET");
  if (!secret) {
    console.error("CRON_SECRET not configured");
    return jsonError("Server misconfigured", 500, req);
  }
  const provided = req.headers.get("x-cron-secret") ?? "";
  if (!await timingSafeStringEqual(provided, secret)) {
    return jsonError("Unauthorized", 401, req);
  }
  return null;
}

/**
 * guardBody — size-checked JSON parse helper.
 *
 * Uses Content-Length for a fast-path rejection, then reads the actual bytes
 * to enforce the limit regardless of header spoofing. Returns a typed result
 * union so callers avoid try/catch.
 *
 * Usage:
 *   const { body, error } = await guardBody(req);
 *   if (error) return error;     // 400 or 413 Response already built
 *   const { field } = body as MyType;
 *
 * @param req      The incoming Request
 * @param maxBytes Payload size ceiling in bytes (default: 256 KB)
 */
export async function guardBody(
  req: Request,
  maxBytes = 256 * 1024,
): Promise<{ body: unknown; error: null } | { body: null; error: Response }> {
  const cl = parseInt(req.headers.get("content-length") ?? "0", 10);
  if (!isNaN(cl) && cl > maxBytes) {
    return { body: null, error: jsonError("Payload too large", 413, req) };
  }
  let buf: ArrayBuffer;
  try {
    buf = await req.arrayBuffer();
  } catch {
    return { body: null, error: jsonError("Failed to read request body", 400, req) };
  }
  if (buf.byteLength > maxBytes) {
    return { body: null, error: jsonError("Payload too large", 413, req) };
  }
  try {
    const body = JSON.parse(new TextDecoder().decode(buf));
    return { body, error: null };
  } catch {
    return { body: null, error: jsonError("Invalid JSON body", 400, req) };
  }
}

/**
 * requireWebhookSecret — Validates a custom header against an env secret.
 * @param req        The incoming request
 * @param envName    Name of the env var holding the secret (e.g. "EVOLUTION_API_SECRET")
 * @param headerName Name of the header to check (e.g. "x-evolution-secret")
 * Returns a 401 Response on failure, or null to continue.
 *
 * Async because the underlying secret comparison uses crypto.subtle.
 * Callers must await this function.
 */

/**
 * requireCronSecretOrAuth — accepts EITHER a valid x-cron-secret (scheduled
 * runs) OR an authenticated user JWT (manual button in the dashboard).
 * Fixes CR1: cron-only edges were returning 401 to the frontend buttons,
 * while scheduled runs still work unchanged.
 *
 * Returns { ok: true, userId?: string } with a verified user id when the
 * JWT path was used (cron callers pass no user). On failure returns a
 * 401 Response (or 403, access policy) to send.
 */
export async function requireCronSecretOrAuth(
  req: Request,
): Promise<{ ok: true; userId?: string } | Response> {
  const secret = Deno.env.get("CRON_SECRET");
  if (secret) {
    const provided = req.headers.get("x-cron-secret") ?? "";
    if (await timingSafeStringEqual(provided, secret)) {
      return { ok: true };
    }
  }
  const user = await withAuth(req);
  if (typeof user === "string") return { ok: true, userId: user };
  return user;
}

export async function requireWebhookSecret(
  req: Request,
  envName: string,
  headerName: string,
): Promise<Response | null> {
  const secret = Deno.env.get(envName);
  if (!secret) {
    console.error(`${envName} not configured`);
    return jsonError("Server misconfigured", 500, req);
  }
  const provided = req.headers.get(headerName) ?? "";
  if (!await timingSafeStringEqual(provided, secret)) {
    return jsonError("Unauthorized", 401, req);
  }
  return null;
}
