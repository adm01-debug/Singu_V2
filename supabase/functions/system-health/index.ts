import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { httpStatusForHealth } from "../_shared/health-http.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 5 });

interface ComponentCheck {
  status: "up" | "degraded" | "down" | "not_configured";
  latency_ms?: number;
  error?: string;
  last_activity?: string;
  details?: string;
}

interface ConnectionsHealth extends ComponentCheck {
  total: number;
  active: number;
  test_failures_24h: number;
  webhook_errors_24h: number;
}

/**
 * Endpoints de saude sao publicos (RUNBOOK secao C). A mensagem crua do
 * provedor pode citar host, tabela ou SQL, entao o detalhe fica no log do
 * servidor e o cliente recebe apenas uma classificacao generica.
 */
function publicError(err: unknown): string {
  console.error("[health] detalhe do provedor:", err);
  return "Falha ao consultar o servidor interno";
}

async function checkLocalDb(): Promise<ComponentCheck> {
  try {
    const start = Date.now();
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );
    const { error } = await supabase.from("profiles").select("id").limit(1);
    return {
      status: error ? "degraded" : "up",
      latency_ms: Date.now() - start,
      ...(error && { error: publicError(error) }),
    };
  } catch (e) {
    return { status: "down", error: publicError(e) };
  }
}

async function checkExternalDb(): Promise<ComponentCheck> {
  const extUrl = Deno.env.get("EXTERNAL_SUPABASE_URL");
  const extKey = Deno.env.get("EXTERNAL_SUPABASE_SERVICE_ROLE_KEY");
  if (!extUrl || !extKey) return { status: "not_configured" };
  try {
    const start = Date.now();
    const extClient = createClient(extUrl, extKey);
    const { error } = await extClient.from("companies").select("id").limit(1);
    return {
      status: error ? "degraded" : "up",
      latency_ms: Date.now() - start,
      ...(error && { error: publicError(error) }),
    };
  } catch (e) {
    return { status: "down", error: publicError(e) };
  }
}

async function checkWhatsApp(): Promise<ComponentCheck> {
  const url = Deno.env.get("EVOLUTION_API_URL");
  const key = Deno.env.get("EVOLUTION_API_KEY");
  if (!url || !key) return { status: "not_configured" };
  try {
    const start = Date.now();
    const res = await fetch(`${url}/instance/fetchInstances`, {
      headers: { apikey: key },
      signal: AbortSignal.timeout(10_000),
    });
    return {
      status: res.ok ? "up" : "degraded",
      latency_ms: Date.now() - start,
      ...(!res.ok && { error: `HTTP ${res.status}` }),
    };
  } catch (e) {
    return { status: "down", error: publicError(e) };
  }
}

async function checkEmailPipeline(): Promise<ComponentCheck> {
  const extUrl = Deno.env.get("EXTERNAL_SUPABASE_URL");
  const extKey = Deno.env.get("EXTERNAL_SUPABASE_SERVICE_ROLE_KEY");
  if (!extUrl || !extKey) return { status: "not_configured" };
  try {
    const start = Date.now();
    const extClient = createClient(extUrl, extKey);
    const { data, error } = await extClient
      .from("email_logs")
      .select("created_at")
      .order("created_at", { ascending: false })
      .limit(1);
    if (error) return { status: "degraded", latency_ms: Date.now() - start, error: publicError(error) };
    const lastEmail = data?.[0]?.created_at;
    if (!lastEmail) return { status: "degraded", details: "Sem emails registrados" };
    const hoursSince = (Date.now() - new Date(lastEmail).getTime()) / (1000 * 60 * 60);
    return {
      status: hoursSince < 1 ? "up" : hoursSince < 24 ? "degraded" : "down",
      latency_ms: Date.now() - start,
      last_activity: lastEmail,
      details: `Último email há ${Math.round(hoursSince)}h`,
    };
  } catch (e) {
    return { status: "down", error: publicError(e) };
  }
}

async function checkVoiceAI(): Promise<ComponentCheck> {
  const key = Deno.env.get("ELEVENLABS_API_KEY");
  if (!key) return { status: "not_configured" };
  try {
    const start = Date.now();
    const res = await fetch("https://api.elevenlabs.io/v1/models", {
      headers: { "xi-api-key": key },
      signal: AbortSignal.timeout(10_000),
    });
    return {
      status: res.ok ? "up" : "degraded",
      latency_ms: Date.now() - start,
      ...(!res.ok && { error: `HTTP ${res.status}` }),
    };
  } catch (e) {
    return { status: "down", error: publicError(e) };
  }
}

