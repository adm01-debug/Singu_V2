import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, guardBody } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";
import { validate } from "../_shared/validate.ts";
import { dispatchEvent } from "../evolution-webhook/dispatch.ts";

interface EvolutionDlqRow {
  id: string;
  event: string;
  instance_name: string;
  user_id: string | null;
  payload: Record<string, unknown>;
  attempts: number;
  max_attempts: number;
  claimed_by: string;
}

/**
 * EDGE-190: reprocessa a DLQ da Evolution com backoff exponencial (2^n minutos).
 * Cron a cada 5 minutos. Aceita disparo manual via POST { id }.
 */
Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  const guard = await requireCronSecretOrAdmin(req);
  if (guard instanceof Response) return guard;

  const { body: rawBody, error: bodyError } = await guardBody(req, 32 * 1024);
  if (bodyError) return bodyError;

  const responder = (body: unknown, status: number) => new Response(JSON.stringify(body), {
    status, headers: { ...cors, "Content-Type": "application/json" },
  });

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  let manualId: string | null = null;
  if (req.method === "POST" && rawBody) {
    const vdq = validate(rawBody, { id: { type: 'string', maxLength: 36 } });
    if (!vdq.ok) return responder({ error: "Identificador de fila inválido" }, 400);
    if (vdq.data.id) manualId = vdq.data.id as string;
  }

  // Claim atomicamente antes de qualquer trabalho: um erro aqui e transparente
  // (nada foi movido, o cron seguinte tenta de novo).
  const { data: claimed, error: claimError } = await admin.rpc("claim_evolution_webhook_dlq_batch", {
    p_batch_size: manualId ? 1 : 20,
    p_lease_minutes: 5,
  }).returns<EvolutionDlqRow[]>();

  if (claimError) {
    console.error("process-evolution-dlq claim error:", claimError.message);
    return responder({ error: "Internal server error" }, 500);
  }

  const rows = ((claimed ?? []) as EvolutionDlqRow[]).filter(row => !manualId || row.id === manualId);
  if (rows.length === 0) return responder({ processed: 0, results: [] }, 200);

  const resolvedAt = new Date().toISOString();
  const results: { id: string; status: string }[] = [];
  const updates: Record<string, unknown>[] = [];

  for (const row of rows) {
    const base = { attempts: row.attempts, lease_expires_at: null, claimed_by: null };

    if (!row.user_id) {
      updates.push({ ...base, id: row.id, status: "abandoned", resolved_at: resolvedAt, last_error: "Dono da instância removido" });
      results.push({ id: row.id, status: "abandoned" });
      continue;
    }

    let status: string;
    let motivo: string | null = null;
    try {
      const response = await dispatchEvent(admin, row.event, row.payload, row.instance_name, row.user_id);
      if (response.status < 400) {
        status = "succeeded";
      } else {
        motivo = (await response.text()).slice(0, 2000) || `HTTP ${response.status}`;
        // 4xx e payload rejeitado pelo handler: repetir daria o mesmo resultado.
        status = response.status < 500 || row.attempts >= row.max_attempts ? "failed" : "pending";
      }
    } catch (error) {
      motivo = (error instanceof Error ? error.message : String(error)).slice(0, 2000);
      status = row.attempts >= row.max_attempts ? "failed" : "pending";
      console.error(`process-evolution-dlq erro no evento ${row.event} (${row.id}):`, motivo);
    }

    if (status === "succeeded") {
      updates.push({ ...base, id: row.id, status, resolved_at: resolvedAt, last_error: null });
      results.push({ id: row.id, status });
    } else if (status === "pending") {
      const nextRetry = new Date(Date.now() + Math.pow(2, row.attempts) * 60_000).toISOString();
      updates.push({ ...base, id: row.id, status, next_retry_at: nextRetry, last_error: motivo });
      results.push({ id: row.id, status });
    } else {
      updates.push({ ...base, id: row.id, status, resolved_at: resolvedAt, last_error: motivo });
      results.push({ id: row.id, status });
    }
  }

  // Confirma cada desfecho apenas se a linha ainda e a reivindicacao deste worker.
  const confirmed = await Promise.all(updates.map(async ({ id, ...values }) => {
    const { data, error } = await admin.from("evolution_webhook_dlq")
      .update(values)
      .eq("id", id).eq("status", "processing").eq("claimed_by", rows.find(r => r.id === id)!.claimed_by)
      .select("id");
    if (error) console.error("process-evolution-dlq update error:", error.message);
    return !error && data?.length === 1;
  }));
  if (confirmed.some(ok => !ok)) {
    console.error("process-evolution-dlq: falha ao confirmar resultados");
    return responder({ processed: results.length, results, confirmed: false }, 500);
  }

  return responder({ processed: results.length, results }, 200);
});
