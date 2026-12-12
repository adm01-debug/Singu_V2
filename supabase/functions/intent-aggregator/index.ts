import { createClient } from "npm:@supabase/supabase-js@2";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { withAuthOrServiceRole, isServiceRoleCaller, requireCronCaller, jsonError, jsonOk, handleCorsAndMethod, guardBody } from "../_shared/auth.ts";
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

type Supa = SupabaseClient<any, any, any>;

interface ResultadoUsuario {
  contacts_scored: number;
  accounts_scored: number;
  signals_processed: number;
}

/**
 * VEND-141 — agregacao de intencao de UM usuario. Separada do handler para que
 * a varredura agendada (cron) reutilize exatamente a mesma logica da chamada
 * manual, em vez de duplicar a regra de score.
 */
async function agregarParaUsuario(admin: Supa, userId: string): Promise<ResultadoUsuario> {
  const since = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
  // EF-10: paginado por `id`. Antes, acima de 5000 sinais os mais antigos da janela
  // eram descartados em silencio e a pontuacao de intencao saia subestimada.
  const rows: SignalRow[] = [];
  for (let page = 0; page < MAX_SIGNAL_PAGES; page++) {
    const { data: signals, error } = await admin
      .from("intent_signals")
      .select("contact_id, external_company_id, signal_type, weight, occurred_at")
      .eq("user_id", userId)
      .gte("occurred_at", since)
      .order("occurred_at", { ascending: false })
      .order("id", { ascending: true })
      .range(page * SIGNAL_PAGE_SIZE, (page + 1) * SIGNAL_PAGE_SIZE - 1);

    if (error) throw new Error(`intent-aggregator fetch: ${error.message}`);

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
      user_id: userId, scope, scope_id: id,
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
    if (upErr) throw new Error(`intent-aggregator upsert: ${upErr.message}`);
  }

  return {
    contacts_scored: contactBuckets.size,
    accounts_scored: accountBuckets.size,
    signals_processed: rows.length,
  };
}

/** Usuarios que tem sinal de intencao na janela (o cron nao tem JWT de usuario). */
async function usuariosComSinais(admin: Supa): Promise<string[]> {
  const since = new Date(Date.now() - 30 * 24 * 60 * 60 * 1000).toISOString();
  const ids = new Set<string>();
  for (let page = 0; page < MAX_SIGNAL_PAGES; page++) {
    const { data, error } = await admin
      .from("intent_signals")
      .select("user_id")
      .gte("occurred_at", since)
      .range(page * SIGNAL_PAGE_SIZE, (page + 1) * SIGNAL_PAGE_SIZE - 1);
    if (error) throw new Error(`intent-aggregator users: ${error.message}`);
    const rows = (data as Array<{ user_id: string | null }> | null) ?? [];
    for (const r of rows) if (r.user_id) ids.add(r.user_id);
    if (rows.length < SIGNAL_PAGE_SIZE) break;
  }
  return [...ids];
}

Deno.serve(async (req) => {
  const cors = handleCorsAndMethod(req);
  if (cors) return cors;

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  // VEND-141: sem isso o job agendado nao tem como se identificar e a
  // agregacao continuava dependendo de alguem abrir a tela.
  const cronCaller = await requireCronCaller(req);
  if (cronCaller === null) {
    try {
      const usuarios = await usuariosComSinais(admin);
      let contacts = 0, accounts = 0, signals = 0, falhas = 0;
      for (const userId of usuarios) {
        try {
          const r = await agregarParaUsuario(admin, userId);
          contacts += r.contacts_scored;
          accounts += r.accounts_scored;
          signals += r.signals_processed;
        } catch (err) {
          falhas++;
          console.error("intent-aggregator sweep", userId, err instanceof Error ? err.message : String(err));
        }
      }
      return jsonOk({
        ok: true,
        mode: "sweep",
        users_scanned: usuarios.length,
        users_failed: falhas,
        contacts_scored: contacts,
        accounts_scored: accounts,
        signals_processed: signals,
      }, req);
    } catch (err) {
      console.error("intent-aggregator sweep fatal", err instanceof Error ? err.message : String(err));
      return jsonError("Sweep failed", 500, req);
    }
  }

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

  try {
    const r = await agregarParaUsuario(admin, targetUserId);
    return jsonOk({ ok: true, ...r }, req);
  } catch (err) {
    console.error("intent-aggregator", err instanceof Error ? err.message : String(err));
    return jsonError("Aggregation failed", 500, req);
  }
});
