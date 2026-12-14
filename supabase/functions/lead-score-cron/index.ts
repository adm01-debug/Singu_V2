// Lead Score Cron — varre todos os contatos com atividade recente e recalcula.
// Aciona-se via cron (header x-cron-secret) ou manualmente por admin.
import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, jsonError, jsonOk } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') return new Response(null, { headers: scopedCorsHeaders(req) });
  if (req.method !== 'POST') return jsonError('Method not allowed', 405, req);

  // Cron (x-cron-secret) ou admin autenticado clicando no painel.
  const guard = await requireCronSecretOrAdmin(req);
  if (guard instanceof Response) return guard;

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    // Contatos com qualquer atividade nos últimos 60d → enfileira (pagina 1000/página)
    const since = new Date(Date.now() - 60 * 86_400_000).toISOString();
    type ActiveRow = { contact_id: string | null; user_id: string | null };
    const actives: ActiveRow[] = [];
    let activePage = 0;
    while (true) {
      const { data: batch, error: fetchError } = await supabase
        .from('interactions').select('contact_id, user_id')
        .gte('created_at', since)
        .range(activePage * 1000, (activePage + 1) * 1000 - 1);
      if (fetchError) throw fetchError;
      if (!batch || batch.length === 0) break;
      actives.push(...batch);
      if (batch.length < 1000) break;
      activePage++;
    }

    const seen = new Set<string>();
    const rows: Array<{ user_id: string; contact_id: string; reason: string }> = [];
    for (const a of actives ?? []) {
      const k = `${a.user_id}:${a.contact_id}`;
      // F/MEM-F16: `lead_score_recompute_queue.user_id` e NOT NULL. Uma unica interacao
      // sem dono (import/webhook gravou user_id nulo) abortava o INSERT inteiro e o cron
      // respondia 500 — o score nunca era recalculado. Interacao sem dono nao tem a quem
      // pontuar: e descartada aqui.
      if (seen.has(k) || !a.contact_id || !a.user_id) continue;
      seen.add(k);
      rows.push({ user_id: a.user_id as string, contact_id: a.contact_id as string, reason: 'cron_daily' });
    }

    if (rows.length > 0) {
      const chunks: typeof rows[] = [];
      for (let i = 0; i < rows.length; i += 500) chunks.push(rows.slice(i, i + 500));
      const chunkResults = await Promise.all(
        chunks.map((chunk) => supabase.from('lead_score_recompute_queue').insert(chunk)),
      );
      const insertError = chunkResults.find((r) => r.error)?.error;
      if (insertError) throw insertError;
    }

    // F/MEM-F15: enfileirar sem drenar deixava o score congelado (a fila so era processada
    // no clique manual). Drena em seguida, via modo cron (service_role) do lead-scorer.
    let drained = 0;
    if (rows.length > 0) {
      const { data: drainData, error: drainError } = await supabase.functions.invoke("lead-scorer", {
        body: { batch: true, limit: 200 },
      });
      if (drainError) {
        console.error("lead-score-cron: drenagem da fila falhou:", drainError.message);
      } else {
        drained = (drainData as { processed?: number } | null)?.processed ?? 0;
      }
    }

    return jsonOk({ ok: true, enqueued: rows.length, processed: drained }, req);
  } catch (err) {
    console.error('lead-score-cron error:', err);
    return jsonError("Internal server error", 500, req);
  }
});
