import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, guardBody } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";
import { validate } from "../_shared/validate.ts";
import { camposRecusados } from "../_shared/colunas-webhook.ts";
import { classificarDestino, MOTIVO_PAYLOAD_INVALIDO, payloadInvalido } from "./destino.ts";


interface DlqRow {
  id: string;
  webhook_id: string;
  payload: Record<string, unknown>;
  attempts: number;
  max_attempts: number;
}

/**
 * Reprocessa entradas pendentes da DLQ com backoff exponencial (2^n minutos).
 * Cron: a cada 5 minutos. Aceita também trigger manual via POST { id }.
 */
Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  // SEGU-176: reprocessa a fila global (ou qualquer id dela), entao o caminho
  // JWT exige admin.
  const guard = await requireCronSecretOrAdmin(req);
  if (guard instanceof Response) return guard;

  const { body: rawBody, error: bodyError } = await guardBody(req, 32 * 1024);
  if (bodyError) return bodyError;

  const failure = (stage: string) => {
    console.error(`process-webhook-dlq: falha em ${stage}`);
    return new Response(JSON.stringify({ error: "Não foi possível confirmar o processamento da fila" }), {
      status: 500, headers: { ...cors, "Content-Type": "application/json" },
    });
  };

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  let manualId: string | null = null;
  if (req.method === "POST" && rawBody) {
    const vdq = validate(rawBody, { id: { type: 'string', maxLength: 36 } });
    if (!vdq.ok) {
      return new Response(JSON.stringify({ error: "Identificador de fila inválido" }), {
        status: 400, headers: { ...cors, "Content-Type": "application/json" },
      });
    }
    if (vdq.data.id) manualId = vdq.data.id as string;
  }

  // EF-6: claim atomico com lease. Sem isso, dois workers (cron + manual)
  // liam o mesmo lote e o `update ... eq(status,'pending')` deixava o perdedor
  // seguir sem lease, sem nunca expirar a linha.
  const { data: claimed, error: claimError } = await admin.rpc("claim_webhook_dlq_batch", {
    p_batch_size: manualId ? 1 : 20,
    p_lease_minutes: 5,
  }).returns<DlqRow[]>();

  if (claimError) {
    console.error("process-webhook-dlq claim error:", claimError);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  const rows = ((claimed ?? []) as DlqRow[])
    .filter(row => !manualId || row.id === manualId);
  const results: { id: string; status: string }[] = [];

  if (rows.length === 0) {
    return new Response(JSON.stringify({ processed: 0, results: [] }), {
      status: 200, headers: { ...cors, "Content-Type": "application/json" },
    });
  }

  const uniqueWebhookIds = [...new Set(rows.map(r => r.webhook_id))];
  const resolvedAt = new Date().toISOString();

  const webhookResult = await admin.from("incoming_webhooks")
    .select("id, target_entity, created_by, field_mapping, is_active")
    .in("id", uniqueWebhookIds);
  if (webhookResult.error) return failure("consulta dos webhooks");

  const claimedIds = new Set(rows.map(row => row.id));

  const webhookMap = new Map(
    (webhookResult.data ?? []).map(w => [w.id, w] as const)
  );

  // Outcome accumulators (different data per row → upsert arrays)
  type DlqUpdate = Record<string, unknown>;
  const abandonedRows: DlqUpdate[] = [];
  const succeededRows: DlqUpdate[] = [];
  const failedRows: DlqUpdate[] = [];
  const retryRows: DlqUpdate[] = [];
  // Per-table insert accumulator: table name → [{rowId, attempts, payload}]
  type PendingInsert = { rowId: string; attempts: number; payload: Record<string, unknown> };
  const pendingTableInserts = new Map<string, PendingInsert[]>();

  for (const row of rows) {
    if (!claimedIds.has(row.id)) continue;
    const webhook = webhookMap.get(row.webhook_id);

    if (!webhook || !webhook.is_active) {
      abandonedRows.push({ id: row.id, status: "abandoned", last_error: "Webhook removido ou inativo", resolved_at: resolvedAt });
      results.push({ id: row.id, status: "abandoned" });
      continue;
    }

    const mapping = (webhook.field_mapping ?? {}) as Record<string, string>;
    const mapped: Record<string, unknown> = {};
    for (const [target, path] of Object.entries(mapping)) {
      let v: unknown = row.payload;
      for (const p of path.split(".")) v = (v as Record<string, unknown> | null)?.[p];
      if (v !== undefined) mapped[target] = v;
    }
    const finalRow = Object.keys(mapped).length ? mapped : row.payload;
    const destino = classificarDestino(webhook.target_entity, webhook.created_by);

    // EF-8: payload vazio/invalido nunca pode ser marcado como sucesso — nao ha
    // nada a gravar. Fica em quarentena explicita, sem nova tentativa automatica.
    const payloadVazio = payloadInvalido(finalRow);

    if (!("tabela" in destino)) {
      failedRows.push({ id: row.id, status: "failed", attempts: row.attempts + 1, resolved_at: resolvedAt, last_error: destino.motivo });
      results.push({ id: row.id, status: "failed" });
      continue;
    }
    if (payloadVazio) {
      failedRows.push({ id: row.id, status: "failed", attempts: row.attempts + 1, resolved_at: resolvedAt, last_error: MOTIVO_PAYLOAD_INVALIDO });
      results.push({ id: row.id, status: "failed" });
      continue;
    }

    // Mesma regra do incoming-webhook. Reprocessar nao muda o resultado.
    const recusados = camposRecusados(webhook.target_entity, finalRow);
    if (recusados.length) {
      failedRows.push({ id: row.id, status: "failed", attempts: row.attempts + 1, resolved_at: resolvedAt, last_error: `Campos recusados: ${recusados.join(", ")}` });
      results.push({ id: row.id, status: "failed" });
      continue;
    }

    const tableInserts = pendingTableInserts.get(destino.tabela) ?? [];
    tableInserts.push({ rowId: row.id, attempts: row.attempts, payload: { ...finalRow, user_id: webhook.created_by } });
    pendingTableInserts.set(destino.tabela, tableInserts);
  }

  // Parallel-flush all target table inserts (up to 5 distinct tables at once)
  const tableInsertResults = await Promise.all(
    Array.from(pendingTableInserts.entries()).map(async ([tableName, items]) => {
      const payloads = items.map(i => i.payload);
      // `.select("id")` e obrigatorio: sem ele o Supabase devolve error nulo mesmo
      // quando nenhuma linha foi gravada (RLS, trigger de BEFORE, default nulo).
      const { data: inserted, error: insErr } = await admin.from(tableName).insert(payloads).select("id");
      return { tableName, items, insErr, insertedCount: inserted?.length ?? 0 };
    })
  );

  for (const { tableName, items, insErr, insertedCount } of tableInsertResults) {
    for (const item of items) {
      const newAttempts = item.attempts + 1;
      // EF-8: so marca `succeeded` se TODAS as linhas do lote realmente voltaram.
      const erro = insErr
        ?? (insertedCount === items.length
          ? null
          : new Error(`Nenhuma linha gravada em ${tableName} (${insertedCount}/${items.length})`));
      if (!erro) {
        succeededRows.push({ id: item.rowId, status: "succeeded", attempts: newAttempts, resolved_at: resolvedAt, last_error: null });
        results.push({ id: item.rowId, status: "succeeded" });
      } else {
        console.error(`process-webhook-dlq insert error for ${tableName}:`, erro);
        const row = rows.find(r => r.id === item.rowId)!;
        if (newAttempts >= row.max_attempts) {
          failedRows.push({ id: item.rowId, status: "failed", attempts: newAttempts, last_error: erro.message, resolved_at: resolvedAt });
          results.push({ id: item.rowId, status: "failed" });
        } else {
          const nextRetry = new Date(Date.now() + Math.pow(2, newAttempts) * 60_000).toISOString();
          retryRows.push({ id: item.rowId, status: "pending", attempts: newAttempts, last_error: erro.message, next_retry_at: nextRetry });
          results.push({ id: item.rowId, status: "retry_scheduled" });
        }
      }
    }
  }

  const outcomes = [...abandonedRows, ...succeededRows, ...failedRows, ...retryRows];
  const confirmed = await Promise.all(outcomes.map(async ({ id, ...values }) => {
    const { data, error: updateError } = await admin.from("incoming_webhook_dlq")
      .update({ ...values, lease_expires_at: null, claim_token: null })
      .eq("id", id).eq("status", "processing").select("id");
    return !updateError && data?.length === 1 && data[0].id === id;
  }));
  if (confirmed.some(ok => !ok)) return failure("confirmação dos resultados");

  return new Response(JSON.stringify({ processed: results.length, results }), {
    status: 200, headers: { ...cors, "Content-Type": "application/json" },
  });
});
