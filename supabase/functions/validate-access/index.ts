import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { jsonError, jsonOk, handleCorsAndMethod, authenticateRequest, guardBody } from "../_shared/auth.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { rateLimit } from "../_shared/rate-limit.ts";
import { z } from "npm:zod@3.23.8";
import { avaliarAcesso, geolocalizacaoDoRequest, ipDoRequest, MENSAGENS_RECUSA } from "./politica.ts";

const bodySchema = z.object({
  ip:         z.string().ip().max(45).optional(),
  country:    z.string().length(2).optional(),
  city:       z.string().max(100).optional(),
  user_agent: z.string().max(512).optional(),
});

const limiter = rateLimit({ windowMs: 60_000, max: 20 });

Deno.serve(async (req) => {
  const corsOrMethod = handleCorsAndMethod(req);
  if (corsOrMethod) return corsOrMethod;

  // authenticateRequest e nao withAuth: a withAuth ja aplica a politica e responderia 403,
  // que o navegador trata como indisponibilidade (fail-open) em vez de encerrar a sessao.
  let userId: string;
  try {
    userId = await authenticateRequest(req);
  } catch {
    return jsonError("Unauthorized", 401, req);
  }

  const rl = await limiter.checkAsync(userId, req);
  if (rl) return rl;

  const { body: raw, error: bodyError } = await guardBody(req, 16 * 1024);
  if (bodyError) return bodyError;

  try {
    const parsed = bodySchema.safeParse(raw ?? {});
    if (!parsed.success) {
      return jsonError(parsed.error.issues[0]?.message ?? "Invalid request body", 400, req);
    }
    // FLX-16/N-6/AQ-4: IP e pais vem do servidor. O corpo e so fallback:
    // aceitar o valor do cliente permitia omitir o campo e furar o bloqueio.
    const geo = geolocalizacaoDoRequest(req.headers);
    const ip = ipDoRequest(req.headers) ?? parsed.data.ip ?? null;
    const country = geo.country ?? parsed.data.country ?? null;
    const city = geo.city ?? parsed.data.city;
    const user_agent = parsed.data.user_agent ?? req.headers.get("user-agent")?.slice(0, 512);

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Check security settings
    const { data: settings } = await supabase
      .from("access_security_settings")
      .select("*")
      .eq("user_id", userId)
      .maybeSingle();

    if (!settings) return jsonOk({ allowed: true, reason: "no_settings" }, req);

    let whitelist: string[] = [];
    if (settings.enable_ip_restriction) {
      const { data: allowedIPs } = await supabase
        .from("ip_whitelist")
        .select("ip_address")
        .eq("user_id", userId)
        .eq("is_active", true);
      whitelist = Array.isArray(allowedIPs) ? allowedIPs.map((r) => r.ip_address as string) : [];
    }
    let paisesPermitidos: string[] = [];
    if (settings.enable_geo_blocking) {
      const { data: allowedCountries } = await supabase
        .from("geo_allowed_countries")
        .select("country_code")
        .eq("user_id", userId)
        .eq("is_active", true);
      paisesPermitidos = Array.isArray(allowedCountries)
        ? allowedCountries.map((c) => String(c.country_code).toUpperCase())
        : [];
    }

    const resultado = avaliarAcesso(settings, { ip, country }, whitelist, paisesPermitidos);
    if (!resultado.allowed) {
      await bestEffortWrite(supabase.from("access_blocked_log").insert({
        user_id: userId,
        ip_address: ip,
        country_code: country,
        city,
        user_agent,
        block_reason: resultado.reason,
        reason: resultado.reason.replace("_blocked", "_not_whitelisted").replace("_indisponivel", "_unavailable"),
      }), "access_blocked_log insert error:");
      return jsonOk({ allowed: false, reason: resultado.reason, message: MENSAGENS_RECUSA[resultado.reason] }, req);
    }

    return jsonOk({ allowed: true }, req);
  } catch {
    return jsonError("Internal error", 500, req);
  }
});
