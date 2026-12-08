import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, withAuth } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 10, message: "Rate limit exceeded for health." });
const GET_ONLY_LIVENESS = true;

/**
 * Só GET/HEAD podem consultar o probe público; POST não.
 */
function isProbeMethod(req: Request): boolean {
  return req.method === "GET" || req.method === "HEAD";
}

/**
 * Probe publico minimo (EA-2): monitor externo usa a anon key e recebia 401,
 * acusando queda falsa. ?public=1 devolve so liveness - sem detalhe de
 * dependencia, contagem ou erro - para nao vazar superficie. O payload
 * detalhado continua exigindo usuario autenticado.
 */
function publicLiveness(req: Request): boolean {
  const url = new URL(req.url);
  return url.searchParams.get("public") === "1" || url.searchParams.get("public") === "true";
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });

  if (GET_ONLY_LIVENESS && isProbeMethod(req) && publicLiveness(req)) {
    const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
    const limited = await limiter.checkAsync(`health-public:${ip}`, req);
    if (limited) return limited;
    const body = JSON.stringify({ status: "ok", service: "health", timestamp: new Date().toISOString() });
    return new Response(req.method === "HEAD" ? null : body, {
      status: 200,
      headers: { ...cors, "Content-Type": "application/json", "Cache-Control": "no-store" },
    });
  }

  const authResult = await withAuth(req);
  if (authResult instanceof Response) return authResult;
  const userId = authResult;

  const limited = await limiter.checkAsync(userId, req);
  if (limited) return limited;

  const startTime = Date.now();

  const checkLocalDb = async () => {
    const t = Date.now();
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );
    try {
      const { error } = await supabase.from("profiles").select("id").limit(1);
      return { status: error ? "degraded" : "healthy", latencyMs: Date.now() - t, ...(error && { error: error.message }) };
    } catch (e) {
      return { status: "unhealthy", error: String(e) };
    }
  };

  const checkExternalDb = async () => {
    const extUrl = Deno.env.get("EXTERNAL_SUPABASE_URL");
    const extKey = Deno.env.get("EXTERNAL_SUPABASE_SERVICE_ROLE_KEY");
    if (!extUrl || !extKey) return { status: "not_configured" };
    const t = Date.now();
    try {
      const extClient = createClient(extUrl, extKey);
      const { error } = await extClient.from("companies").select("id").limit(1);
      return { status: error ? "degraded" : "healthy", latencyMs: Date.now() - t, ...(error && { error: error.message }) };
    } catch (e) {
      return { status: "unhealthy", error: String(e) };
    }
  };

  // Cada integracao tem o seu proprio check: o card do admin nao pode anunciar WhatsApp/Email/Voice
  // AI saudaveis so porque o banco respondeu. Provedor sem chave configurada fica "not_configured",
  // nunca "healthy".
  const checkProvider = (nome: string, secrets: string[]) => ({
    status: secrets.every((s) => Deno.env.get(s)) ? "configured" : "not_configured",
    missingSecretCount: secrets.filter((s) => !Deno.env.get(s)).length,
    name: nome,
  });

  const [dbResult, extResult] = await Promise.all([checkLocalDb(), checkExternalDb()]);
  const whatsappCheck = checkProvider("whatsapp", ["EVOLUTION_API_URL", "EVOLUTION_API_KEY"]);
  const emailCheck = checkProvider("email", ["RESEND_API_KEY"]);
  const voiceCheck = checkProvider("voice_ai", ["ELEVENLABS_API_KEY"]);
  const checks: Record<string, { status: string; latencyMs?: number; error?: string; name?: string; missingSecretCount?: number }> = {
    database: dbResult,
    runtime: { status: "healthy" },
    external_database: extResult,
    whatsapp: whatsappCheck,
    email: emailCheck,
    voice_ai: voiceCheck,
  };

  // Integracao nao configurada e decisao de produto (o dono pode estar sem chave), nao indisponibilidade
  // do sistema: por isso ela informa o proprio estado e nao derruba o status geral com 503.
  const infraChecks = { database: dbResult, runtime: checks.runtime, external_database: extResult };
  const statuses = Object.values(infraChecks).map((check) => check.status);
  const hasUnavailable = statuses.includes("not_configured");
  const allHealthy = statuses.every((status) => status === "healthy");
  const overall = allHealthy ? "healthy" : hasUnavailable ? "unavailable" : "degraded";
  const integrations = {
    whatsapp: whatsappCheck.status,
    email: emailCheck.status,
    voice_ai: voiceCheck.status,
    configured: [whatsappCheck, emailCheck, voiceCheck].every((c) => c.status === "configured"),
  };

  return new Response(JSON.stringify({
    status: overall,
    timestamp: new Date().toISOString(),
    totalLatencyMs: Date.now() - startTime,
    checks,
    integrations,
    version: "1.0.0",
  }), {
    status: allHealthy ? 200 : 503,
    headers: { ...cors, "Content-Type": "application/json" },
  });
});
