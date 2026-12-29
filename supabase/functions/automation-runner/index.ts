import { createClient } from "npm:@supabase/supabase-js@2";
import { z } from "npm:zod@3.23.8";
import { handleCorsAndMethod, requireCronCaller, withAuthOrServiceRole, isServiceRoleCaller, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { validate } from "../_shared/validate.ts";
import { runAutomationRules } from "../_shared/automation-runner.ts";
import { processarFilaReprocessoCrm } from "../_shared/crm-reprocesso.ts";

/**
 * FLX-07 — executor de `automation_rules`.
 *
 * Antes desta função nada no backend aplicava as regras que a tela de
 * Automações cria: `execution_count` nunca subia e nenhum efeito acontecia.
 *
 * Dois modos:
 *  - chamada pontual (JWT do usuário ou service-role com `user_id`):
 *    avalia as regras de UM contato agora. Usado quando um contato muda de
 *    estágio/score/tags/sentimento na UI (`event.previous`) ou ganha uma
 *    interação (`event.interactionCreated`).
 *  - varredura (`sweep: true`, só service-role): percorre os usuários que têm
 *    regras ativas e avalia os gatilhos baseados em tempo
 *    (`no_contact_days`, `follow_up_due`) em todos os contatos deles.
 *    A mesma varredura consome a fila de reprocessamento do CRM (G23).
 *
 * O corpo é sempre opcional com defaults seguros; nenhuma execução apaga dados.
 */

const limiter = rateLimit({ windowMs: 60_000, max: 30 });
const SWEEP_PAGE = 250;
// Teto por invocacao. Com 5.000 o loop estourava o limite de recursos da edge
// function (HTTP 546 WORKER_RESOURCE_LIMIT) na conta maior (24.578 contatos).
const SWEEP_MAX_CONTACTS = 500;
// A varredura precisa terminar antes do limite da plataforma: para no teto de
// tempo e retorna o que ja avaliou, em vez de morrer no meio e perder tudo.
const SWEEP_BUDGET_MS = 40_000;
// Deve casar com o cron `singu-edge-automation-runner` (a cada 30 min): o tick
// define a pagina inicial da varredura, sem tabela de estado.
const SWEEP_TICK_MS = 30 * 60 * 1000;

// Só o que a tela pode informar; o resto do contexto é lido do banco.
const EventoDaTela = z.object({
  interactionCreated: z.boolean().optional(),
  previous: z.object({
    relationship_stage: z.string().max(100).nullable().optional(),
    relationship_score: z.number().nullable().optional(),
    sentiment: z.string().max(100).nullable().optional(),
    tags: z.array(z.string().max(200)).max(200).nullable().optional(),
  }).optional(),
});

interface Body {
  event?: unknown;
  contact_id?: string;
  user_id?: string;
  sweep?: boolean;
  trigger_types?: string[];
  /** MARK-001: simula a execução (nada é gravado, contador não sobe). */
  dry_run?: boolean;
}

Deno.serve(async (req) => {
  const pre = handleCorsAndMethod(req);
  if (pre) return pre;

  // Cron (x-cron-secret / chave de serviço) ou usuário autenticado por JWT.
  const cronCaller = await requireCronCaller(req);
  let serviceRoleCaller = false;
  let callerUserId: string;
  if (cronCaller === null) {
    serviceRoleCaller = true;
    callerUserId = "";
  } else {
    const auth = await withAuthOrServiceRole(req);
    if (auth instanceof Response) return auth;
    serviceRoleCaller = isServiceRoleCaller(auth);
    callerUserId = serviceRoleCaller ? "" : auth;
    if (callerUserId) {
      const rl = await limiter.checkAsync(callerUserId, req);
      if (rl) return rl;
    }
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL") ?? "",
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "",
  );

  const { body: rawBody, error: bodyError } = await guardBody(req, 8 * 1024);
  if (bodyError) return bodyError;

  const v = validate(rawBody ?? {}, {
    contact_id: { type: "string", maxLength: 36 },
    user_id: { type: "string", maxLength: 36 },
    sweep: { type: "boolean" },
    trigger_types: { type: "array" },
    dry_run: { type: "boolean" },
    event: { type: "object" },
  });
  if (!v.ok) return jsonError(v.error, 400, req);
  const body = v.data as Body;

  try {
    if (body.sweep) {
      if (body.dry_run) return jsonError("dry_run não se aplica ao modo sweep", 400, req);
      if (!serviceRoleCaller) return jsonError("sweep exige service-role", 403, req);
      // Falha na fila não pode impedir a varredura das regras.
      const reprocesso = await processarFilaReprocessoCrm(supabase).catch((err: unknown) => {
        console.error("fila de reprocessamento CRM:", (err as { message?: string })?.message ?? err);
        return null;
      });
      const result = await sweep(supabase, body.trigger_types);
      return jsonOk({ success: true, mode: "sweep", reprocesso, ...result }, req);
    }

    const userId = serviceRoleCaller ? body.user_id ?? null : callerUserId;
    if (!userId) return jsonError("user_id obrigatório para chamadas internas", 400, req);
    if (!body.contact_id) return jsonError("contact_id obrigatório", 400, req);

    const { data: owned, error: ownerErr } = await supabase
      .from("contacts").select("id").eq("id", body.contact_id).eq("user_id", userId).maybeSingle();
    if (ownerErr) throw ownerErr;
    if (!owned) return jsonError("Contact not found", 404, req);

    const dryRun = body.dry_run === true;
    const evento = EventoDaTela.optional().safeParse(body.event);
    if (!evento.success) return jsonError("event inválido", 400, req);
    const summaries = await runAutomationRules(supabase, { contactId: body.contact_id, userId, dryRun, event: evento.data });
    return jsonOk({
      success: true,
      mode: "contact",
      // MARK-001: em simulação nada foi gravado; a UI mostra o que aconteceria.
      dryRun,
      evaluated: summaries.length,
      failed: summaries.filter((s) => !s.success).length,
      // MARK-002: regras que casaram mas já rodaram na janela de recorrência.
      skipped: summaries.filter((s) => s.skipped).length,
      rules: summaries.map((s) => ({
        ruleId: s.ruleId,
        ruleName: s.ruleName,
        success: s.success,
        error: s.error,
        skipped: s.skipped ?? false,
        outcomes: s.outcomes.map((o) => ({
          type: o.type,
          ok: o.ok,
          error: o.error,
          simulated: o.simulated ?? false,
          effect: o.effect,
        })),
      })),
    }, req);
  } catch (error) {
    console.error("automation-runner error:", error instanceof Error ? error.message : String(error));
    return jsonError("Internal server error", 500, req);
  }
});

/**
 * Gatilhos que dependem só do relógio e do estado atual do contato (sem evento
 * externo). Sweep percorre os contatos do usuário e avalia cada regra ativa.
 */
const SWEEP_TRIGGERS = [
  "no_contact_days",
  "follow_up_due",
  "cadence_overdue",
  "interaction_sentiment",
  "objection_keywords",
  "health_score_drop",
  "disc_high_compatibility",
];

async function sweep(
  // deno-lint-ignore no-explicit-any
  // eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
  supabase: any,
  requested?: string[],
): Promise<{
  users: number;
  usuarios_varridos: number;
  contacts: number;
  triggered: number;
  skipped: number;
  failed: number;
  esgotou_tempo: boolean;
}> {
  const tipos = (requested?.length ? requested : SWEEP_TRIGGERS)
    .filter((t) => SWEEP_TRIGGERS.includes(t));

  const { data: rules, error: rulesError } = await supabase
    .from("automation_rules")
    .select("user_id, trigger_type")
    .eq("is_active", true)
    .in("trigger_type", tipos);
  if (rulesError) throw rulesError;

  const userIds = [...new Set((rules ?? []).map((r: { user_id: string }) => r.user_id))] as string[];
  let contactsScanned = 0;
  let triggered = 0;
  let skipped = 0;
  let failed = 0;
  let usuariosVarridos = 0;
  let esgotouTempo = false;
  const now = new Date();
  const inicioVarredura = Date.now();
  const tick = Math.floor(now.getTime() / SWEEP_TICK_MS);

  // A ordem dos usuarios tambem roda com o tick: sem isso a conta maior (24.578
  // contatos) consumia o orcamento inteiro e as pequenas nunca eram varridas.
  const inicioUsuario = userIds.length ? tick % userIds.length : 0;
  for (let k = 0; k < userIds.length; k++) {
    if (esgotouTempo || contactsScanned >= SWEEP_MAX_CONTACTS) break;
    const userId = userIds[(inicioUsuario + k) % userIds.length];

    const { count, error: countError } = await supabase
      .from("contacts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", userId)
      .is("deleted_at", null);
    if (countError) throw countError;
    const total = count ?? 0;
    if (!total) continue;
    usuariosVarridos += 1;
    // Uma consulta por usuario em vez de uma por contato: era o que mais pesava
    // no orcamento da invocacao.
    const followUpVencido = await tarefasVencidas(supabase, userId, now);

    // Paginas em ordem circular: cada tick comeca uma pagina depois do
    // anterior, entao a base inteira e coberta ao longo do dia.
    const paginas = Math.ceil(total / SWEEP_PAGE);
    for (let i = 0; i < paginas; i++) {
      if (esgotouTempo || contactsScanned >= SWEEP_MAX_CONTACTS) break;
      const pagina = (tick + i) % paginas;
      const from = pagina * SWEEP_PAGE;
      const { data: contatos, error: contatosError } = await supabase
        .from("contacts")
        .select("id")
        .eq("user_id", userId)
        .is("deleted_at", null)
        .order("id")
        .range(from, from + SWEEP_PAGE - 1);
      if (contatosError) throw contatosError;
      if (!contatos?.length) break;

      for (const contato of contatos as { id: string }[]) {
        if (Date.now() - inicioVarredura > SWEEP_BUDGET_MS) {
          esgotouTempo = true;
          break;
        }
        contactsScanned += 1;
        const summaries = await runAutomationRules(supabase, {
          contactId: contato.id,
          userId,
          event: { now, followUpOverdue: followUpVencido.has(contato.id), interactionCreated: false },
        });
        triggered += summaries.filter((s) => !s.skipped).length;
        skipped += summaries.filter((s) => s.skipped).length;
        failed += summaries.filter((s) => !s.success).length;
      }
    }
  }

  return {
    users: userIds.length,
    usuarios_varridos: usuariosVarridos,
    contacts: contactsScanned,
    triggered,
    skipped,
    failed,
    esgotou_tempo: esgotouTempo,
  };
}

// deno-lint-ignore no-explicit-any
// eslint-disable-next-line @typescript-eslint/no-explicit-any -- cliente Supabase sem generico <Database>
async function tarefasVencidas(supabase: any, userId: string, now: Date): Promise<Set<string>> {
  const { data, error } = await supabase
    .from("tasks")
    .select("contact_id")
    .eq("user_id", userId)
    .in("status", ["pending", "in_progress"])
    .lt("due_date", now.toISOString().slice(0, 10))
    .limit(2_000);
  if (error) {
    console.error("follow-up check falhou:", error.message);
    return new Set();
  }
  return new Set((data ?? []).map((t: { contact_id: string | null }) => t.contact_id).filter(Boolean) as string[]);
}