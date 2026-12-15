import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";
import {
  scopedCorsHeaders, requireCronSecretOrAuth,
  jsonError,
  jsonOk,
} from "../_shared/auth.ts";
import { extractTraceId, tracedLogger } from "../_shared/tracing.ts";
import { sendResendEmail } from "../_shared/resend.ts";

import { fetchAllPages } from "../_shared/pagination.ts";
import {
  type AlertType,
  agruparAvisos,
  alertKey,
  calculateHealthScore,
  type Aviso,
  type ContactRow,
  decideAlertType,
  type InteractionRow,
  summarizeInteractions,
} from "./health.ts";

interface HealthAlertSettings {
  user_id: string;
  email_notifications: boolean;
  push_notifications: boolean;
  critical_threshold: number;
  warning_threshold: number;
  notify_on_critical: boolean;
  notify_on_warning: boolean;
  email_address: string | null;
}

/** Depois que o usuário dispensa um alerta, o mesmo alerta só volta após este prazo. */
const COOLDOWN_DIAS = 7;
/** Acima disso, o usuário recebe 1 aviso-resumo por execução em vez de 1 por cliente. */
const MAX_AVISOS_INDIVIDUAIS = 5;
const INSERT_CHUNK = 500;

type NewAlert = Record<string, unknown>;
type PushTarget = { userId: string; title: string; body: string; contactId?: string; alertType: Aviso['alertType'] };
type EmailTarget = { to: string; subject: string; html: string; idempotencyKey: string; contactName: string; userId: string; alertType: Aviso['alertType'] };
type InAppTarget = { userId: string; title: string; message: string; alertType: Aviso['alertType'] };
type ContatosPorTipo = Map<string, { userId: string; alertType: AlertType; contactIds: string[] }>;
type CanalLog = { warn: (msg: string, data?: Record<string, unknown>) => void };

/**
 * Monta os alertas e os alvos de cada canal para um usuário.
 * Fica fora de Deno.serve para o handler não passar do limite de complexidade do lint;
 * a regra (score, deduplicação por chave, agrupamento de avisos) é a mesma.
 */
function montarAvisosDoUsuario(
  userSettings: HealthAlertSettings,
  contactsDoUsuario: ContactRow[],
  stats: ReturnType<typeof summarizeInteractions>,
  blockedKeys: Set<string>,
  now: number,
  alvos: {
    newAlertRows: NewAlert[]; pushTargets: PushTarget[]; emailTargets: EmailTarget[];
    inAppTargets: InAppTarget[]; contatosPorTipo: ContatosPorTipo; alertsCreated: string[];
  },
): { avisos: Aviso[]; semInteracao: number } {
  const avisos: Aviso[] = [];
  let semInteracao = 0;

  for (const contact of contactsDoUsuario) {
    const healthScore = calculateHealthScore(contact, stats.get(contact.id), now);
    if (!healthScore) { semInteracao++; continue; }

    const alertType = decideAlertType(healthScore.score, userSettings);
    if (!alertType) continue;

    const key = alertKey(contact.id, userSettings.user_id, alertType);
    if (blockedKeys.has(key)) continue;
    blockedKeys.add(key);

    const dias = healthScore.factors.lastInteractionDays;
    const alertTitle = alertType === 'critical'
      ? `⚠️ Saúde Crítica: ${healthScore.contactName}`
      : `⚡ Atenção: ${healthScore.contactName}`;
    const alertDescription = alertType === 'critical'
      ? `O cliente ${healthScore.contactName} está com saúde crítica (${healthScore.score}%). Último contato há ${dias} ${dias === 1 ? 'dia' : 'dias'}.`
      : `O cliente ${healthScore.contactName} precisa de atenção (${healthScore.score}%). Considere entrar em contato em breve.`;

    alvos.newAlertRows.push({
      user_id: userSettings.user_id,
      contact_id: contact.id,
      alert_type: alertType,
      health_score: healthScore.score,
      title: alertTitle,
      description: alertDescription,
      factors: healthScore.factors,
      notified_via: []
    });
    alvos.alertsCreated.push(healthScore.contactName);
    avisos.push({ alertKey: key, title: alertTitle, body: alertDescription, contactId: contact.id, contactName: healthScore.contactName, alertType });
    const chaveTipo = `${userSettings.user_id}:${alertType}`;
    const grupo = alvos.contatosPorTipo.get(chaveTipo) ?? { userId: userSettings.user_id, alertType, contactIds: [] };
    grupo.contactIds.push(contact.id);
    alvos.contatosPorTipo.set(chaveTipo, grupo);
  }

  if (avisos.length === 0) return { avisos, semInteracao };

  const dia = new Date(now).toISOString().slice(0, 10);
  const individuais = agruparAvisos(avisos, userSettings.user_id, MAX_AVISOS_INDIVIDUAIS);
  for (const a of individuais) {
    if (userSettings.push_notifications) {
      alvos.pushTargets.push({ userId: userSettings.user_id, title: a.title, body: a.body, contactId: a.contactId, alertType: a.alertType });
    }
    alvos.inAppTargets.push({ userId: userSettings.user_id, title: a.title, message: a.body, alertType: a.alertType });
    if (userSettings.email_notifications && userSettings.email_address) {
      alvos.emailTargets.push({
        to: userSettings.email_address,
        subject: a.title,
        html: `<p>${a.body}</p>`,
        idempotencyKey: `health-alert-${a.alertKey}-${dia}`,
        contactName: a.contactName,
        userId: userSettings.user_id,
        alertType: a.alertType,
      });
    }
  }

  return { avisos, semInteracao };
}

