/* eslint-disable max-lines -- processador de sequencias com reserva/confirmacao/liberacao de envio no mesmo arquivo; a edge e publicada como arquivo unico. */
// Sequence Processor — cron a cada 5min
// Avança enrollments, avalia branching condicional, envia emails e respeita pause-on-reply
import { createClient, FunctionsHttpError, type SupabaseClient } from 'npm:@supabase/supabase-js@2';
import { scopedCorsHeaders, requireCronSecret, withAuthOrServiceRole, isServiceRoleCaller } from "../_shared/auth.ts";
import { claimDueRows, releaseClaim } from "../_shared/queue-claim.ts";
import { bloqueadosParaEnvio } from "../_shared/quem-pode-receber.ts";

interface Sequence {
  id: string;
  user_id: string;
  status: string;
  name: string | null;
  pause_on_reply: boolean;
  pause_on_meeting: boolean;
}

interface Step {
  id: string;
  sequence_id: string;
  step_order: number;
  channel: string;
  delay_days: number;
  delay_hours: number;
  subject: string | null;
  message_template: string | null;
  condition_type: string;
  condition_wait_hours: number;
  branch_on_yes_step: number | null;
  branch_on_no_step: number | null;
}

interface Enrollment {
  id: string;
  sequence_id: string;
  contact_id: string;
  user_id: string;
  status: string;
  current_step: number | null;
  next_action_at: string | null;
  enrolled_at: string;
  replied_at: string | null;
  last_step_executed_at: string | null;
  metadata?: Record<string, unknown> | null;
}

interface SendLogEntry {
  enrollment_id: string;
  step_order: number;
  sent_at: string;
  opened_at: string | null;
  clicked_at: string | null;
  status: string;
  message_id: string | null;
}

interface Contact {
  id: string;
  user_id: string;
  first_name: string;
  last_name: string;
  email: string;
}

interface EmailResult {
  sent: boolean;
  advanced: boolean;
  paused: boolean;
  skipped?: boolean;
}

interface EmailReservation {
  id: string;
  user_id: string;
  first_name: string | null;
  last_name: string | null;
  email: string;
  token: string;
}

function isEmailReservation(value: unknown): value is EmailReservation {
  if (!value || typeof value !== 'object') return false;
  return 'id' in value && typeof value.id === 'string'
    && 'user_id' in value && typeof value.user_id === 'string'
    && 'first_name' in value && (value.first_name === null || typeof value.first_name === 'string')
    && 'last_name' in value && (value.last_name === null || typeof value.last_name === 'string')
    && 'email' in value && typeof value.email === 'string' && !!value.email.trim()
    && 'token' in value && typeof value.token === 'string';
}

