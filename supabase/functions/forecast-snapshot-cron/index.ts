import { createClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response(null, { headers: cors });

  // Cron (x-cron-secret) ou usuário autenticado pedindo o snapshot na hora.
  const guard = await requireCronSecretOrAdmin(req);
  if (guard instanceof Response) return guard;

  const admin = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

  try {
    // Paginate open periods (default PostgREST cap = 1000)
    type PeriodRow = { id: string; user_id: string };
    const periods: PeriodRow[] = [];
    let periodPage = 0;
    while (true) {
      const { data: batch, error: periodError } = await admin.from("forecast_periods").select("id, user_id").eq("status", "open")
        .order("id", { ascending: true })
        .range(periodPage * 1000, (periodPage + 1) * 1000 - 1);
      if (periodError) throw new Error(`Falha ao ler forecast_periods: ${periodError.message}`);
      if (!batch || batch.length === 0) break;
      periods.push(...batch);
      if (batch.length < 1000) break;
      periodPage++;
    }
    if (!periods.length) return new Response(JSON.stringify({ snapshots: 0 }), { headers: { ...cors, "Content-Type": "application/json" } });

    const today = new Date().toISOString().split("T")[0];
    const periodIds = periods.map((p) => p.id);

    // Batch-fetch all forecasts for all open periods, paginado: sem paginação o
    // PostgREST devolve no máximo 1000 linhas e o snapshot saía truncado em silêncio.
    type ForecastRow = { period_id: string; category: string; forecasted_amount: unknown; confidence_score: unknown };
    const allForecasts: ForecastRow[] = [];
    for (let page = 0; ; page++) {
      const { data: batch, error: fcError } = await admin
        .from("deal_forecasts")
        .select("period_id, category, forecasted_amount, confidence_score")
        .in("period_id", periodIds)
        .order("id", { ascending: true })
        .range(page * 1000, (page + 1) * 1000 - 1);
      if (fcError) throw new Error(`Falha ao ler deal_forecasts: ${fcError.message}`);
      if (!batch || batch.length === 0) break;
      allForecasts.push(...(batch as ForecastRow[]));
      if (batch.length < 1000) break;
    }

    const forecastsByPeriod = new Map<string, ForecastRow[]>(
      periodIds.map((id) => [id, []])
    );
    for (const f of allForecasts) {
      forecastsByPeriod.get(f.period_id)?.push(f);
    }

    // Number(null) e 0, mas Number("abc") e NaN — e NaN contaminava a soma inteira
    // do periodo (a coluna virava NaN e o dashboard mostrava valor invalido).
    const valor = (v: unknown): number => {
      const n = Number(v);
      return Number.isFinite(n) ? n : 0;
    };

    // Accumulate snapshot rows and bulk-upsert in one call
    const snapshotRows = [];
    for (const p of periods) {
      const forecasts = forecastsByPeriod.get(p.id) ?? [];
      if (!forecasts.length) continue;
      const commit = forecasts.filter(f => f.category === "commit").reduce((s, f) => s + valor(f.forecasted_amount), 0);
      const bestCase = forecasts.filter(f => f.category === "best_case").reduce((s, f) => s + valor(f.forecasted_amount), 0);
      const pipeline = forecasts.filter(f => f.category === "pipeline").reduce((s, f) => s + valor(f.forecasted_amount), 0);
      const weighted = forecasts.reduce((s, f) => s + valor(f.forecasted_amount) * (valor(f.confidence_score) / 100), 0);
      snapshotRows.push({
        user_id: p.user_id, period_id: p.id, snapshot_date: today,
        commit_total: commit, best_case_total: bestCase, pipeline_total: pipeline,
        weighted_total: weighted, deal_count: forecasts.length,
        snapshot_data: { by_category: { commit: forecasts.filter(f => f.category === "commit").length } },
      });
    }

    if (snapshotRows.length > 0) {
      const { error: upsertError } = await admin.from("forecast_snapshots").upsert(snapshotRows, { onConflict: "period_id,snapshot_date" });
      // Sem esta checagem a função respondia 200 dizendo "snapshots: N" mesmo quando
      // nada era gravado, e o erro só aparecia dias depois no dashboard.
      if (upsertError) throw new Error(`Falha ao gravar forecast_snapshots: ${upsertError.message}`);
    }
    return new Response(JSON.stringify({ snapshots: snapshotRows.length }), { headers: { ...cors, "Content-Type": "application/json" } });
  } catch (e) {
    console.error("forecast-snapshot-cron error:", e);
    return new Response(JSON.stringify({ error: "Internal server error" }), { status: 500, headers: { ...cors, "Content-Type": "application/json" } });
  }
});