/**
 * Entrega no sino (`notifications`). Não depende de provedor externo: é o canal que garante
 * que o alerta chegue mesmo sem push/e-mail configurados. Devolve quantos alvos foram avisados.
 */
async function entregarNoSino(
  supabase: SupabaseClient,
  inAppTargets: InAppTarget[],
  contatosPorTipo: ContatosPorTipo,
  log: { error: (msg: string, data?: Record<string, unknown>) => void } & CanalLog,
  notificationsSent: string[],
): Promise<void> {
  if (inAppTargets.length === 0) return;
  const { error: inAppError } = await supabase.from("notifications").insert(inAppTargets.map(t => ({
    user_id: t.userId,
    title: t.title,
    message: t.message,
    type: "health_alert",
    // O painel de alertas sao os avisos na propria home (Index -> aba Relacionamentos); nao existe rota /alertas-saude.
    action_url: "/",
    // `notifications` não tem `metadata`; o vínculo com a entidade usa entity_type/entity_id (20261207250000).
    entity_type: "health_alert",
    entity_id: null,
  })));
  if (inAppError) { log.error("in_app_notif_failed", { error: inAppError.message }); return; }
  for (const t of inAppTargets) notificationsSent.push(`in_app:${t.userId}`);
  for (const grupo of contatosPorTipo.values()) {
    await marcarCanal(supabase, grupo.userId, grupo.contactIds, grupo.alertType, ["in_app"], log);
  }
}

/**
 * Grava em blocos. O índice único parcial (1 alerta aberto por contato+tipo) recusa corrida
 * entre execuções; nesse caso o bloco é regravado linha a linha ignorando o duplicado.
 */
async function gravarAlertas(
  supabase: SupabaseClient,
  rows: Record<string, unknown>[],
  log: { error: (msg: string, data?: Record<string, unknown>) => void },
) {
  for (let i = 0; i < rows.length; i += INSERT_CHUNK) {
    const chunk = rows.slice(i, i + INSERT_CHUNK);
    const { error } = await supabase.from("health_alerts").insert(chunk);
    if (!error) continue;
    if (error.code !== "23505") {
      log.error("bulk_create_alerts_failed", { error: error.message });
      continue;
    }
    for (const row of chunk) {
      const { error: rowError } = await supabase.from("health_alerts").insert(row);
      if (rowError && rowError.code !== "23505") log.error("create_alert_failed", { error: rowError.message });
    }
  }
}