// eslint-disable-next-line sonarjs/cognitive-complexity
Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response(null, { headers: cors });

  let userId: string | null = null;
  if (req.headers.has('x-cron-secret')) {
    const cronCheck = await requireCronSecret(req);
    if (cronCheck) return cronCheck;
  } else {
    const auth = await withAuthOrServiceRole(req);
    if (auth instanceof Response) return auth;
    if (isServiceRoleCaller(auth)) {
      const cronCheck = await requireCronSecret(req);
      if (cronCheck) return cronCheck;
    } else userId = auth;
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const now = new Date();
  const stats = { processed: 0, sent: 0, advanced: 0, paused: 0, completed: 0, errors: 0 };

  try {
    // 1. Buscar enrollments ativos com next_action_at vencido
    let enrollmentQuery = supabase
      .from('sequence_enrollments')
      .select('*, sequences!inner(status)')
      .eq('status', 'active')
      .eq('sequences.status', 'active')
      .lte('next_action_at', now.toISOString())
      .order('next_action_at', { ascending: true })
      .limit(100);
    if (userId) enrollmentQuery = enrollmentQuery.eq('user_id', userId);
    const { data: enrollments, error: enrErr } = await enrollmentQuery;

    if (enrErr) throw enrErr;
    if (!enrollments || enrollments.length === 0) {
      return new Response(JSON.stringify({ ok: true, message: 'Nada a processar', stats }), {
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // EF-6: claim exclusivo. Duas execucoes concorrentes (cron + retry manual) liam as
    // mesmas linhas e enviavam o mesmo e-mail duas vezes. O UPDATE condicional abaixo
    // move `next_action_at` para daqui a CLAIM_PREFIX_MINUTES; so entra no lote quem
    // conseguiu o update. O CAS de `current_step` no fim do loop continua valendo.
    const claimed = await claimDueRows(supabase, 'sequence_enrollments', enrollments as Enrollment[]);
    if (claimed.length === 0) {
      return new Response(JSON.stringify({ ok: true, message: 'Nada a processar', stats }), {
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Pre-batch: eliminate N+1 — fetch all needed data in 5 queries instead of up to 500
    const enrList = claimed;
    const enrollmentIds = enrList.map(e => e.id);
    const sequenceIds = [...new Set(enrList.map(e => e.sequence_id))];
    const contactIds = [...new Set(enrList.map(e => e.contact_id))];

    const [
      { data: sequenceRows, error: sequenceError },
      { data: allStepsRows, error: stepsError },
      { data: replyEventRows, error: replyError },
      { data: sendLogRows, error: sendLogError },
      { data: contactRows, error: contactError },
    ] = await Promise.all([
      supabase.from('sequences').select('id, user_id, status, name, pause_on_reply, pause_on_meeting').in('id', sequenceIds),
      supabase.from('sequence_steps').select('*').in('sequence_id', sequenceIds).order('step_order'),
      supabase.from('sequence_events').select('enrollment_id').in('enrollment_id', enrollmentIds).eq('event_type', 'replied'),
      fetchSendLogs(supabase, enrollmentIds),
      supabase.from('contacts').select('id, user_id, first_name, last_name, email').in('id', contactIds).is('deleted_at', null),
    ]);
    if (sequenceError || stepsError || replyError || sendLogError || contactError) {
      throw sequenceError || stepsError || replyError || sendLogError || contactError;
    }

    // Build in-memory lookup structures
    const sequenceMap = new Map(
      (sequenceRows ?? []).map((s: Sequence) => [s.id, s])
    );

    const stepsBySeqId = new Map<string, Step[]>();
    for (const step of (allStepsRows ?? []) as Step[]) {
      const arr = stepsBySeqId.get(step.sequence_id) ?? [];
      arr.push(step);
      stepsBySeqId.set(step.sequence_id, arr);
    }

    // Set of enrollment IDs that have a replied event
    const enrollmentsWithReply = new Set(
      (replyEventRows ?? []).map((e: { enrollment_id: string }) => e.enrollment_id)
    );

    // enrollment_id -> step_order -> send log entry
    const sendLogByEnrollment = new Map<string, Map<number, SendLogEntry>>();
    for (const log of (sendLogRows ?? []) as SendLogEntry[]) {
      if (log.status === 'bounced' && !log.message_id) continue;
      const inner = sendLogByEnrollment.get(log.enrollment_id) ?? new Map<number, SendLogEntry>();
      inner.set(log.step_order, log);
      sendLogByEnrollment.set(log.enrollment_id, inner);
    }

    const contactMap = new Map(
      (contactRows ?? []).map((c: Contact) => [c.id, c])
    );

    // Bulk-write accumulators — populate in pure computation loop, flush in parallel after
    type EnrRow = { id: string; [key: string]: unknown };
    const repliedRows: EnrRow[] = [];
    const pausedRows: EnrRow[] = [];
    const completedRows: EnrRow[] = [];
    const waitRows: EnrRow[] = [];
    type EmailJob = { enr: Enrollment; step: Step; contact: Contact | null; nextAction: string | null; log?: SendLogEntry };
    const emailJobs: EmailJob[] = [];

    for (const enr of enrList) {
      stats.processed++;
      try {
        const seq = sequenceMap.get(enr.sequence_id);
        if (!seq || seq.user_id !== enr.user_id) throw new Error('Inscrição não pertence ao proprietário da sequência');
        if (seq.status !== 'active') continue;

        const contact = contactMap.get(enr.contact_id);
        if (!contact || contact.user_id !== enr.user_id) {
          pausedRows.push({ id: enr.id, status: 'paused', paused_at: now.toISOString(), paused_reason: 'Contato arquivado ou indisponível' });
          stats.errors++;
          continue;
        }

        // 2. Pause-on-reply: se contato respondeu, pausa (Map lookup, no DB call)
        if (seq?.pause_on_reply) {
          if (enrollmentsWithReply.has(enr.id) || enr.replied_at) {
            repliedRows.push({ id: enr.id, status: 'replied', replied_at: enr.replied_at ?? now.toISOString() });
            continue;
          }
        }

        // 3. Steps from Map — no DB call
        const steps = stepsBySeqId.get(enr.sequence_id) ?? [];

        if (steps.length === 0) {
          completedRows.push({ id: enr.id, status: 'completed', completed_at: now.toISOString() });
          continue;
        }

        const currentStep = enr.current_step ?? 0;
        const nextStepOrder = currentStep + 1;
        let targetStep = steps.find((s) => s.step_order === nextStepOrder);

        // 4. Avaliar branching do step ANTERIOR — in-memory, no DB call
        if (currentStep > 0) {
          const prevStep = steps.find((s) => s.step_order === currentStep);
          if (prevStep && prevStep.condition_type !== 'always') {
            const sendLog = sendLogByEnrollment.get(enr.id)?.get(prevStep.step_order);
            const conditionMet = evaluateConditionInMemory(enr.id, prevStep, sendLog, enrollmentsWithReply);
            if (conditionMet === null) {
              const waitUntil = new Date(
                new Date(sendLog?.sent_at ?? enr.last_step_executed_at ?? enr.enrolled_at).getTime() +
                  prevStep.condition_wait_hours * 3600_000,
              );
              waitRows.push({ id: enr.id, next_action_at: waitUntil.toISOString() });
              continue;
            }
            const branchTo = conditionMet ? prevStep.branch_on_yes_step : prevStep.branch_on_no_step;
            if (branchTo !== null && branchTo !== undefined) {
              targetStep = steps.find((s) => s.step_order === branchTo);
            }
          }
        }

        if (!targetStep) {
          completedRows.push({ id: enr.id, status: 'completed', completed_at: now.toISOString() });
          continue;
        }

        // 5. Calcular próximo next_action_at (needed for both email and non-email advance)
        const upcomingStep = steps.find((s) => s.step_order === targetStep!.step_order + 1);
        let nextAction: string | null = null;
        if (upcomingStep) {
          const delayMs =
            (upcomingStep.delay_days * 86400 + upcomingStep.delay_hours * 3600) * 1000;
          nextAction = new Date(now.getTime() + delayMs).toISOString();
        }

        // 6. Accumulate work per channel
        if (targetStep.channel === 'email') {
          const log = sendLogByEnrollment.get(enr.id)?.get(targetStep.step_order);
          if (log?.status === 'bounced') {
            pausedRows.push({ id: enr.id, status: 'paused', paused_at: now.toISOString(), paused_reason: 'Envio devolvido; revise o endereço antes de retomar' });
            stats.errors++;
            continue;
          }
          emailJobs.push({ enr, step: targetStep, contact: contactMap.get(enr.contact_id) ?? null, nextAction, log });
        } else {
          pausedRows.push({
            id: enr.id,
            status: 'paused',
            paused_at: now.toISOString(),
            paused_reason: `Canal ${targetStep.channel} sem confirmação de execução`,
            metadata: {
              ...(enr.metadata ?? {}),
              pending_manual_step: { step_id: targetStep.id, step_order: targetStep.step_order, channel: targetStep.channel },
            },
          });
        }
      } catch (e) {
        console.error(`Erro enrollment ${enr.id}:`, e);
        stats.errors++;
      }
    }

    // Envio de email e atualização da inscrição dependem da confirmação do provedor.
    const emailResults = await Promise.allSettled(
      emailJobs.map((job) =>
        sendEmailStep(supabase, job.enr, job.step, job.contact, job.nextAction, job.log, sequenceMap.get(job.enr.sequence_id) ?? null)
      )
    );
    for (const [index, result] of emailResults.entries()) {
      if (result.status === 'fulfilled' && result.value.sent) stats.sent++;
      if (result.status === 'fulfilled' && result.value.paused) stats.paused++;
      if (result.status === 'fulfilled' && result.value.advanced) {
        stats.advanced++;
        if (!emailJobs[index].nextAction) stats.completed++;
      }
      else if (result.status !== 'fulfilled' || !result.value.skipped) stats.errors++;
    }

    const originalSteps = new Map(enrList.map(enr => [enr.id, enr.current_step]));
    const groups: Array<{ rows: EnrRow[]; stat: 'paused' | 'completed' | null }> = [
      { rows: repliedRows, stat: 'paused' },
      { rows: pausedRows, stat: 'paused' },
      { rows: completedRows, stat: 'completed' },
      { rows: waitRows, stat: null },
    ];
    for (const group of groups) {
      for (let offset = 0; offset < group.rows.length; offset += 10) {
        const writes = await Promise.all(group.rows.slice(offset, offset + 10).map(row => {
          const update = supabase.from('sequence_enrollments').update(row).eq('id', row.id).eq('status', 'active');
          const step = originalSteps.get(row.id);
          return (step === null || step === undefined ? update.is('current_step', null) : update.eq('current_step', step))
            .select('id').maybeSingle();
        }));
        for (const write of writes) {
          if (write.error) throw write.error;
          if (!write.data) stats.errors++;
          else if (group.stat) stats[group.stat]++;
        }
      }
    }

    const claimedIds = new Set<string>([
      ...repliedRows.map(r => r.id),
      ...pausedRows.map(r => r.id),
      ...completedRows.map(r => r.id),
      ...waitRows.map(r => r.id),
      ...emailJobs.map(j => j.enr.id),
    ]);
    await releaseClaim(supabase, 'sequence_enrollments', enrList, claimedIds);

    return new Response(JSON.stringify({ ok: stats.errors === 0, stats }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (e) {
    console.error('Sequence processor fatal:', e);
    return new Response(JSON.stringify({ ok: false, error: 'Internal server error', stats }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});

// Pure in-memory condition evaluation — no DB calls, uses pre-fetched Maps
async function fetchSendLogs(supabase: SupabaseClient, enrollmentIds: string[]) {
  const pageSize = 1000;
  const rows: SendLogEntry[] = [];
  for (let offset = 0; ; offset += pageSize) {
    const { data, error } = await supabase.from('sequence_send_log')
      .select('enrollment_id, step_order, sent_at, opened_at, clicked_at, status, message_id')
      .in('enrollment_id', enrollmentIds).in('status', ['sent', 'bounced'])
      .order('sent_at', { ascending: true }).order('id', { ascending: true })
      .range(offset, offset + pageSize - 1);
    if (error) return { data: null, error };
    rows.push(...((data ?? []) as SendLogEntry[]));
    if (!data || data.length < pageSize) return { data: rows, error: null };
  }
}

function evaluateConditionInMemory(
  enrollmentId: string,
  step: Step,
  sendLog: SendLogEntry | undefined,
  enrollmentsWithReply: Set<string>,
): boolean | null {
  if (!sendLog) return false;
  const elapsed = (Date.now() - new Date(sendLog.sent_at).getTime()) / 3600_000;
  if (elapsed < step.condition_wait_hours) return null;

  switch (step.condition_type) {
    case 'if_opened':     return !!sendLog.opened_at;
    case 'if_not_opened': return !sendLog.opened_at;
    case 'if_clicked':    return !!sendLog.clicked_at;
    case 'if_replied':    return enrollmentsWithReply.has(enrollmentId);
    case 'if_not_replied':return !enrollmentsWithReply.has(enrollmentId);
    default:              return true;
  }
}

async function sendEmailStep(
  supabase: SupabaseClient,
  enr: Enrollment,
  step: Step,
  contact: Contact | null,
  nextAction: string | null,
  confirmedLog?: SendLogEntry,
  sequence?: Sequence | null,
): Promise<EmailResult> {
  let accepted = !!confirmedLog?.message_id?.trim();
  let newlySent = false;
  let reservationToken: string | null = null;
  let reservationRequested = false;
  let reservationAcknowledged = false;
  let reservationRejected = false;
  let invocationStarted = false;
  let persisted = false;
  try {
    if (!contact || contact.user_id !== enr.user_id) throw new Error('Contato não pertence ao proprietário da inscrição');
    if (confirmedLog && !confirmedLog.message_id?.trim()) {
      await requireLegacyEmailResume(supabase, enr, step);
      confirmedLog = undefined;
    }

    const idempotencyKey = `seq-${enr.id}-step-${step.step_order}`;
    const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(idempotencyKey));
    const trackingToken = Array.from(new Uint8Array(digest), byte => byte.toString(16).padStart(2, '0')).join('').slice(0, 32);
    if (confirmedLog) {
      await completeEmailDelivery(supabase, enr, step, nextAction, confirmedLog.message_id!, trackingToken, null);
      return { sent: false, advanced: true, paused: false };
    }
    const { data: activeContacts, error: contactError } = await supabase.from('contacts')
      .select('id, user_id, first_name, last_name, email').eq('id', enr.contact_id)
      .eq('user_id', enr.user_id).is('deleted_at', null).limit(1).returns<Contact[]>();
    const activeContact = activeContacts?.[0];
    if (contactError || !activeContact || activeContact.user_id !== enr.user_id) {
      throw new Error('Contato arquivado ou indisponível antes do envio');
    }
    if (!activeContact.email) throw new Error('Contato sem email');
    // Quem pediu para sair não recebe: a inscrição pausa com o motivo. O banco confere de novo ao reservar.
    if ((await bloqueadosParaEnvio(supabase, [activeContact.id], 'email')).size > 0) {
      return { sent: false, advanced: false, paused: await pauseForReview(supabase, enr, {
        currentStep: enr.current_step, reason: 'O contato pediu para não receber mensagens por e-mail',
      }) };
    }
    const token = crypto.randomUUID();
    reservationToken = token;
    reservationRequested = true;
    const { data: payload, error: reservationError } = await supabase.rpc('reserve_sequence_email_send', {
      p_enrollment_id: enr.id, p_user_id: enr.user_id, p_step_id: step.id,
      p_current_step: enr.current_step ?? 0, p_token: token, p_step_order: step.step_order,
    });
    const reservation: unknown = payload;
    if (reservationError) {
      if (reservationError.code === '42501' && (
        reservationError.message === 'Contato indisponível para envio' ||
        reservationError.message === 'Etapa indisponível para envio'
      )) {
        const { data: pending, error: pendingError } = await supabase.from('sequence_email_reservations')
          .select('token').eq('enrollment_id', enr.id).limit(1);
        reservationRejected = !pendingError && Array.isArray(pending) && pending.length === 0;
      }
      throw reservationError;
    }
    if (!reservation) return { sent: false, advanced: false, paused: false, skipped: true };
    if (!isEmailReservation(reservation) || reservation.token !== token || reservation.user_id !== enr.user_id) {
      throw new Error('Reserva de envio divergente');
    }
    reservationAcknowledged = true;
    const body = (step.message_template ?? '')
      .replaceAll('{{first_name}}', reservation.first_name ?? '')
      .replaceAll('{{last_name}}', reservation.last_name ?? '');
    const subject = (step.subject ?? 'Mensagem')
      .replaceAll('{{first_name}}', reservation.first_name ?? '');

    invocationStarted = true;
    const { data: delivery, error: deliveryError } = await supabase.functions.invoke<{ ok: boolean; messageId: string }>('send-transactional-email', {
      signal: AbortSignal.timeout(20_000),
      body: {
        templateName: 'sequence-step',
        recipientEmail: reservation.email,
        idempotencyKey,
        templateData: { subject, body, trackingToken },
      },
    });
    if (await isMissingEmailFunction(deliveryError)) invocationStarted = false;
    if (deliveryError || delivery?.ok !== true || typeof delivery.messageId !== 'string' || !delivery.messageId.trim()) {
      throw new Error('Envio transacional não confirmado pelo provedor');
    }
    accepted = true;
    newlySent = true;

    await recordSequenceTouchpoint(supabase, enr, step, sequence);
    const committed = await completeEmailDelivery(supabase, enr, step, nextAction, delivery.messageId, trackingToken, subject);
    if (!committed) {
      // Reserva ja consumida por outra execucao: o e-mail saiu, mas esta inscricao
      // nao avancou. Pausa para revisao em vez de seguir sem registro.
      console.error(`Inscricao ${enr.id} alterada durante o envio; e-mail sem avanco registrado`);
      // O e-mail saiu de fato: conta como enviado, mas nao como avancado.
      return { sent: newlySent, advanced: false, paused: await pauseForReview(supabase, enr, {
        accepted: true, currentStep: enr.current_step, requireCas: false,
        reason: 'Provedor confirmou o envio; confirmacao atomica nao gravou, revise antes de retomar',
      }) };
    }
    persisted = true;
    return { sent: newlySent, advanced: true, paused: false };
  } catch (e) {
    console.error('sendEmailStep erro:', e);
    if (reservationRequested && !reservationAcknowledged && !reservationRejected) {
      console.error('Resultado da reserva de envio incerto; verifique a reserva antes de retomar:', enr.id);
      return { sent: false, advanced: false, paused: false };
    }
    const pause = supabase.from('sequence_enrollments').update({
      status: 'paused',
      paused_at: new Date().toISOString(),
      paused_reason: accepted ? 'Provedor confirmou o envio; persistência ou avanço exigem revisão'
        : reservationToken && invocationStarted ? 'Envio sem confirmação; reserva impede repetição e arquivamento até revisão do provedor'
        : 'Envio não confirmado; revise a integração antes de retomar',
    })
      .eq('id', enr.id).eq('status', 'active');
    const { data: paused, error: pauseError } = await (enr.current_step === null
      ? pause.is('current_step', null)
      : pause.eq('current_step', enr.current_step)).select('id').maybeSingle();
    if (pauseError) console.error('Não foi possível pausar a inscrição:', pauseError);
    if (!accepted) {
      const { error: failureError } = await supabase.from('sequence_send_log').insert({
        enrollment_id: enr.id,
        step_id: step.id,
        sequence_id: enr.sequence_id,
        contact_id: enr.contact_id,
        user_id: enr.user_id,
        step_order: step.step_order,
        channel: 'email',
        status: 'failed',
        error_message: e instanceof Error ? e.message : 'Envio não confirmado',
      });
      if (failureError) console.error('Não foi possível registrar a falha:', failureError);
    }
    return { sent: newlySent, advanced: false, paused: !!paused && !pauseError };
  } finally {
    if (reservationToken && reservationAcknowledged && (persisted || !invocationStarted)) {
      const { error } = await supabase.rpc('release_sequence_email_send', {
        p_enrollment_id: enr.id, p_token: reservationToken,
      }).abortSignal(AbortSignal.timeout(5_000));
      if (error) console.error('Reserva de envio mantida até revisão:', error);
    }
  }
}

/**
 * MARK-063: o e-mail da sequencia precisa virar ponto de contato na atribuicao.
 * Roda apos a confirmacao do provedor e antes do avanco da inscricao; e melhor
 * esforco, porque a falta do touchpoint nao pode bloquear o envio ja aceito.
 * A reserva por contato garante que a entrega concorrente nao repita o registro.
 */
async function recordSequenceTouchpoint(
  supabase: SupabaseClient,
  enr: Enrollment,
  step: Step,
  sequence?: Sequence | null,
) {
  const log = (error: unknown) =>
    console.error(`Touchpoint da sequencia nao registrado (enrollment ${enr.id}, etapa ${step.step_order}):`, error);
  try {
    if (!sequence) return;
    const { data: reservation, error: reservationError } = await supabase
      .from('sequence_email_reservations')
      .select('contact_id')
      .eq('enrollment_id', enr.id)
      .maybeSingle();
    if (reservationError) return log(reservationError);
    if (!reservation) return;
    const { error } = await supabase.from('attribution_touchpoints').insert({
      user_id: enr.user_id,
      contact_id: enr.contact_id,
      touchpoint_type: 'sequence',
      source: sequence.name ?? 'sequence',
      medium: 'email',
      metadata: {
        sequence_id: sequence.id,
        sequence_name: sequence.name,
        enrollment_id: enr.id,
        step_id: step.id,
        step_order: step.step_order,
        subject: step.subject,
      },
    });
    if (error) log(error);
  } catch (e) {
    log(e);
  }
}

async function isMissingEmailFunction(error: unknown): Promise<boolean> {
  if (!(error instanceof FunctionsHttpError) || error.context.status !== 404) return false;
  const body: unknown = await error.context.clone().json().catch(() => null);
  return body !== null && typeof body === 'object' && 'code' in body && body.code === 'NOT_FOUND';
}

async function requireLegacyEmailResume(supabase: SupabaseClient, enr: Enrollment, step: Step) {
  const retry = enr.metadata?.retry_unconfirmed_email;
  if (!retry || typeof retry !== 'object' || !('receipt_id' in retry) ||
    typeof retry.receipt_id !== 'string' || !('step_order' in retry) || retry.step_order !== step.step_order) {
    throw new Error('Envio anterior sem confirmação do provedor; revise antes de retomar');
  }
  const { data, error } = await supabase.from('sequence_events').select('id')
    .eq('id', retry.receipt_id).eq('enrollment_id', enr.id).eq('user_id', enr.user_id)
    .eq('sequence_id', enr.sequence_id).eq('contact_id', enr.contact_id)
    .eq('step_order', step.step_order).eq('event_type', 'email_resumed').maybeSingle();
  if (error || data?.id !== retry.receipt_id) throw new Error('Recibo de retomada do envio legado não confirmado');
}

/** Pausa a inscricao para revisao; devolve true so quando o CAS confirmou a pausa. */
async function pauseForReview(supabase: SupabaseClient, enr: { id: string }, options: {
  accepted?: boolean; reservationToken?: string; invocationStarted?: boolean;
  reason?: string; currentStep?: number | null; requireCas?: boolean;
} = {}): Promise<boolean> {
  const { accepted = false, reservationToken, invocationStarted = false, reason, currentStep, requireCas = true } = options;
  const update = supabase.from('sequence_enrollments').update({
    status: 'paused',
    paused_at: new Date().toISOString(),
    paused_reason: reason ?? (accepted ? 'Provedor confirmou o envio; persist?ncia ou avan?o exigem revis?o'
      : reservationToken && invocationStarted ? 'Envio sem confirma??o; reserva impede repeti??o e arquivamento at? revis?o do provedor'
      : 'Envio n?o confirmado; revise a integra??o antes de retomar'),
  })
    .eq('id', enr.id).eq('status', 'active');
  const scoped = requireCas
    ? (currentStep === null ? update.is('current_step', null) : update.eq('current_step', currentStep))
    : update;
  const { data, error } = await scoped.select('id').maybeSingle();
  if (error) {
    console.error('N?o foi poss?vel pausar a inscri??o:', error);
    return false;
  }
  return !!data;
}

async function completeEmailDelivery(
  supabase: SupabaseClient, enr: Enrollment, step: Step, nextAction: string | null,
  messageId: string, trackingToken: string, subject: string | null,
) {
  const { data, error } = await supabase.rpc('complete_sequence_email_delivery', {
    p_enrollment_id: enr.id, p_user_id: enr.user_id, p_step_id: step.id,
    p_current_step: enr.current_step ?? 0, p_message_id: messageId,
    p_tracking_token: trackingToken, p_next_action_at: nextAction, p_subject: subject,
  });
  if (error) throw error;
  // CAS sem linha = reserva ja consumida por outra execucao: o e-mail saiu, mas
  // esta inscricao nao avancou. Nao pode contar como enviado/avancado.
  return data === enr.id;
}