async function getActiveAlerts(): Promise<number | null> {
  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );
    const { count } = await supabase
      .from("alerts")
      .select("*", { count: "exact", head: true })
      .eq("dismissed", false);
    return count ?? 0;
  } catch {
    return null;
  }
}

async function checkConnectionsModule(): Promise<ConnectionsHealth> {
  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL") ?? "",
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
    );
    const since = new Date(Date.now() - 24 * 3_600_000).toISOString();

    const [{ count: total }, { count: active }, { count: failures }, { count: whErrors }] = await Promise.all([
      supabase.from("connection_configs").select("*", { count: "exact", head: true }),
      supabase.from("connection_configs").select("*", { count: "exact", head: true }).eq("is_active", true),
      supabase.from("connection_test_logs").select("*", { count: "exact", head: true }).eq("status", "error").gte("created_at", since),
      supabase.from("incoming_webhook_logs").select("*", { count: "exact", head: true }).eq("status", "error").gte("created_at", since),
    ]);

    const totalCount = total ?? 0;
    if (totalCount === 0) {
      return { status: "not_configured", total: 0, active: 0, test_failures_24h: 0, webhook_errors_24h: 0 };
    }

    const status = (failures ?? 0) > 10 || (whErrors ?? 0) > 20 ? "degraded" : "up";
    return {
      status,
      total: totalCount,
      active: active ?? 0,
      test_failures_24h: failures ?? 0,
      webhook_errors_24h: whErrors ?? 0,
      details: `${active ?? 0}/${totalCount} ativas · ${failures ?? 0} falhas de teste · ${whErrors ?? 0} erros de webhook (24h)`,
    };
  } catch (e) {
    return { status: "down", total: 0, active: 0, test_failures_24h: 0, webhook_errors_24h: 0, details: publicError(e) };
  }
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }

  // F/F60: página de status pública — rate limit por IP, sem exigência de autenticação
  const clientIp = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const rl = await limiter.checkAsync(clientIp, req);
  if (rl) return rl;

  const startTime = Date.now();

  // Run all checks in parallel
  const [database_local, database_external, whatsapp, email_pipeline, voice_ai, connections, alerts_count] =
    await Promise.all([
      checkLocalDb(),
      checkExternalDb(),
      checkWhatsApp(),
      checkEmailPipeline(),
      checkVoiceAI(),
      checkConnectionsModule(),
      getActiveAlerts(),
    ]);

  const components = { database_local, database_external, whatsapp, email_pipeline, voice_ai, connections };

  // Determine overall status
  const statuses = Object.values(components);
  const hasDown = statuses.some(c => c.status === "down");
  const hasDegraded = statuses.some(c => c.status === "degraded");
  const hasUnavailable = statuses.some(c => c.status === "not_configured");
  // "unavailable" nao existe no CHECK de system_health_snapshots nem na pagina de status:
  // componente apenas nao configurado rebaixa para degraded.
  const overallStatus: "healthy" | "degraded" | "unhealthy" = hasDown
    ? "unhealthy"
    : hasDegraded || hasUnavailable
      ? "degraded"
      : "healthy";


  const response = {
    status: overallStatus,
    timestamp: new Date().toISOString(),
    total_latency_ms: Date.now() - startTime,
    components,
    alerts_count,
    version: "3.2.0",
  };

  // Persistir snapshot (best-effort) para alimentar /admin/error-budget
  const { error: snapshotError } = await createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? ""
  ).from("system_health_snapshots").insert({
    status: overallStatus,
    total_latency_ms: response.total_latency_ms,
    components,
  });
  if (snapshotError) console.warn("Falha ao persistir snapshot de saúde", snapshotError.message);

  return new Response(JSON.stringify(response), {
    // degraded = 200: o serviço responde, está apenas lento. Quem diferencia
    // lento de fora do ar é o campo `status` do corpo (contrato do RUNBOOK).
    status: httpStatusForHealth(overallStatus),
    headers: { ...cors, "Content-Type": "application/json" },
  });
});