/**
 * Registra em `health_alerts.notified_via` o canal que realmente entregou (a tela e o suporte
 * dependem disso: antes a coluna era gravada vazia e nao dava para saber se o cliente foi avisado).
 */
async function marcarCanal(
  supabase: SupabaseClient,
  userId: string,
  contactIds: string[],
  alertType: AlertType | undefined,
  canais: Array<'email' | 'push' | 'in_app'>,
  log: { warn: (msg: string, data?: Record<string, unknown>) => void },
) {
  if (contactIds.length === 0 || canais.length === 0) return;
  const { data, error } = await supabase.from("health_alerts")
    .select("id, notified_via")
    .eq("user_id", userId).eq("alert_type", alertType).eq("dismissed", false)
    .in("contact_id", contactIds);
  if (error) { log.warn("mark_channel_read_failed", { userId, error: error.message }); return; }
  for (const row of (data ?? []) as Array<{ id: string; notified_via: string[] | null }>) {
    const atuais = new Set(row.notified_via ?? []);
    const antes = atuais.size;
    for (const canal of canais) atuais.add(canal);
    if (atuais.size === antes) continue;
    const { error: updError } = await supabase.from("health_alerts")
      .update({ notified_via: [...atuais] }).eq("id", row.id);
    if (updError) log.warn("mark_channel_write_failed", { alertId: row.id, error: updError.message });
  }
}

<<<<<<< HEAD
=======
type ContatoAvaliado =
  | { tipo: 'sem_interacao' }
  | { tipo: 'sem_aviso' }
  | {
      tipo: 'aviso';
      alertType: AlertType;
      nome: string;
      aviso: Aviso;
      linha: Record<string, unknown>;
    };

/**
 * Decide o alerta de um contato. Fica fora de `Deno.serve` porque a soma das condicoes
 * (contato sem interacao, fora de limiar, ja avisado) estourava o limite de complexidade do lint.
 * `blockedKeys` e compartilhado e recebe a chave do alerta assim que ele e decidido: e o que
 * impede dois alertas iguais na mesma execucao.
 */
function avaliarContato(
  contact: ContactRow,
  statsDoUsuario: ReturnType<typeof summarizeInteractions>,
  userSettings: HealthAlertSettings,
  blockedKeys: Set<string>,
  now: number,
): ContatoAvaliado {
  const healthScore = calculateHealthScore(contact, statsDoUsuario.get(contact.id), now);
  if (!healthScore) return { tipo: 'sem_interacao' };

  const alertType = decideAlertType(healthScore.score, userSettings);
  if (!alertType) return { tipo: 'sem_aviso' };

  const key = alertKey(contact.id, userSettings.user_id, alertType);
  if (blockedKeys.has(key)) return { tipo: 'sem_aviso' };
  blockedKeys.add(key);

  const dias = healthScore.factors.lastInteractionDays;
  const alertTitle = alertType === 'critical'
    ? `⚠️ Saúde Crítica: ${healthScore.contactName}`
    : `⚡ Atenção: ${healthScore.contactName}`;
  const alertDescription = alertType === 'critical'
    ? `O cliente ${healthScore.contactName} está com saúde crítica (${healthScore.score}%). Último contato há ${dias} ${dias === 1 ? 'dia' : 'dias'}.`
    : `O cliente ${healthScore.contactName} precisa de atenção (${healthScore.score}%). Considere entrar em contato em breve.`;

  return {
    tipo: 'aviso',
    alertType,
    nome: healthScore.contactName,
    aviso: { alertKey: key, title: alertTitle, body: alertDescription, contactId: contact.id, contactName: healthScore.contactName, alertType },
    linha: {
      user_id: userSettings.user_id,
      contact_id: contact.id,
      alert_type: alertType,
      health_score: healthScore.score,
      title: alertTitle,
      description: alertDescription,
      factors: healthScore.factors,
      notified_via: []
    },
  };
}

