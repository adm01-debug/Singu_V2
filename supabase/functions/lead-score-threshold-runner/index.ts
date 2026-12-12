// Lead Score Threshold Runner — dispara automações configuradas quando o score/grade muda.
// Modo: { contact_id, from_grade, to_grade, from_score, to_score }
// Aciona ações: notify | create_task | enroll_sequence | webhook | tag (respeitando cooldown).
import { createClient } from "npm:@supabase/supabase-js@2";
import { handleCorsAndMethod, withAuthOrServiceRole, isServiceRoleCaller, jsonError, jsonOk, guardBody } from "../_shared/auth.ts";
import { rateLimit } from "../_shared/rate-limit.ts";
import { validate } from "../_shared/validate.ts";
import { safeFetch } from "../_shared/safe-http.ts";

const limiter = rateLimit({ windowMs: 60_000, max: 120 });

interface Automation {
  id: string;
  user_id: string;
  name: string;
  trigger_type: 'grade_reached' | 'grade_dropped' | 'score_above' | 'score_below';
  grade_target: string | null;
  score_target: number | null;
  action_type: 'notify' | 'create_task' | 'enroll_sequence' | 'webhook' | 'tag';
  action_config: Record<string, unknown>;
  cooldown_hours: number;
  active: boolean;
  last_fired_at: string | null;
}

interface Payload {
  user_id: string;
  contact_id: string;
  from_grade: string | null;
  to_grade: string | null;
  from_score: number;
  to_score: number;
}

const GRADE_RANK: Record<string, number> = { D: 0, C: 1, B: 2, A: 3 };

function shouldFire(a: Automation, p: Payload): boolean {
  switch (a.trigger_type) {
    case 'grade_reached':
      if (!a.grade_target || !p.to_grade) return false;
      return p.to_grade === a.grade_target && p.from_grade !== a.grade_target;
    case 'grade_dropped':
      if (!a.grade_target || !p.to_grade) return false;
      return (
        (GRADE_RANK[p.to_grade] ?? -1) < (GRADE_RANK[a.grade_target] ?? -1) &&
        (GRADE_RANK[p.from_grade ?? ''] ?? -1) >= (GRADE_RANK[a.grade_target] ?? -1)
      );
    case 'score_above':
      if (a.score_target == null) return false;
      return p.to_score >= a.score_target && p.from_score < a.score_target;
    case 'score_below':
      if (a.score_target == null) return false;
      return p.to_score <= a.score_target && p.from_score > a.score_target;
  }
  return false;
}

