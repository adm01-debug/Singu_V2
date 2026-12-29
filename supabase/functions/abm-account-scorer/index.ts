import { createClient } from "npm:@supabase/supabase-js@2";
import type { SupabaseClient } from "npm:@supabase/supabase-js@2";
import { handleCorsAndMethod, withAuth, requireCronCaller, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";
import { validate } from "../_shared/validate.ts";
import { planejarPatches } from "../_shared/upsert-parcial.ts";

// O CRM usa "ganho"/"perdido"; os demais vocabularios ficam aceitos para importacoes historicas.
// Sem esta lista um negocio ganho segue contando como aberto e infla o score da conta.
export const DESFECHOS_FECHADOS: ReadonlySet<string> = new Set([
  "ganho",
  "perdido",
  "closed_won",
  "closed_lost",
  "fechado",
]);

export function negocioAberto(status: unknown): boolean {
  return !DESFECHOS_FECHADOS.has(String(status ?? ""));
}

interface ScoreBreakdown {
  fit: number;
  engagement: number;
  intent: number;
  influence: number;
}

const limiter = rateLimit({ windowMs: 60_000, max: 10, message: "Muitas requisições de scoring. Aguarde." });

function calcFitScore(tier: string, hasRevenue: boolean): number {
  const tierPoints: Record<string, number> = { strategic: 30, enterprise: 25, mid: 18, smb: 10 };
  return Math.min(30, (tierPoints[tier] ?? 15) + (hasRevenue ? 0 : -5));
}

function calcEngagementScore(committeeSize: number, dealsCount: number, interactionsCount: number): number {
  const committeePts = Math.min(10, committeeSize * 2);
  const dealsPts = Math.min(10, dealsCount * 3);
  const interactionPts = Math.min(10, Math.floor(interactionsCount / 5));
  return committeePts + dealsPts + interactionPts;
}

function calcIntentScore(recentInteractions: number, hasOpenDeal: boolean): number {
  const recencyPts = Math.min(15, recentInteractions * 2);
  const dealPts = hasOpenDeal ? 10 : 0;
  return recencyPts + dealPts;
}

function calcInfluenceScore(committeeSize: number, hasChampion: boolean, hasDecisionMaker: boolean): number {
  const sizePts = Math.min(10, committeeSize * 2);
  return Math.min(25, sizePts + (hasChampion ? 8 : 0) + (hasDecisionMaker ? 7 : 0));
}

type Supa = SupabaseClient;

interface ContaPontuada {
  id: string;
  account_score: number;
  score_breakdown: ScoreBreakdown;
}

/**
 * VEND-141 — pontua as contas de UM usuario. Extraido do handler para a varredura
 * agendada rodar exatamente a mesma regra da chamada manual.
 */
async function pontuarUsuario(supabase: Supa, userId: string, accountId?: string): Promise<ContaPontuada[]> {
  let query = supabase.from("abm_accounts").select("*").eq("user_id", userId);
  if (accountId) query = query.eq("id", accountId);
  const { data: accounts, error } = await query;
  if (error) throw new Error(`fetch_accounts_failed: ${error.message}`);
  if (!accounts || accounts.length === 0) return [];

  const accountIds = accounts.map((a) => a.id);
  const externalCompanyIds = accounts.map((a) => a.external_company_id).filter(Boolean) as string[];

  // Batch-fetch all committee members (with external_contact_id for interaction linkage)
  const { data: allCommittee } = await supabase
    .from("abm_buying_committee")
    .select("account_id, committee_role, external_contact_id")
    .in("account_id", accountIds);

  const committeeByAccount = new Map<string, Array<{ committee_role: string; external_contact_id: string | null }>>();
  for (const c of allCommittee ?? []) {
    if (!committeeByAccount.has(c.account_id)) committeeByAccount.set(c.account_id, []);
    committeeByAccount.get(c.account_id)!.push(c);
  }

  // Batch-fetch deals grouped by company (external_company_id maps to deals.company_id)
  const dealsByCompany = new Map<string, { total: number; open: number }>();
  if (externalCompanyIds.length > 0) {
    const { data: companyDeals } = await supabase
      .from("deals")
      .select("company_id, status")
      .in("company_id", externalCompanyIds)
      .eq("user_id", userId);
    for (const d of companyDeals ?? []) {
      if (!d.company_id) continue;
      const entry = dealsByCompany.get(d.company_id) ?? { total: 0, open: 0 };
      entry.total++;
      if (negocioAberto(d.status)) entry.open++;
      dealsByCompany.set(d.company_id, entry);
    }
  }

  // Batch-fetch recent interactions (90d) for committee contacts
  const allContactIds = [...new Set(
    (allCommittee ?? []).map((c) => c.external_contact_id).filter((id): id is string => !!id)
  )];
  const interactionsByContact = new Map<string, number>();
  if (allContactIds.length > 0) {
    const since90d = new Date(Date.now() - 90 * 86_400_000).toISOString();
    const { data: recentInteractions } = await supabase
      .from("interactions")
      .select("contact_id")
      .in("contact_id", allContactIds)
      .gte("created_at", since90d);
    for (const i of recentInteractions ?? []) {
      if (!i.contact_id) continue;
      interactionsByContact.set(i.contact_id, (interactionsByContact.get(i.contact_id) ?? 0) + 1);
    }
  }

  const returnUpdates: ContaPontuada[] = [];
  const upsertRows: Array<{ id: string; user_id: string; account_score: number; score_breakdown: ScoreBreakdown; last_scored_at: string }> = [];
  const now = new Date().toISOString();

  for (const acc of accounts) {
    const committee = committeeByAccount.get(acc.id) ?? [];
    const committeeSize = committee.length;
    const hasChampion = committee.some((c) => c.committee_role === "champion");
    const hasDecisionMaker = committee.some((c) => c.committee_role === "decision_maker");

    // Real dimensions from fetched data (fall back to 0 when no linkage found)
    const companyDealsData = dealsByCompany.get(acc.external_company_id) ?? { total: 0, open: 0 };
    const committeeInteractions = committee.reduce(
      (sum, c) => sum + (c.external_contact_id ? (interactionsByContact.get(c.external_contact_id) ?? 0) : 0),
      0,
    );

    const fit = calcFitScore(acc.tier, !!acc.target_revenue);
    const engagement = calcEngagementScore(committeeSize, companyDealsData.total, committeeInteractions);
    const intent = calcIntentScore(committeeInteractions, companyDealsData.open > 0);
    const influence = calcInfluenceScore(committeeSize, hasChampion, hasDecisionMaker);

    const total = Math.min(100, fit + engagement + intent + influence);
    const breakdown: ScoreBreakdown = { fit, engagement, intent, influence };

    returnUpdates.push({ id: acc.id, account_score: total, score_breakdown: breakdown });
    upsertRows.push({ id: acc.id, user_id: acc.user_id, account_score: total, score_breakdown: breakdown, last_scored_at: now });
  }

  // EDGE-033: update por id. O upsert da linha parcial vira INSERT e o banco
  // recusa com 23502 (user_id/external_company_id/company_name NOT NULL).
  for (const p of planejarPatches(upsertRows)) {
    const { error: upsertErr } = await supabase.from("abm_accounts").update(p.valor).in("id", p.ids);
    if (upsertErr) throw new Error(`bulk_update_accounts_failed: ${upsertErr.message}`);
  }

  return returnUpdates;
}

/** Usuarios donos de contas ABM (o cron nao carrega JWT de usuario). */
async function usuariosComContas(supabase: Supa): Promise<string[]> {
  const { data, error } = await supabase.from("abm_accounts").select("user_id").limit(5000);
  if (error) throw new Error(`fetch_users_failed: ${error.message}`);
  return [...new Set(((data ?? []) as Array<{ user_id: string | null }>).map((r) => r.user_id).filter((u): u is string => !!u))];
}

Deno.serve(async (req) => {
  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "abm-account-scorer");

  const corsResp = handleCorsAndMethod(req);
  if (corsResp) return corsResp;

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  // VEND-141: job agendado (x-cron-secret) pontua todas as contas ABM; antes o
  // score so era recalculado quando alguem abria a tela.
  const cronCaller = await requireCronCaller(req);
  // requireCronCaller devolve null quando É o cron. A condição estava invertida:
  // o cron caía no withAuth sem JWT (401) e o caminho de varredura só abria para
  // quem não tinha segredo nenhum.
  if (cronCaller === null) {
    try {
      const usuarios = await usuariosComContas(supabase);
      let scored = 0, falhas = 0;
      for (const userId of usuarios) {
        try {
          const rows = await pontuarUsuario(supabase, userId);
          scored += rows.length;
        } catch (err) {
          falhas++;
          log.error("sweep_user_failed", { userId, error: err instanceof Error ? err.message : String(err) });
        }
      }
      log.info("sweep_complete", { users: usuarios.length, scored, falhas });
      return jsonOk({ mode: "sweep", users_scanned: usuarios.length, users_failed: falhas, scored }, req);
    } catch (err) {
      log.error("sweep_fatal_error", { error: err instanceof Error ? err.message : String(err) });
      return jsonError("Internal server error", 500, req);
    }
  }

  const authResult = await withAuth(req);
  if (typeof authResult !== "string") return authResult;
  const userId = authResult;

  const limited = await limiter.checkAsync(userId, req);
  if (limited) {
    log.warn("rate_limit_exceeded", { userId });
    return limited;
  }

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  try {
    const va = validate(rawBody ?? {}, {
      account_id: { type: 'string', maxLength: 36 },
    });
    if (!va.ok) return jsonError(va.error, 400, req);
    const { account_id: accountId } = va.data as { account_id?: string };

    log.info("scoring_started", { userId, accountId });
    const accounts = await pontuarUsuario(supabase, userId, accountId);
    log.info("scoring_complete", { count: accounts.length });
    return jsonOk({ scored: accounts.length, accounts, traceId }, req);
  } catch (err) {
    log.error("fatal_error", { error: err instanceof Error ? err.message : String(err) });
    return jsonError("Internal server error", 500, req);
  }
});