>>>>>>> origin/main
Deno.serve(async (req) => {
  const traceId = extractTraceId(req);
  const log = tracedLogger(traceId, "check-health-alerts");

  if (req.method === "OPTIONS") {
    return new Response(null, { headers: scopedCorsHeaders(req) });
  }

  const guard = await requireCronSecretOrAuth(req);
  if (guard instanceof Response) {
    log.warn("unauthorized_access");
    return guard;
  }

  try {
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!
    );

    log.info("check_started");

    const { data: allSettings, error: settingsError } = await supabase
      .from("health_alert_settings")
      .select("*");

    if (settingsError) {
      log.error("fetch_settings_failed", { error: settingsError.message });
      throw settingsError;
    }

    const settings: HealthAlertSettings[] = allSettings ?? [];
    if (settings.length === 0) {
      log.info("no_settings_found");
      return jsonOk({ success: true, alertsCreated: 0, notificationsSent: 0, message: 'No health alert settings configured', traceId }, req);
    }

    const allUserIds = settings.map(s => s.user_id);
    const now = Date.now();
    const cooldownIso = new Date(now - COOLDOWN_DIAS * 24 * 60 * 60 * 1000).toISOString();

    // Tudo paginado: o PostgREST devolve no máximo 1.000 linhas por consulta. Antes, contatos,
    // interações e alertas recentes vinham truncados em 1.000 — a deduplicação não enxergava a
    // maioria dos alertas (≈500 duplicados por hora) e quase todo contato parecia "sem interação"
    // (score 13 → 100% crítico).
    const [contacts, interactions, existingAlerts] = await Promise.all([
      fetchAllPages<ContactRow>((from, to) => supabase.from("contacts")
        .select("id, first_name, last_name, full_name, relationship_score, sentiment, user_id")
        .in("user_id", allUserIds)
        .is("deleted_at", null)
        .or("is_duplicate.is.null,is_duplicate.eq.false")
        .order("id")
        .range(from, to)),
      fetchAllPages<InteractionRow & { user_id: string }>((from, to) => supabase.from("interactions")
        .select("contact_id, created_at, user_id")
        .in("user_id", allUserIds)
        .order("id")
        .range(from, to)),
      // Bloqueia repetição: alerta ABERTO do mesmo contato+tipo, ou dispensado pelo usuário
      // há menos de COOLDOWN_DIAS (arquivados pela limpeza não contam).
      fetchAllPages<{ contact_id: string; user_id: string; alert_type: string }>((from, to) => supabase
        .from("health_alerts")
        .select("contact_id, user_id, alert_type")
        .in("user_id", allUserIds)
        .or(`dismissed.eq.false,and(arquivado_em.is.null,created_at.gte.${cooldownIso})`)
        .order("id")
        .range(from, to)),
    ]);

    // Contato de demonstração ou sem dono: o dono não existe em auth.users (ex.: carga de
    // demonstração). Só confere quem tem contato.
    const donos = [...new Set(contacts.map(c => c.user_id))];
    const donosReais = new Set<string>();
    await Promise.all(donos.map(async (id) => {
      const { data, error } = await supabase.auth.admin.getUserById(id);
      if (!error && data?.user) donosReais.add(id);
      else log.warn("contact_owner_not_found", { userId: id });
    }));

    const contactsByUser = new Map<string, ContactRow[]>();
    for (const c of contacts) {
      if (!donosReais.has(c.user_id)) continue;
      if (!contactsByUser.has(c.user_id)) contactsByUser.set(c.user_id, []);
      contactsByUser.get(c.user_id)!.push(c);
    }

    const interactionsByUser = new Map<string, InteractionRow[]>();
    for (const i of interactions) {
      if (!interactionsByUser.has(i.user_id)) interactionsByUser.set(i.user_id, []);
      interactionsByUser.get(i.user_id)!.push(i);
    }

    const blockedKeys = new Set<string>(existingAlerts.map(a => alertKey(a.contact_id, a.user_id, a.alert_type)));

<<<<<<< HEAD
    const newAlertRows: NewAlert[] = [];
    const pushTargets: PushTarget[] = [];
    // E-mail de alerta: só conta em `notificationsSent` quando o provedor confirma.
    const emailTargets: EmailTarget[] = [];
    // Notificacao dentro do sistema (sino): nao depende de provedor externo.
    const inAppTargets: InAppTarget[] = [];
    const contatosPorTipo: ContatosPorTipo = new Map();
=======
    type NewAlert = Record<string, unknown>;
    type PushTarget = { userId: string; title: string; body: string; contactId?: string; alertType: Aviso['alertType'] };
    const newAlertRows: NewAlert[] = [];
    const pushTargets: PushTarget[] = [];
    // E-mail de alerta: só conta em `notificationsSent` quando o provedor confirma.
    type EmailTarget = { to: string; subject: string; html: string; idempotencyKey: string; contactName: string; userId: string; alertType: Aviso['alertType'] };
    const emailTargets: EmailTarget[] = [];
    // Notificacao dentro do sistema (sino): nao depende de provedor externo, entao e o canal que
    // garante que o alerta chegue mesmo sem push/e-mail configurados.
    type InAppTarget = { userId: string; title: string; message: string; alertType: Aviso['alertType']; contactId?: string };
    const inAppTargets: InAppTarget[] = [];
    const contatosPorTipo = new Map<string, { userId: string; alertType: AlertType; contactIds: string[] }>();
>>>>>>> origin/main
    const alertsCreated: string[] = [];
    const notificationsSent: string[] = [];
    let semInteracao = 0;

    for (const userSettings of settings) {
<<<<<<< HEAD
      const resultado = montarAvisosDoUsuario(
        userSettings,
        contactsByUser.get(userSettings.user_id) ?? [],
        summarizeInteractions(interactionsByUser.get(userSettings.user_id) ?? [], now),
        blockedKeys,
        now,
        { newAlertRows, pushTargets, emailTargets, inAppTargets, contatosPorTipo, alertsCreated },
      );
      semInteracao += resultado.semInteracao;
=======
      const contactsDoUsuario = contactsByUser.get(userSettings.user_id) ?? [];
      const stats = summarizeInteractions(interactionsByUser.get(userSettings.user_id) ?? [], now);
      const avisos: Aviso[] = [];

      for (const contact of contactsDoUsuario) {
        const avaliado = avaliarContato(contact, stats, userSettings, blockedKeys, now);
        if (avaliado.tipo === 'sem_interacao') { semInteracao++; continue; }
        if (avaliado.tipo === 'sem_aviso') continue;

        newAlertRows.push(avaliado.linha);
        alertsCreated.push(avaliado.nome);
        avisos.push(avaliado.aviso);
        const chaveTipo = `${userSettings.user_id}:${avaliado.alertType}`;
        const grupo = contatosPorTipo.get(chaveTipo) ?? { userId: userSettings.user_id, alertType: avaliado.alertType, contactIds: [] };
        grupo.contactIds.push(contact.id);
        contatosPorTipo.set(chaveTipo, grupo);
      }

      if (avisos.length === 0) continue;
      const dia = new Date(now).toISOString().slice(0, 10);
      const individuais = agruparAvisos(avisos, userSettings.user_id, MAX_AVISOS_INDIVIDUAIS);
      for (const a of individuais) {
        if (userSettings.push_notifications) {
          pushTargets.push({ userId: userSettings.user_id, title: a.title, body: a.body, contactId: a.contactId, alertType: a.alertType });
        }
        inAppTargets.push({ userId: userSettings.user_id, title: a.title, message: a.body, alertType: a.alertType, contactId: a.contactId });
        if (userSettings.email_notifications && userSettings.email_address) {
          emailTargets.push({
            to: userSettings.email_address,
            subject: a.title,
            html: `<p>${a.body}</p>`,
            idempotencyKey: `health-alert-${a.alertKey}-${dia}`,
            contactName: a.contactName,
            userId: userSettings.user_id,
            alertType: a.alertType,
          });
        }
      }
>>>>>>> origin/main
    }

    await gravarAlertas(supabase, newAlertRows, log);

    // Canal in-app (sino): sempre tentado, porque nao depende de provedor nem de configuracao.
<<<<<<< HEAD
    await entregarNoSino(supabase, inAppTargets, contatosPorTipo, log, notificationsSent);
=======
    if (inAppTargets.length > 0) {
      const { error: inAppError } = await supabase.from("notifications").insert(inAppTargets.map(t => ({
        user_id: t.userId,
        title: t.title,
        message: t.message,
        type: "health_alert",
        // Central de notificacoes le entity_type/entity_id (linkInternoSeguro -> /contatos/:id);
        // a ficha do contato e onde o alerta de saude e resolvido. Aviso-resumo nao tem contato unico.
        action_url: t.contactId ? `/contatos/${t.contactId}` : "/",
        entity_type: "contact",
        entity_id: t.contactId ?? null,
      })));
      if (inAppError) log.error("in_app_notif_failed", { error: inAppError.message });
      else {
        for (const t of inAppTargets) notificationsSent.push(`in_app:${t.userId}`);
        for (const grupo of contatosPorTipo.values()) {
          await marcarCanal(supabase, grupo.userId, grupo.contactIds, grupo.alertType, ["in_app"], log);
        }
      }
    }
>>>>>>> origin/main

    // Send push notifications in parallel (can't be batched into a single payload)
    const pushResults = await Promise.allSettled(
      pushTargets.map(async (t) => {
        const { error: pushError } = await supabase.functions.invoke("send-push-notification", {
          body: {
            userId: t.userId,
            title: t.title,
            body: t.body,
            data: { type: 'health_alert', contactId: t.contactId, url: t.contactId ? `/contatos/${t.contactId}` : '/' }
          },
          headers: { 'x-trace-id': traceId }
        });
        if (pushError) {
          log.warn("push_notif_failed", { userId: t.userId, error: pushError.message });
          return;
        }
        notificationsSent.push(`push:${t.contactId ?? 'resumo'}`);
        if (t.alertType) await marcarCanal(supabase, t.userId, t.contactId ? [t.contactId] : [], t.alertType, ["push"], log);
      })
    );
    pushResults.forEach((r, i) => {
      if (r.status === "rejected") {
        log.error("push_notif_error", { userId: pushTargets[i].userId, error: String(r.reason) });
      }
    });

    // E-mail: só conta como enviado quando o provedor confirma. Falha fica registrada e
    // visível no resultado, nunca some nem vira sucesso.
    const emailFailures: string[] = [];
    await Promise.all(emailTargets.map(async (t) => {
      try {
        const sent = await sendResendEmail({ to: t.to, subject: t.subject, html: t.html, idempotencyKey: t.idempotencyKey });
        if (sent.ok) {
          notificationsSent.push(`email:${t.contactName}`);
          const tipo = t.alertType;
          const grupo = tipo ? contatosPorTipo.get(`${t.userId}:${tipo}`) : undefined;
          if (grupo) await marcarCanal(supabase, grupo.userId, grupo.contactIds, grupo.alertType, ["email"], log);
        }
        else {
          emailFailures.push(`${t.contactName}: ${sent.error}`);
          log.warn("email_notif_failed", { contact: t.contactName, error: sent.error });
        }
      } catch (err) {
        const mensagem = err instanceof Error ? err.message : String(err);
        emailFailures.push(`${t.contactName}: ${mensagem}`);
        log.warn("email_notif_error", { contact: t.contactName, error: mensagem });
      }
    }));

    log.info("check_complete", {
      alertsCreated: alertsCreated.length,
      skippedNoInteraction: semInteracao,
      notificationsSent: notificationsSent.length,
      emailConfigured: emailTargets.length,
      emailFailures: emailFailures.length,
    });

    return jsonOk({
      success: true,
      alertsCreated: alertsCreated.length,
      notificationsSent: notificationsSent.length,
      details: { alerts: alertsCreated, notifications: notificationsSent, emailFailures },
      traceId
    }, req);
  } catch (error: unknown) {
    log.error("fatal_error", { error: error instanceof Error ? error.message : String(error) });
    return jsonError("Internal server error", 500, req);
  }
});
