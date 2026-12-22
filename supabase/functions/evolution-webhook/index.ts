import { createClient } from 'npm:@supabase/supabase-js@2';
import { requireWebhookSecret, scopedCorsHeaders, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { integrationEnabled } from "../_shared/integration-flags.ts";

import { jsonResponse, resolveInstanceOwner } from "./helpers.ts";
import { dispatchEvent, EVENTOS_CONHECIDOS } from "./dispatch.ts";
import { enfileirarFalha } from "./dlq.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 200 });

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') {
    return new Response(null, { headers: cors });
  }

  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  // Reject requests that don't carry the shared Evolution API secret
  const authCheck = await requireWebhookSecret(req, 'EVOLUTION_API_SECRET', 'apikey');
  if (authCheck) return authCheck;

  // Kill switch: `integration.evolution` = false recusa eventos da Evolution sem gravar
  // nada (503 para o provedor reenviar quando a integracao voltar).
  if (!(await integrationEnabled("evolution"))) {
    return jsonResponse({ error: "Integracao Evolution desligada por feature flag" }, 503);
  }

  const { body: rawBody, error: bodyError } = await guardBody(req, 5 * 1024 * 1024); // 5 MB — WhatsApp media payloads
  if (bodyError) return bodyError;

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
    );

    const payload = rawBody;
    const event = payload && typeof payload === 'object' && 'event' in payload ? payload.event : undefined;
    const instance = payload && typeof payload === 'object' && 'instance' in payload ? payload.instance : undefined;
    if (typeof instance !== 'string' || !instance.trim()) {
      return jsonResponse({ error: 'Invalid instance' }, 400);
    }

    if (typeof event !== 'string' || !EVENTOS_CONHECIDOS.has(event)) return jsonResponse({ status: 'ignored', event });
    let userId: string | null = null;
    try {
      userId = await resolveInstanceOwner(supabase, instance);
    } catch (error) {
      console.error('Evolution webhook owner lookup error:', error);
      await enfileirarFalha(supabase, {
        event, instance, userId: null, payload,
        motivo: error instanceof Error ? error.message : String(error),
      });
      throw error;
    }
    if (!userId) return jsonResponse({ error: 'Instância sem proprietário inequívoco' }, 403);

    // EDGE-190: falha (excecao ou 500) vai para a DLQ antes de responder 500.
    // O retry da Evolution e a fila compartilham a idempotencia por message_id.
    try {
      const response = await dispatchEvent(supabase, event, payload, instance, userId);
      if (response.status >= 500) {
        const motivo = (await response.clone().text()).slice(0, 2000) || `HTTP ${response.status}`;
        await enfileirarFalha(supabase, { event, instance, userId, payload, motivo });
      }
      return response;
    } catch (error) {
      console.error('Evolution webhook handler error:', error);
      await enfileirarFalha(supabase, {
        event, instance, userId, payload,
        motivo: error instanceof Error ? error.message : String(error),
      });
      throw error;
    }

  } catch (error) {
    console.error('Evolution webhook error:', error);
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