Deno.serve(async (req: Request) => {
  const cors = handleCorsAndMethod(req);
  if (cors) return cors;

  const ip = req.headers.get('x-forwarded-for')?.split(',')[0]?.trim() ?? 'unknown';
  const limited = await limiter.checkAsync(ip, req);
  if (limited) return limited;

  const auth = await withAuthOrServiceRole(req);
  if (auth instanceof Response) return auth;

  const { body: rawBody, error: bodyError } = await guardBody(req, 64 * 1024);
  if (bodyError) return bodyError;

  const vls = validate(rawBody, {
    user_id:    { type: 'string', required: true, maxLength: 36 },
    contact_id: { type: 'string', required: true, maxLength: 36 },
    from_grade: { type: 'string', maxLength: 1 },
    to_grade:   { type: 'string', maxLength: 1 },
    from_score: { type: 'number', min: 0, max: 100 },
    to_score:   { type: 'number', min: 0, max: 100 },
  });
  if (!vls.ok) return jsonError(vls.error, 400, req);
  const { user_id, contact_id, from_grade, to_grade, from_score, to_score } = vls.data;
  if (typeof user_id !== 'string' || typeof contact_id !== 'string'
    || typeof from_score !== 'number' || typeof to_score !== 'number') {
    return jsonError('Transição de pontuação incompleta', 400, req);
  }
  const body: Payload = {
    user_id, contact_id, from_score, to_score,
    from_grade: typeof from_grade === 'string' ? from_grade : null,
    to_grade: typeof to_grade === 'string' ? to_grade : null,
  };
  if (!isServiceRoleCaller(auth) && auth.toLowerCase() !== body.user_id.toLowerCase()) {
    return jsonError('Usuário divergente do login', 403, req);
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const { data: contact, error: contactError } = await supabase.from('contacts').select('id')
    .eq('id', body.contact_id).eq('user_id', body.user_id).is('deleted_at', null).maybeSingle();
  if (contactError || !contact) return jsonError('Contato indisponível', 403, req);

  const { data: automations, error: automationError } = await supabase
    .from('lead_score_threshold_automations')
    .select('*')
    .eq('user_id', body.user_id)
    .eq('active', true);
  if (automationError) return jsonError('Não foi possível consultar as automações', 500, req);

  const list = (automations ?? []) as Automation[];
  const now = Date.now();
  const nowIso = new Date().toISOString();

  const toFire = list.filter(a => {
    if (!shouldFire(a, body)) return false;
    if (a.last_fired_at) {
      const since = (now - new Date(a.last_fired_at).getTime()) / 3600_000;
      if (since < a.cooldown_hours) return false;
    }
    return true;
  });

  if (toFire.length === 0) {
    return jsonOk({ ok: true, fired_count: 0, fired: [] }, req);
  }

  // --- PRE-FETCH PHASE (eliminates N+1 for tag and enroll_sequence) ---

  // Pre-fetch contact tags once for all tag-type actions (all share same contact_id)
  let contactCurrentTags: string[] = [];
  const hasTagActions = toFire.some(a => a.action_type === 'tag');
  if (hasTagActions) {
    const { data: c } = await supabase
      .from('contacts')
      .select('tags')
      .eq('id', body.contact_id)
      .maybeSingle();
    contactCurrentTags = (c?.tags as string[] | null) ?? [];
  }

  // --- DISPATCH LOOP (accumulate writes; only webhooks hit external I/O here) ---

  type AlertRow = { user_id: string; contact_id: string; type: string; title: string; description: string; priority: string; expires_at?: string; metadata?: Record<string, unknown> };
  const pendingAlerts: AlertRow[] = [];
  const pendingTasks: Array<{
    user_id: string;
    contact_id: string;
    title: string;
    description: string;
    priority: string;
    status: string;
    due_date: string;
  }> = [];
  let accumulatedTags = [...contactCurrentTags];
  let tagsModified = false;

  const results: Array<{ a: Automation; success: boolean; result: Record<string, unknown> }> = [];
  const fired: Array<{ automation_id: string; name: string; success: boolean }> = [];

  for (const a of toFire) {
    try {
      switch (a.action_type) {
        case 'notify': {
          const title = (a.action_config.title as string) || `Lead score: ${a.name}`;
          const description = (a.action_config.description as string)
            || `Contato passou de ${body.from_grade ?? '-'} (${body.from_score}) para ${body.to_grade ?? '-'} (${body.to_score})`;
          pendingAlerts.push({
            user_id: a.user_id,
            contact_id: body.contact_id,
            // O CHECK de alerts.type nao tem 'lead_score_threshold': o insert era
            // recusado pelo banco e o erro se perdia no Promise.all do flush.
            // 'opportunity' existe no CHECK; a origem fica em metadata.
            type: 'opportunity',
            metadata: {
              source: 'lead_score_threshold',
              automation_id: a.id,
              from_grade: body.from_grade ?? null,
              to_grade: body.to_grade ?? null,
              from_score: body.from_score,
              to_score: body.to_score,
            },
            title,
            description,
            priority: (a.action_config.priority as string) ?? 'medium',
          });
          results.push({ a, success: true, result: { kind: 'notify' } });
          fired.push({ automation_id: a.id, name: a.name, success: true });
          break;
        }
        case 'create_task': {
          const title = (a.action_config.title as string) || `Follow-up: ${a.name}`;
          const description = (a.action_config.description as string)
            || `Lead atingiu ${body.to_grade ?? body.to_score}. Ação recomendada.`;
          const dueHours = Number(a.action_config.due_in_hours ?? 24);
          const dueDate = new Date(Date.now() + dueHours * 3600_000).toISOString();
          // F/F36: escreve na tabela tasks (não em alerts com type='task')
          pendingTasks.push({
            user_id: a.user_id,
            contact_id: body.contact_id,
            title,
            description,
            priority: (a.action_config.priority as string) ?? 'high',
            status: 'pending',
            due_date: dueDate,
          });
          results.push({ a, success: true, result: { kind: 'create_task', due_date: dueDate } });
          fired.push({ automation_id: a.id, name: a.name, success: true });
          break;
        }
        case 'enroll_sequence': {
          const { data, error } = await supabase.rpc('enroll_lead_score_contact', {
            p_automation_id: a.id, p_contact_id: body.contact_id, p_user_id: a.user_id, p_event: body,
          });
          if (error) throw error;
          const result: unknown = data;
          if (result && typeof result === 'object' && 'skipped' in result
            && (result.skipped === 'cooldown' || result.skipped === 'already_enrolled')) break;
          if (!result || typeof result !== 'object' || !('id' in result) || typeof result.id !== 'string') {
            throw new Error('Inscrição automática não confirmada');
          }
          fired.push({ automation_id: a.id, name: a.name, success: true });
          break;
        }
        case 'webhook': {
          const url = a.action_config.url as string;
          if (!url || !/^https?:\/\//.test(url)) throw new Error('webhook url invalid');
          const headers: Record<string, string> = { 'Content-Type': 'application/json' };
          const secret = a.action_config.secret as string | undefined;
          if (secret) headers['X-Webhook-Secret'] = secret;
          // safeFetch resolve o host e recusa endereco interno/metadata (SEG-016):
          // a URL vem de `action_config.url`, configurada pelo usuario.
          const res = await safeFetch(url, {
            method: 'POST',
            headers,
            body: JSON.stringify({
              automation: a.name,
              contact_id: body.contact_id,
              from_grade: body.from_grade,
              to_grade: body.to_grade,
              from_score: body.from_score,
              to_score: body.to_score,
              fired_at: new Date().toISOString(),
            }),
            signal: AbortSignal.timeout(5000),
          });
          results.push({ a, success: res.ok, result: { kind: 'webhook', status: res.status } });
          fired.push({ automation_id: a.id, name: a.name, success: res.ok });
          break;
        }
        case 'tag': {
          const tag = (a.action_config.tag as string)?.trim();
          if (!tag) throw new Error('tag missing');
          if (accumulatedTags.includes(tag)) {
            results.push({ a, success: true, result: { kind: 'tag', skipped: 'already_tagged' } });
            fired.push({ automation_id: a.id, name: a.name, success: true });
            break;
          }
          accumulatedTags = [...accumulatedTags, tag];
          tagsModified = true;
          results.push({ a, success: true, result: { kind: 'tag', tag } });
          fired.push({ automation_id: a.id, name: a.name, success: true });
          break;
        }
      }
    } catch (e) {
      results.push({ a, success: false, result: { error: (e as Error).message } });
      fired.push({ automation_id: a.id, name: a.name, success: false });
    }
  }

  // --- BULK FLUSH (all accumulated writes in parallel) ---
  const successfulAutomations = results.filter(r => r.success);
  const logRows = results.map(({ a, success, result }) => ({
    user_id: a.user_id,
    automation_id: a.id,
    contact_id: body.contact_id,
    from_grade: body.from_grade,
    to_grade: body.to_grade,
    from_score: body.from_score,
    to_score: body.to_score,
    action_result: result,
    success,
  }));

  // Antes: erro de insert no flush era descartado (Promise.all) e o alerta
  // desaparecia sem ninguem saber. Agora cada escrita reporta sua falha.
  const flushErrors: Array<{ etapa: string; erro: string }> = [];
  const flush = async (etapa: string, op: PromiseLike<{ error: { message: string } | null }>) => {
    const { error } = await op;
    if (error) {
      console.error(`lead-score-threshold-runner: escrita em ${etapa} falhou:`, error.message);
      flushErrors.push({ etapa, erro: error.message });
    }
  };

  await Promise.all([
    logRows.length > 0
      ? flush('lead_score_threshold_log', supabase.from('lead_score_threshold_log').insert(logRows))
      : Promise.resolve(),
    pendingAlerts.length > 0 ? flush('alerts', supabase.from('alerts').insert(pendingAlerts)) : Promise.resolve(),
    pendingTasks.length > 0 ? flush('tasks', supabase.from('tasks').insert(pendingTasks)) : Promise.resolve(),
    tagsModified
      ? flush('contacts', supabase.from('contacts').update({ tags: accumulatedTags }).eq('id', body.contact_id))
      : Promise.resolve(),
    ...successfulAutomations.map(({ a }) =>
      flush('lead_score_threshold_automations', supabase.from('lead_score_threshold_automations').update({
        last_fired_at: nowIso,
        fired_count: ((a as unknown as { fired_count?: number }).fired_count ?? 0) + 1,
      }).eq('id', a.id))
    ),
  ]);

  return jsonOk({ ok: fired.every(action => action.success), fired_count: fired.filter(action => action.success).length, fired, flush_errors: flushErrors }, req);
});
