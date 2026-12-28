import { bestEffortWrite } from "../_shared/best-effort-write.ts";
import { createClient, FunctionsHttpError, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import { scopedCorsHeaders, requireCronSecretOrAuth } from "../_shared/auth.ts";
import { isAdmin } from "../_shared/admin-guard.ts";
import { claimDueRows, releaseClaim } from "../_shared/queue-claim.ts";
import { integrationEnabled } from "../_shared/integration-flags.ts";
import { bloqueadosParaEnvio } from "../_shared/quem-pode-receber.ts";

interface Step {
  type: "email" | "whatsapp" | "task" | "wait";
  delay_days?: number;
  subject?: string;
  content?: string;
  template_id?: string;
}

interface WorkflowRow {
  id: string;
  steps: unknown;
  completed_count?: number;
}

interface ContactRow {
  id: string;
  first_name: string | null;
  last_name: string | null;
  email: string | null;
}

interface ExecutionRow {
  id: string;
  user_id: string;
  workflow_id: string;
  contact_id: string;
  current_step: number;
  context: Record<string, unknown> | null;
}

type AdvanceRow = {
  id: string;
  // user_id, workflow_id e contact_id sao NOT NULL sem default em nurturing_executions.
  // O upsert do PostgREST monta um INSERT ... ON CONFLICT, e o Postgres valida NOT NULL
  // na formacao da tupla, antes de detectar o conflito — sem estas tres colunas ele
  // responde 23502 e a execucao nunca sai do passo atual (MKT-001).
  user_id: string;
  workflow_id: string;
  contact_id: string;
  current_step: number;
  last_action_at: string;
  next_action_at: string | null;
  status: string;
  completed_at: string | null;
  context?: Record<string, unknown>;
};

function buildNextActionAt(steps: Step[], currentStep: number): string | null {
  const next = steps[currentStep + 1];
  if (!next) return null;
  const delayDays = next.delay_days ?? 1;
  return new Date(Date.now() + delayDays * 86_400_000).toISOString();
}

// A Evolution devolve o id em key.id (formato Baileys) ou em data.key.id; a resposta
// vem ora embrulhada em { data: ... }, ora direta.
function extrairMessageIdWhatsapp(body: unknown): string | null {
  if (!body || typeof body !== "object") return null;
  const raiz = body as Record<string, unknown>;
  const interno = raiz.data && typeof raiz.data === "object"
    ? (raiz.data as Record<string, unknown>)
    : raiz;
  const key = interno.key && typeof interno.key === "object"
    ? (interno.key as Record<string, unknown>)
    : null;
  const id = key?.id ?? interno.messageId ?? interno.id;
  return typeof id === "string" && id.trim() ? id.trim() : null;
}

function buildNextStatus(steps: Step[], currentStep: number): string {
  return steps[currentStep + 1] ? "active" : "completed";
}

async function isMissingEmailFunction(error: unknown): Promise<boolean> {
  if (!(error instanceof FunctionsHttpError) || error.context.status !== 404) return false;
  const body: unknown = await error.context.clone().json().catch(() => null);
  return body !== null && typeof body === "object" && "code" in body && body.code === "NOT_FOUND";
}

/** Mensagem de falha de envio, sem acento e em minusculas (MARK-028). */
function normalizar(texto: string): string {
  return texto.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
}

/** O provedor nao confirmou o envio: pausar em vez de retentar a cada tick. */
export function ehFalhaDeConfirmacao(mensagem: string): boolean {
  return normalizar(mensagem).includes("nao confirmado");
}

/**
 * Pausa cada execucao sem tocar em `context`, `current_step` nem `next_action_at`.
 * Um upsert de linha parcial viraria INSERT no PostgREST e estouraria as colunas
 * NOT NULL (MKT-001), alem de apagar o contexto da execucao.
 */
export function pausarExecucoes(
  supabase: SupabaseClient,
  rows: ReadonlyArray<{ id: string; status: string; error_message: string }>,
): PromiseLike<{ error: unknown }> {
  let write: PromiseLike<{ error: unknown }> = Promise.resolve({ error: null });
  for (const row of rows) {
    write = write.then(async anterior => {
      if (anterior.error) return anterior;
      return await supabase.from("nurturing_executions")
        .update({ status: row.status, error_message: row.error_message })
        .eq("id", row.id);
    });
  }
  return write;
}

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === "OPTIONS") return new Response(null, { headers: cors });

  const guard = await requireCronSecretOrAuth(req);
  if (guard instanceof Response) return guard;

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );

  const stats = { processed: 0, advanced: 0, completed: 0, failed: 0 };

  // SEGU-176: rodava com service_role sobre as execucoes de TODOS os usuarios,
  // e requireCronSecretOrAuth aceita qualquer JWT valido. Cron e admin seguem
  // com alcance global; o botao "Rodar runner" de um usuario comum passa a
  // processar so as execucoes dele.
  const escopoProprio = guard.userId && !(await isAdmin(guard.userId)) ? guard.userId : null;

  try {
    let consulta = supabase
      .from("nurturing_executions")
      .select("id, user_id, workflow_id, contact_id, current_step, context, next_action_at")
      .eq("status", "active")
      .lte("next_action_at", new Date().toISOString());
    if (escopoProprio) consulta = consulta.eq("user_id", escopoProprio);
    const { data: candidates, error } = await consulta.limit(100);

    if (error) throw error;
    const execs = await claimDueRows(supabase, "nurturing_executions", candidates ?? []);
    if (execs.length === 0) {
      return new Response(JSON.stringify({ ok: true, stats }), {
        headers: { ...cors, "Content-Type": "application/json" },
      });
    }

    // Pre-batch: fetch all unique workflows in one query instead of N individual fetches
    const workflowIds = [...new Set(execs.map((e: { workflow_id: string }) => e.workflow_id))];
    const { data: workflowRows } = await supabase
      .from("nurturing_workflows")
      .select("id, steps, completed_count")
      .in("id", workflowIds);

    const workflowMap = new Map(
      (workflowRows ?? []).map((w: WorkflowRow) => [w.id, w])
    );

    // Pre-batch: fetch all unique contacts in one query
    const contactIds = [...new Set(execs.map((e: { contact_id: string }) => e.contact_id))];
    const { data: contactRows } = await supabase
      .from("contacts")
      .select("id, first_name, last_name, email")
      .in("id", contactIds);
    const contactMap = new Map(
      (contactRows ?? []).map((c: ContactRow) => [c.id, c])
    );

    // Telefones principais dos contatos do lote, em uma consulta.
    const { data: phoneRows } = await supabase
      .from("contact_phones")
      .select("contact_id, numero_normalizado, is_primary, is_whatsapp")
      .in("contact_id", contactIds)
      .order("is_primary", { ascending: false });
    const phoneMap = new Map<string, string>();
    for (const phone of phoneRows ?? []) {
      if (!phoneMap.has(phone.contact_id) && phone.numero_normalizado) {
        phoneMap.set(phone.contact_id, phone.numero_normalizado);
      }
    }

    // Quem pediu para sair não recebe: o passo é pulado e a execução segue. Uma falha aqui para a rodada inteira, sem enviar.
    const semEmail = await bloqueadosParaEnvio(supabase, contactIds, "email");
    const semWhatsapp = await bloqueadosParaEnvio(supabase, contactIds, "whatsapp");

    const now = new Date().toISOString();

    // Accumulators for bulk writes after the loop
    const taskRows: never[] = [];
    const interactionRows: never[] = [];
    const completedExecIds: string[] = [];
    const advanceExecRows: AdvanceRow[] = [];
    // MARK-028: pausa e so troca status/error_message no registro que ja existe. Upsert de
    // linha parcial vira INSERT no PostgREST e estoura as colunas NOT NULL (MKT-001).
    const pausedExecRows: Array<{ id: string; status: string; error_message: string }> = [];
    const completedWorkflowIds: string[] = [];

    const markCompleted = (exec: ExecutionRow): void => {
      completedExecIds.push(exec.id);
      completedWorkflowIds.push(exec.workflow_id);
      stats.completed++;
    };

    const advance = (
      exec: ExecutionRow,
      steps: Step[],
      context?: Record<string, unknown>,
      shouldComplete = true,
    ): void => {
      const isLastStep = !steps[exec.current_step + 1];
      advanceExecRows.push({
        id: exec.id,
        user_id: exec.user_id,
        workflow_id: exec.workflow_id,
        contact_id: exec.contact_id,
        current_step: exec.current_step + 1,
        last_action_at: now,
        next_action_at: buildNextActionAt(steps, exec.current_step),
        status: buildNextStatus(steps, exec.current_step),
        completed_at: steps[exec.current_step + 1] ? null : now,
        ...(context ? { context } : {}),
      });
      if (shouldComplete && isLastStep) {
        completedWorkflowIds.push(exec.workflow_id);
        stats.completed++;
      }
      stats.advanced++;
    };

    const processEmailStep = async (exec: ExecutionRow, step: Step, steps: Step[]): Promise<void> => {
      const context: Record<string, unknown> =
        exec.context && typeof exec.context === "object" ? { ...exec.context } : {};
      const newContext: Record<string, unknown> = {
        ...context,
        email_sent_step: context.email_sent_step ?? null,
        email_message_id: context.email_message_id ?? null,
        email_tracking_token: context.email_tracking_token ?? null,
      };

      if (context.email_sent_step === exec.current_step) {
        // Idempotência: este step de e-mail já foi enviado; registra apenas a interação
        interactionRows.push({
          user_id: exec.user_id,
          contact_id: exec.contact_id,
          type: "email",
          title: step.subject || "Nurturing email",
          content: step.content || "",
          initiated_by: "us",
        } as never);
      } else {
        const contact = contactMap.get(exec.contact_id) as ContactRow | undefined;
        if (!contact?.email || !contact.email.trim()) {
          throw new Error("Contato sem email para envio no nurturing");
        }

        const idempotencyKey = `nur-${exec.id}-step-${exec.current_step}`;
        const digest = await crypto.subtle.digest(
          "SHA-256",
          new TextEncoder().encode(idempotencyKey)
        );
        const trackingToken = Array.from(new Uint8Array(digest), (byte) =>
          byte.toString(16).padStart(2, "0")
        ).join("").slice(0, 32);

        const { data: delivery, error: deliveryError } = await supabase.functions.invoke<{
          ok: boolean;
          messageId: string;
        }>("send-transactional-email", {
          signal: AbortSignal.timeout(20_000),
          body: {
            templateName: "nurturing-step",
            recipientEmail: contact.email.trim(),
            idempotencyKey,
            templateData: {
              subject: step.subject || "Mensagem",
              body: step.content || "",
              trackingToken,
            },
          },
        });

        if (deliveryError) {
          const missing = await isMissingEmailFunction(deliveryError);
          if (!missing) throw new Error("Envio transacional não confirmado pelo provedor");
          throw new Error("send-transactional-email não disponível (NOT_FOUND)");
        }
        if (delivery?.ok !== true || typeof delivery.messageId !== "string" || !delivery.messageId.trim()) {
          throw new Error("Envio transacional não confirmado pelo provedor");
        }

        newContext.email_sent_step = exec.current_step;
        newContext.email_message_id = delivery.messageId;
        newContext.email_tracking_token = trackingToken;

        interactionRows.push({
          user_id: exec.user_id,
          contact_id: exec.contact_id,
          type: "email",
          title: step.subject || "Nurturing email",
          content: step.content || "",
          initiated_by: "us",
        } as never);
      }

      advance(exec, steps, newContext);
    };

    const processWhatsappStep = async (exec: ExecutionRow, step: Step): Promise<void> => {
      if (!step.content?.trim()) {
        throw new Error("Passo de WhatsApp do nurturing sem texto configurado");
      }
      const destino = phoneMap.get(exec.contact_id);
      if (!destino) {
        throw new Error("Contato sem telefone para envio no nurturing");
      }

      // Kill switch: `integration.evolution` = false impede o envio; a execucao nao avanca
      // (o catch mantem a linha ativa) e o passo e retomado quando a integracao voltar.
      if (!(await integrationEnabled("evolution"))) {
        throw new Error("Integracao Evolution desligada por feature flag");
      }

      // Mesma configuracao usada por smart-notify: Evolution direto no numero do contato.
      const baseUrl = (Deno.env.get("EVOLUTION_API_URL") ?? "").replace(/\/$/, "");
      const apiKey = Deno.env.get("EVOLUTION_API_KEY");
      const instance = Deno.env.get("EVOLUTION_INSTANCE_NAME") || "main";
      if (!baseUrl || !apiKey) {
        throw new Error("EVOLUTION_API_URL/EVOLUTION_API_KEY ausentes: envio de WhatsApp nao confirmado");
      }

      let response: Response;
      try {
        response = await fetch(`${baseUrl}/message/sendText/${encodeURIComponent(instance)}`, {
          method: "POST",
          headers: { "Content-Type": "application/json", apikey: apiKey },
          body: JSON.stringify({ number: destino.replace(/\D/g, ""), text: step.content }),
          signal: AbortSignal.timeout(20_000),
        });
      } catch (error) {
        throw new Error(`Envio de WhatsApp nao confirmado pelo provedor: ${(error as Error).message}`);
      }

      if (!response.ok) {
        const detalhe = await response.text().catch(() => "");
        throw new Error(
          `Envio de WhatsApp nao confirmado pelo provedor (HTTP ${response.status}) ${detalhe.slice(0, 200)}`.trim(),
        );
      }

      const body: unknown = await response.json().catch(() => null);
      const messageId = extrairMessageIdWhatsapp(body);
      if (!messageId) {
        throw new Error("Envio de WhatsApp nao confirmado pelo provedor: resposta sem id de mensagem");
      }
    };

    for (const exec of execs as ExecutionRow[]) {
      stats.processed++;
      try {
        const wf = workflowMap.get(exec.workflow_id) as WorkflowRow | undefined;
        const steps: Step[] = Array.isArray(wf?.steps) ? (wf!.steps as unknown as Step[]) : [];
        const step = steps[exec.current_step];

        if (!step) {
          markCompleted(exec);
          continue;
        }

        const motivo = step.type === "email" ? semEmail.get(exec.contact_id) : step.type === "whatsapp" ? semWhatsapp.get(exec.contact_id) : undefined;
        if (motivo) {
          const contexto = exec.context && typeof exec.context === "object" ? exec.context : {};
          advance(exec, steps, { ...contexto, passo_nao_enviado: exec.current_step, motivo_nao_enviado: motivo });
          continue;
        }

        if (step.type === "task") {
          taskRows.push({
            user_id: exec.user_id,
            contact_id: exec.contact_id,
            title: step.subject || "Tarefa de nurturing",
            description: step.content || null,
            status: "pending",
            priority: "medium",
          } as never);
          advance(exec, steps);
        } else if (step.type === "email") {
          await processEmailStep(exec, step, steps);
        } else if (step.type === "whatsapp") {
          const context: Record<string, unknown> =
            exec.context && typeof exec.context === "object" ? { ...exec.context } : {};
          // Idempotencia: passo de WhatsApp ja confirmado nao reenvia (webhook pode repetir o tick).
          if (context.whatsapp_sent_step !== exec.current_step) {
            await processWhatsappStep(exec, step);
            context.whatsapp_sent_step = exec.current_step;
            // Grava já: se a função morrer antes do flush do lote, o próximo tick não reenvia.
            await bestEffortWrite(supabase.from("nurturing_executions").update({ context }).eq("id", exec.id), "whatsapp_sent_step update error:");
          }
          interactionRows.push({
            user_id: exec.user_id,
            contact_id: exec.contact_id,
            type: "whatsapp",
            title: step.subject || "Nurturing whatsapp",
            content: step.content || "",
            initiated_by: "us",
          } as never);
          advance(exec, steps, context);
        } else {
          // wait step: delay já foi respeitado via next_action_at; avanca imediatamente
          advance(exec, steps, undefined, false);
        }
      } catch (stepErr) {
        // Falha de envio: mantém execution ativa para retry no próximo tick; contato sem email
        // ou função de envio inexistente pausa a execução (evita retry infinito).
        const msg = (stepErr as Error).message;
        stats.failed++;
        if (
          msg.startsWith("Contato sem email") ||
          msg.startsWith("Contato sem telefone") ||
          msg.includes("NOT_FOUND") ||
          // Provedor de envio nao confirmou: pausar para o operador ver o motivo,
          // em vez de retentar o mesmo passo a cada tick indefinidamente.
          // A checagem ignora acento: o passo de e-mail diz "não confirmado".
          ehFalhaDeConfirmacao(msg) ||
          msg.startsWith("Passo de WhatsApp do nurturing sem texto configurado")
        ) {
          pausedExecRows.push({ id: exec.id, status: "paused", error_message: msg });
        } else {
          console.error("nurturing-runner step falhou (retry no proximo tick):", msg);
        }
      }
    }

    // Flush all accumulated writes in parallel
    // EF-5: contar por workflow_id para incrementar exatamente N vezes (1 por conclusão)
    const workflowCompletionCounts = completedWorkflowIds.reduce<Record<string, number>>((acc, wfId) => {
      acc[wfId] = (acc[wfId] ?? 0) + 1;
      return acc;
    }, {});
    const dedupedCompletedWorkflowIds = Object.entries(workflowCompletionCounts).flatMap(
      ([wfId, count]) => Array.from({ length: count }, () => wfId)
    );
    await Promise.all([
      taskRows.length > 0
        ? bestEffortWrite(supabase.from("tasks").insert(taskRows), "tasks insert error:")
        : Promise.resolve(),
      interactionRows.length > 0
        ? bestEffortWrite(supabase.from("interactions").insert(interactionRows), "interactions insert error:")
        : Promise.resolve(),
      // O resultado destas tres gravacoes era descartado: um erro aqui deixava a execucao
      // parada no mesmo passo em silencio, e o cron reprocessava o passo a cada 15 min.
      completedExecIds.length > 0
        ? bestEffortWrite(
            supabase.from("nurturing_executions").update({ status: "completed", completed_at: now }).in("id", completedExecIds),
            "nurturing_executions completed update error:",
          )
        : Promise.resolve(),
      advanceExecRows.length > 0
        ? bestEffortWrite(
            supabase.from("nurturing_executions").upsert(advanceExecRows, { onConflict: "id" }),
            "nurturing_executions advance upsert error:",
          )
        : Promise.resolve(),
      pausedExecRows.length > 0
        ? bestEffortWrite(
            pausarExecucoes(supabase, pausedExecRows),
            "nurturing_executions failed update error:",
          )
        : Promise.resolve(),
      // Workflow completion RPCs run in parallel (one per completed workflow)
      ...dedupedCompletedWorkflowIds.map(wfId =>
        bestEffortWrite(supabase.rpc("increment_workflow_completed", { _id: wfId }), "workflow completion error:")
      ),
    ]);

    // EF-6: quem nao concluiu nem avancou volta para a fila neste mesmo tick.
    await releaseClaim(supabase, "nurturing_executions", execs, new Set<string>([
      ...completedExecIds,
      ...advanceExecRows.map((row) => row.id),
      ...pausedExecRows.map((row) => row.id),
    ]));

    return new Response(JSON.stringify({ ok: true, stats }), {
      headers: { ...cors, "Content-Type": "application/json" },
    });
  } catch (e) {
    console.error("nurturing-runner error:", e);
    return new Response(JSON.stringify({ error: "Internal server error", stats }), {
      status: 500,
      headers: { ...cors, "Content-Type": "application/json" },
    });
  }
});
