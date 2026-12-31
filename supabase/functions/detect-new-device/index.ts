import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { jsonError, jsonOk, handleCorsAndMethod, withAuth, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";

const bodySchema = z.object({
  fingerprint:  z.string().min(1).max(512),
  device_name:  z.string().max(200).optional(),
  browser:      z.string().max(100).optional(),
  os:           z.string().max(100).optional(),
  ip_address:   z.string().ip().max(45).optional(),
  location:     z.string().max(200).optional(),
});

const limiter = rateLimit({ windowMs: 60_000, max: 20 });

Deno.serve(async (req) => {
  const corsOrMethod = handleCorsAndMethod(req);
  if (corsOrMethod) return corsOrMethod;

  const authResult = await withAuth(req);
  if (authResult instanceof Response) return authResult;
  const userId = authResult;

  const rl = await limiter.checkAsync(userId, req);
  if (rl) return rl;

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  try {
    const parsed = bodySchema.safeParse(rawBody);
    if (!parsed.success) {
      return jsonError(parsed.error.issues[0]?.message ?? "Invalid request body", 400, req);
    }
    const { fingerprint, device_name, browser, os, ip_address, location } = parsed.data;

    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Check if device is known
    const { data: existing } = await supabase
      .from("user_known_devices")
      .select("id, is_trusted, is_revoked, login_count")
      .eq("user_id", userId)
      .eq("device_fingerprint", fingerprint)
      .maybeSingle();

    const agora = new Date().toISOString();

    if (existing && !existing.is_revoked) {
      // Update last used (best-effort, does not affect response)
      // A tela de dispositivos mostra last_seen_at e login_count.
      await bestEffortWrite(supabase
        .from("user_known_devices")
        .update({ last_used_at: agora, last_seen_at: agora, login_count: (existing.login_count ?? 0) + 1 })
        .eq("id", existing.id), "user_known_devices update error:");

      return jsonOk({ is_new: false, is_trusted: existing.is_trusted }, req);
    }

    // Register new device
    const nomeDoAparelho = device_name ?? `${browser} em ${os}`;
    // Aparelho revogado que volta a entrar perde a marca (para poder ser revogado de novo) e é avisado.
    const voltou = Boolean(existing);
    const gravacao = existing
      ? supabase
        .from("user_known_devices")
        .update({
          is_revoked: false,
          revoked_at: null,
          is_trusted: false,
          last_used_at: agora,
          last_seen_at: agora,
          login_count: (existing.login_count ?? 0) + 1,
        })
        .eq("id", existing.id)
      : supabase
        .from("user_known_devices")
        .insert({
          user_id: userId,
          device_fingerprint: fingerprint,
          device_name: nomeDoAparelho,
          browser,
          os,
          is_trusted: false,
        });
    const { data: newDevice } = await gravacao.select("id").single();

    // Create notification (best-effort)
    if (newDevice) {
      // Sem linha de preferência vale o padrão da tela: avisar.
      const { data: preferencia } = await supabase
        .from("access_security_settings")
        .select("notify_new_device")
        .eq("user_id", userId)
        .maybeSingle();
      const avisar = preferencia?.notify_new_device !== false;

      await bestEffortWrite(supabase.from("device_login_notifications").insert({
        user_id: userId,
        device_id: newDevice.id,
        event_type: voltou ? "revoked_device_attempt" : "new_device",
        channel: avisar ? "in_app" : null,
        ip_address,
        location: location ?? null,
      }), "device_login_notifications insert error:");

      if (avisar) {
        await bestEffortWrite(supabase.from("notifications").insert({
          user_id: userId,
          // notifications_type_check só aceita info|warning|success|error|action_required.
          type: "warning",
          title: voltou ? "Dispositivo revogado voltou a entrar" : "Novo dispositivo acessou sua conta",
          message: `${nomeDoAparelho} entrou na sua conta. Se não foi você, troque a senha e encerre as outras sessões em Configurações › Segurança.`,
          action_url: "/configuracoes",
        }), "notifications insert error:");
      }
    }

    return jsonOk({ is_new: !voltou, is_trusted: false }, req);
  } catch {
    return jsonError("Internal error", 500, req);
  }
});
