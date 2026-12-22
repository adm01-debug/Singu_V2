import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, guardBody } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";
import { validate } from "../_shared/validate.ts";
import { dispatchEvent } from "../evolution-webhook/dispatch.ts";
import { resolveInstanceOwner } from "../evolution-webhook/helpers.ts";

interface EvolutionDlqRow {
  id: string;
  event: string;
  instance_name: string;
  user_id: string | null;
  payload: Record<string, unknown>;
  lease_expires_at?: string | null;
  attempts: number;
  max_attempts: number;
  claimed_by: string;
}

interface Desfecho {
  status: "succeeded" | "pending" | "failed" | "abandoned";
  motivo: string | null;
}

type Admin = SupabaseClient;

function textoDoErro(error: unknown): string {
  return (error instanceof Error ? error.message : String(error)).slice(0, 2000);
}

// A falha pode ter sido justamente na consulta do dono da instancia: tenta de
// novo agora. So devolve null para instancia sem dono (nada a fazer) ou quando
// a propria consulta falha de novo.
async function ownerDaInstancia(admin: Admin, row: EvolutionDlqRow): Promise<{ ownerId: string | null; erro: string | null }> {
  if (row.user_id) return { ownerId: row.user_id, erro: null };
  try {
    return { ownerId: await resolveInstanceOwner(admin, row.instance_name), erro: null };
  } catch (error) {
    console.error(`process-evolution-dlq falha ao resolver dono (${row.id}):`, textoDoErro(error));
    return { ownerId: null, erro: textoDoErro(error) };
  }
}

async function executar(admin: Admin, row: EvolutionDlqRow, ownerId: string, esgotou: boolean): Promise<Desfecho> {
  try {
    const response = await dispatchEvent(admin, row.event, row.payload, row.instance_name, ownerId);
    if (response.status < 400) return { status: "succeeded", motivo: null };
    const motivo = (await response.text()).slice(0, 2000) || `HTTP ${response.status}`;
    // 4xx e payload rejeitado pelo handler: repetir daria o mesmo resultado.
    const status = response.status < 500 || esgotou ? "failed" : "pending";
    return { status, motivo };
  } catch (error) {
    const motivo = textoDoErro(error);
    console.error(`process-evolution-dlq erro no evento ${row.event} (${row.id}):`, motivo);
    return { status: esgotou ? "failed" : "pending", motivo };
  }
}

function desfechoPendenteOuFalha(esgotou: boolean, motivo: string): Desfecho {
  return { status: esgotou ? "failed" : "pending", motivo };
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

  // attempts ja inclui a tentativa atual (o RPC incrementa ao reivindicar):
  // attempts >= max_attempts significa que esta e a ultima chance.
  const updateFor = (row: EvolutionDlqRow, status: string, motivo: string | null) => {
    const base: Record<string, unknown> = { id: row.id, attempts: row.attempts, lease_expires_at: null, claimed_by: null };
    if (status === "pending") {
      const nextRetry = new Date(Date.now() + Math.pow(2, row.attempts) * 60_000).toISOString();
      return { ...base, status, next_retry_at: nextRetry, last_error: motivo };
    }
    return { ...base, status, resolved_at: resolvedAt, last_error: motivo };
  };

  for (const row of rows) {
    const esgotou = row.attempts >= row.max_attempts;
    const { ownerId, erro } = await ownerDaInstancia(admin, row);
    let desfecho: Desfecho;
    if (ownerId) {
      desfecho = await executar(admin, row, ownerId, esgotou);
    } else if (erro) {
      desfecho = desfechoPendenteOuFalha(esgotou, `Não foi possível confirmar o proprietário da instância: ${erro}`);
    } else {
      desfecho = { status: "abandoned", motivo: "Instância sem proprietário inequívoco" };
    }
    updates.push(updateFor(row, desfecho.status, desfecho.motivo));
    results.push({ id: row.id, status: desfecho.status });
  }

  // Confirma cada desfecho apenas se a linha ainda e a reivindicacao deste worker.
  // Reserva vencida: outro worker pode estar com a linha — nada e gravado.
  const claimedBy = new Map<string, string>(rows.map(row => [row.id, row.claimed_by] as [string, string]));
  const confirmed = await Promise.all(updates.map(async ({ id, ...values }) => {
    const row = rows.find(r => r.id === id);
    if (row?.lease_expires_at && new Date(row.lease_expires_at).getTime() <= Date.now()) {
      console.warn(`process-evolution-dlq: reserva vencida, desfecho descartado (${id})`);
      return null;
    }
    const { data, error } = await admin.from("evolution_webhook_dlq")
      .update(values)
      .eq("id", id).eq("status", "processing").eq("claimed_by", claimedBy.get(id))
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
