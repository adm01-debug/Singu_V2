import { createClient } from "npm:@supabase/supabase-js@2";
import { withAuthOrServiceRole, isServiceRoleCaller, jsonError, jsonOk, handleCorsAndMethod, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { validate } from "../_shared/validate.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 10 });

interface SignalRow {
  contact_id: string | null;
  external_company_id: string | null;
  signal_type: string;
  weight: number;
  occurred_at: string;
}

/** EF-10: tamanho da pagina da leitura de sinais. */
const SIGNAL_PAGE_SIZE = 5000;
/** Teto de paginas para nao rodar indefinidamente. */
const MAX_SIGNAL_PAGES = 20;

Deno.serve(async (req) => {
  const cors = handleCorsAndMethod(req);
  if (cors) return cors;

  const auth = await withAuthOrServiceRole(req);
  if (auth instanceof Response) return auth;

  if (!isServiceRoleCaller(auth)) {
    const rl = await limiter.checkAsync(auth, req);
    if (rl) return rl;
  }

  const { body: rawBody, error: bodyError } = await guardBody(req, 128 * 1024);
  if (bodyError) return bodyError;

  let targetUserId: string;
  if (isServiceRoleCaller(auth)) {
    const via = validate(rawBody ?? {}, {
      user_id: { type: 'string', required: true, maxLength: 36 },
    });
    if (!via.ok) return jsonError(via.error, 400, req);
    targetUserId = (via.data as { user_id: string }).user_id;
  } else {
    targetUserId = auth;
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const since = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
  // EF-10: paginado por `id`. Antes, acima de 5000 sinais os mais antigos da janela
  // eram descartados em silencio e a pontuacao de intencao saia subestimada.
  const rows: SignalRow[] = [];
  for (let page = 0; page < MAX_SIGNAL_PAGES; page++) {
    const { data: signals, error } = await admin
      .from("intent_signals")
      .select("contact_id, external_company_id, signal_type, weight, occurred_at")
      .eq("user_id", targetUserId)
      .gte("occurred_at", since)
      .order("occurred_at", { ascending: false })
      .order("id", { ascending: true })
      .range(page * SIGNAL_PAGE_SIZE, (page + 1) * SIGNAL_PAGE_SIZE - 1);

    if (error) {
      console.error("intent-aggregator fetch", error);
      return jsonError("Fetch failed", 500, req);
    }

    const pageRows = (signals as SignalRow[] | null) ?? [];
    rows.push(...pageRows);
    if (pageRows.length < SIGNAL_PAGE_SIZE) break;
  }
  const contactBuckets = new Map<string, SignalRow[]>();
  const accountBuckets = new Map<string, SignalRow[]>();

  for (const r of rows) {
    if (r.contact_id) {
      const arr = contactBuckets.get(r.contact_id) ?? [];
      arr.push(r); contactBuckets.set(r.contact_id, arr);
    }
    if (r.external_company_id) {
      const arr = accountBuckets.get(r.external_company_id) ?? [];
      arr.push(r); accountBuckets.set(r.external_company_id, arr);
    }
  }

  const upserts: Array<{
    user_id: string; scope: "contact" | "account"; scope_id: string;
    intent_score: number; score_trend: "rising" | "stable" | "falling";
    signal_count_30d: number; top_signals: unknown; computed_at: string;
  }> = [];

  const now = new Date();
  const midpoint = new Date(now.getTime() - 15 * 24 * 60 * 60 * 1000).getTime();

  function compute(scope: "contact" | "account", id: string, items: SignalRow[]) {
    const totalWeight = items.reduce((s, r) => s + r.weight, 0);
    const score = Math.min(100, Math.round((totalWeight / 80) * 100));

    const recent = items.filter((r) => new Date(r.occurred_at).getTime() >= midpoint);
    const older = items.filter((r) => new Date(r.occurred_at).getTime() < midpoint);
    const recentW = recent.reduce((s, r) => s + r.weight, 0);
    const olderW = older.reduce((s, r) => s + r.weight, 0);
    const trend: "rising" | "stable" | "falling" =
      recentW > olderW * 1.2 ? "rising" : recentW < olderW * 0.8 ? "falling" : "stable";

    const typeAgg = new Map<string, number>();
    for (const r of items) typeAgg.set(r.signal_type, (typeAgg.get(r.signal_type) ?? 0) + r.weight);
    const top_signals = [...typeAgg.entries()]
      .sort((a, b) => b[1] - a[1]).slice(0, 5)
      .map(([type, weight]) => ({ type, weight }));

    upserts.push({
      user_id: targetUserId, scope, scope_id: id,
      intent_score: score, score_trend: trend,
      signal_count_30d: items.length, top_signals,
      computed_at: now.toISOString(),
    });
  }

  for (const [id, items] of contactBuckets) compute("contact", id, items);
  for (const [id, items] of accountBuckets) compute("account", id, items);

  if (upserts.length > 0) {
    const { error: upErr } = await admin
      .from("intent_scores")
      .upsert(upserts, { onConflict: "user_id,scope,scope_id" });
    if (upErr) {
      console.error("intent-aggregator upsert", upErr);
      return jsonError("Upsert failed", 500, req);
    }
  }

  return jsonOk({
    ok: true,
    contacts_scored: contactBuckets.size,
    accounts_scored: accountBuckets.size,
    signals_processed: rows.length,
  }, req);
});
