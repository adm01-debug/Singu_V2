import { createClient } from "npm:@supabase/supabase-js@2";
import { sendTrackedNotification } from "../_shared/notification-delivery.ts";
import { scopedCorsHeaders, jsonError, jsonOk } from "../_shared/auth.ts";
import { requireCronSecretOrAdmin } from "../_shared/admin-guard.ts";
import { whatsappProviderFromEnv } from "../_shared/whatsapp-channel.ts";
import { carregarPreferencias, decidirEntrega, urgenciaValida } from "../_shared/preferencias-de-entrega.ts";

interface EnvelopeNotificacao {
  notificacao?: unknown;
  ownerId: string | null;
}

/**
 * Envelope explicito do enfileiramento manual:
 *   { "action": "enqueue", "notification": { title, body, ... } }
 * Qualquer outro corpo e uma requisicao de lote. O corpo e clonado para nao
 * consumir o stream de quem for ler depois.
 */
async function lerEnvelope(req: Request): Promise<EnvelopeNotificacao> {
  if (req.method !== 'POST' && req.method !== 'PUT') return { ownerId: null };
  let bruto: Record<string, unknown> | null = null;
  try {
    const texto = await req.clone().text();
    if (texto.trim()) bruto = JSON.parse(texto) as Record<string, unknown>;
  } catch {
    return { ownerId: null };
  }
  if (!bruto || bruto.action !== 'enqueue') return { ownerId: null };

  const notificacao = bruto.notification ?? null;
  const token = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '').trim().replace(/\s+/g, '');
  if (token) {
    const url = Deno.env.get('SUPABASE_URL');
    const anon = Deno.env.get('SUPABASE_ANON_KEY');
    if (!url || !anon) return { notificacao, ownerId: null };
    try {
      const resposta = await fetch(`${url}/auth/v1/user`, { headers: { Authorization: `Bearer ${token}`, apikey: anon } });
      if (!resposta.ok) return { notificacao, ownerId: null };
      const perfil = await resposta.json() as { id?: string };
      return { notificacao, ownerId: perfil?.id ?? null };
    } catch {
      return { notificacao, ownerId: null };
    }
  }
  const cron = Deno.env.get('CRON_SECRET');
  const alvo = bruto.userId;
  if (cron && req.headers.get('x-cron-secret') === cron && typeof alvo === 'string') return { notificacao, ownerId: alvo };
  return { notificacao, ownerId: null };
}

const TIPO_DE_EVENTO = /^[a-z0-9_.:-]{1,64}$/i;
const URGENCIAS = ['low', 'normal', 'high', 'critical'];

/**
 * Insere UMA notificacao do usuario dono do pedido, com a mesma janela de
 * deduplicacao por bundle_key (6h) da RPC enqueue_smart_notification — que e
 * SECURITY DEFINER e por isso nao serve ao JWT do proprio usuario.
 */
async function enfileirarNotificacao(corpo: unknown, ownerId: string | null): Promise<string | Response> {
  if (!ownerId) return jsonError('Não autenticado', 401);
  const dados = (corpo && typeof corpo === 'object' ? corpo : {}) as Record<string, unknown>;
  const eventType = typeof dados.event_type === 'string' ? dados.event_type.trim() : '';
  const title = typeof dados.title === 'string' ? dados.title.trim() : '';
  if (!TIPO_DE_EVENTO.test(eventType)) return jsonError('event_type invalido', 400);
  if (!title || title.length > 200) return jsonError('title obrigatorio (ate 200 caracteres)', 400);
  const urgency = URGENCIAS.includes(String(dados.urgency)) ? String(dados.urgency) : 'normal';
  const bundleKey = typeof dados.bundle_key === 'string' && dados.bundle_key.trim() ? dados.bundle_key.trim() : null;
  const texto = (valor: unknown, limite: number) =>
    typeof valor === 'string' && valor.trim() ? valor.trim().slice(0, limite) : null;

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  if (bundleKey) {
    const { data: existente, error: erroBusca } = await supabase.from('smart_notifications')
      .select('id, urgency, bundle_count')
      .eq('user_id', ownerId).eq('bundle_key', bundleKey)
      .in('status', ['pending', 'delivered', 'snoozed'])
      .gte('created_at', new Date(Date.now() - 6 * 60 * 60 * 1000).toISOString())
      .order('created_at', { ascending: false }).limit(1).maybeSingle();
    if (erroBusca) return jsonError(erroBusca.message, 500);
    if (existente) {
      const atual = (existente as { id: string; urgency?: string; bundle_count?: number });
      const nova = urgency === 'critical' || atual.urgency === 'critical' ? 'critical'
        : urgency === 'high' || atual.urgency === 'high' ? 'high' : atual.urgency;
      const { error: erroUpdate } = await supabase.from('smart_notifications')
        .update({ bundle_count: (atual.bundle_count ?? 1) + 1, urgency: nova })
        .eq('id', atual.id);
      if (erroUpdate) return jsonError(erroUpdate.message, 500);
      return atual.id;
    }
  }

  const { data: criada, error: erroInsert } = await supabase.from('smart_notifications').insert({
    user_id: ownerId,
    event_type: eventType.slice(0, 64),
    title: title.slice(0, 200),
    body: texto(dados.body, 2000),
    entity_type: texto(dados.entity_type, 64),
    entity_id: texto(dados.entity_id, 128),
    urgency,
    bundle_key: bundleKey,
    action_url: texto(dados.action_url, 500),
    payload: dados.payload && typeof dados.payload === 'object' ? dados.payload : {},
    decided_channel: 'in_app',
    decision_reason: 'manual_enqueue',
  }).select('id');
  if (erroInsert) return jsonError(erroInsert.message, 500);
  const linha = (Array.isArray(criada) ? criada[0] : criada) as { id?: string } | null;
  if (!linha?.id) return jsonError('Notificação não confirmada pelo banco', 502);
  return linha.id;
}

// eslint-disable-next-line sonarjs/cognitive-complexity -- handler unico da EF: guard + lote + enqueue
Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response(null, { headers: cors });

  // EDGE-164: o lote abaixo varre TODOS os profiles e roda com service_role, entao
  // o caminho JWT exige admin (o cron continua pelo x-cron-secret). O enfileiramento
  // manual de UMA notificacao vem antes, restrito ao proprio usuario.
  const envelope = await lerEnvelope(req);
  if (envelope.notificacao !== undefined) {
    const criada = await enfileirarNotificacao(envelope.notificacao, envelope.ownerId);
    if (criada instanceof Response) return criada;
    return new Response(JSON.stringify({ success: true, id: criada || null, stats: { notificationsSent: 0 } }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  const guard = await requireCronSecretOrAdmin(req);
  if (guard instanceof Response) return guard;

  const supabaseClient = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? ''
  );

  // Validado antes de qualquer reserva: configuracao invalida nao pode queimar o lembrete.
  // Zapp Web V2 e o canal dos avisos aos colaboradores, para o contato e para o grupo
  // (ver _shared/whatsapp-channel.ts).
  const whatsappProvider = whatsappProviderFromEnv();
  if (!whatsappProvider) {
    console.error('smart-notify: canal do Zapp ausente ou invalido; nada foi reservado.');
    return jsonError('Canal de WhatsApp nao configurado', 502, req);
  }


  try {
    const { error: expiryError } = await supabaseClient.from('notification_logs')
      .update({ delivery_status: 'unknown' })
      .eq('delivery_status', 'pending')
      .lte('claim_expires_at', new Date().toISOString());
    if (expiryError) throw expiryError;

    // 1. Fetch all users to check reminders for
    const { data: users, error: usersError } = await supabaseClient
      .from('profiles')
      .select('id, first_name, email, phone');

    if (usersError) throw usersError;

    // F/F54: `contact_automation_settings.escalation_role` estava sendo lido mas nunca usado — o
    // escalonamento caia no telefone do proprio responsavel. Carregamos user_roles uma vez e
    // resolvemos, por papel configurado, quem realmente deve receber o aviso de atraso.
    let roleRows: Array<{ user_id: string; role: string }> = [];
    try {
      const { data, error: rolesError } = await supabaseClient
        .from('user_roles')
        .select('user_id, role');
      if (rolesError) throw rolesError;
      roleRows = (data ?? []) as Array<{ user_id: string; role: string }>;
    } catch (erro) {
      // Sem os papeis o escalonamento cai no responsavel; nao pode derrubar os lembretes.
      console.error('smart-notify: falha ao ler user_roles; escalonamento usa o responsavel.', erro);
    }
    const phoneByUserId = new Map<string, string | null>(
      (users ?? []).map((u: { id: string; phone: string | null }) => [u.id, u.phone])
    );
    const userIdsByRole = new Map<string, string[]>();
    for (const r of roleRows) {
      const lista = userIdsByRole.get(r.role) ?? [];
      lista.push(r.user_id);
      userIdsByRole.set(r.role, lista);
    }
    // Escalonamento: usuarios com o papel pedido e telefone cadastrado. Vazio = usa o responsavel.
    const escalationRecipients = (papel: string | null | undefined, responsavelId: string): string[] => {
      const candidatos = (userIdsByRole.get(papel ?? '') ?? [])
        .filter((id) => id !== responsavelId && phoneByUserId.get(id));
      if (candidatos.length > 0) return candidatos;
      return phoneByUserId.get(responsavelId) ? [responsavelId] : [];
    };

    const stats = { usersProcessed: 0, notificationsSent: 0, notificationsFailed: 0, notificationsPending: 0, notificationsSilenced: 0 };

    // Pre-batch: fetch all pending next actions for all users in one query
    const userIds = users.map((u: { id: string }) => u.id);
    // Canal e horario de silencio de quem RECEBE (no escalonamento, o gestor).
    const preferencias = await carregarPreferencias(supabaseClient, userIds);
    const { data: allActions, error: actionsError } = await supabaseClient
      .from('contact_next_actions')
      .select(`
        id, action, urgency, contact_id, user_id, generated_at,
        contacts:contact_id (id, first_name, last_name)
      `)
      .in('user_id', userIds)
      .eq('status', 'pending')
      .limit(1000);
    if (actionsError) throw actionsError;

    type ActionRow = { id: string; action: string; urgency: string; contact_id: string; user_id: string; generated_at: string; contacts: unknown };
    const allActionRows = (allActions ?? []) as ActionRow[];
    const actionsByUser = new Map<string, ActionRow[]>();
    for (const a of allActionRows) {
      const arr = actionsByUser.get(a.user_id) ?? [];
      arr.push(a);
      actionsByUser.set(a.user_id, arr);
    }

    // Pre-batch: fetch ALL contact_automation_settings and notification_logs up-front
    const allContactIds = [...new Set(allActionRows.map((a) => a.contact_id))];
    const allReminderIdsGlobal = allActionRows.flatMap((a) => [`nba-esc-${a.id}`, `nba-rem-${a.id}`]);
    const [settingsResult, logsResult] = await Promise.all([
      allContactIds.length > 0
        ? supabaseClient.from('contact_automation_settings')
            .select('contact_id, escalation_enabled, delay_hours, reminder_enabled, escalation_role')
            .in('contact_id', allContactIds)
        : Promise.resolve({ data: [], error: null }),
      allReminderIdsGlobal.length > 0
        ? supabaseClient.from('notification_logs')
            .select('reminder_id, channel, delivery_status')
            .in('reminder_id', allReminderIdsGlobal)
        : Promise.resolve({ data: [], error: null }),
    ]);
    if (settingsResult.error) throw settingsResult.error;
    if (logsResult.error) throw logsResult.error;
    const globalSettingsMap = new Map(
      ((settingsResult as { data: Array<{ contact_id: string }> }).data ?? []).map((s) => [s.contact_id, s])
    );
    const globalNotifiedMap = new Map<string, Map<string, string>>();
    for (const log of (logsResult as { data: Array<{ reminder_id: string; channel: string; delivery_status: string }> }).data ?? []) {
      if (!globalNotifiedMap.has(log.reminder_id)) globalNotifiedMap.set(log.reminder_id, new Map());
      globalNotifiedMap.get(log.reminder_id)!.set(log.channel, log.delivery_status);
    }

    for (const user of users) {
      stats.usersProcessed++;

      const actions = actionsByUser.get(user.id)?.slice(0, 10) ?? [];

      if (actions.length > 0) {
        const now = new Date();
        const settingsMap = globalSettingsMap;
        const notifiedMap = globalNotifiedMap;

        for (const action of actions) {
          // eslint-disable-next-line @typescript-eslint/no-explicit-any -- Supabase joined relation type not fully typed
          const settings = settingsMap.get(action.contact_id) as any;
          if (!settings) continue;

          const generatedAt = new Date(action.generated_at);
          const delayHours = settings.delay_hours || 24;
          const deadline = new Date(generatedAt.getTime() + (delayHours * 60 * 60 * 1000));
          const isOverdue = now > deadline;
          const contactData = Array.isArray(action.contacts) ? action.contacts[0] : action.contacts;
          // eslint-disable-next-line @typescript-eslint/no-explicit-any -- Supabase joined relation type not fully typed
          const contactName = contactData ? `${(contactData as any).first_name} ${(contactData as any).last_name}` : 'Contato';

          let message = '';
          let reminderId = '';
          let escalationIds: string[] | null = null;

          if (isOverdue && settings.escalation_enabled) {
            escalationIds = escalationRecipients(settings.escalation_role, user.id);
            reminderId = `nba-esc-${action.id}`;
            message = `Olá, esta é uma notificação de escalonamento.\n\nA ação "${action.action}" para o contato *${contactName}* está atrasada há mais de ${delayHours} horas.\n\nPor favor, verifique o status desta negociação.`;
          } else if (settings.reminder_enabled && (action.urgency === 'high' || now > new Date(generatedAt.getTime() + (delayHours/2 * 60 * 60 * 1000)))) {
            reminderId = `nba-rem-${action.id}`;
            message = `Olá ${user.first_name}, você tem uma ação prioritária pendente com *${contactName}*:\n\n👉 *${action.action}*\n\nUrgência: ${action.urgency}\n\nAcesse o CRM para concluir!`;
          } else {
            continue;
          }

          const notifiedChannels = notifiedMap.get(reminderId) ?? new Map<string, string>();
          const whatsappStatus = notifiedChannels.get('whatsapp');
          const notifiedWhatsApp = whatsappStatus !== undefined && whatsappStatus !== 'rejected';
          if (whatsappStatus === 'pending') {
            stats.notificationsPending++;
            continue;
          }
          if (notifiedWhatsApp && whatsappStatus !== 'sent') {
            stats.notificationsFailed++;
            continue;
          }

          // Escalonamento vai para o papel configurado; lembrete vai para o responsavel.
          // Quem desligou o WhatsApp ou esta em silencio fica de fora sem reservar o lembrete,
          // entao a proxima execucao tenta de novo.
          const candidatos = (escalationIds ?? [user.id]).filter((id) => phoneByUserId.get(id));
          const destinatarios = candidatos
            .filter((id) => decidirEntrega(preferencias.get(id), 'whatsapp', urgenciaValida(action.urgency), now).entregar)
            .map((id) => phoneByUserId.get(id)!)
            .filter((telefone, indice, lista) => lista.indexOf(telefone) === indice);
          if (!notifiedWhatsApp && candidatos.length > 0 && destinatarios.length === 0) stats.notificationsSilenced++;

          // Send WhatsApp
          if (!notifiedWhatsApp && destinatarios.length > 0) {
            try {
              let falhas = 0;
              for (const telefone of destinatarios) {
                try {
                  const delivery = await sendTrackedNotification(supabaseClient, {
                    reminder_id: reminderId, contact_id: action.contact_id, user_id: user.id, channel: 'whatsapp',
                  }, () => whatsappProvider.send(telefone, message));
                  if (delivery === 'sent') {
                    stats.notificationsSent++;
                  } else {
                    const { data: existing, error: existingError } = await supabaseClient.from('notification_logs')
                      .select('delivery_status').eq('reminder_id', reminderId).eq('channel', 'whatsapp')
                      .eq('user_id', user.id).maybeSingle();
                    if (existingError) throw existingError;
                    if (existing?.delivery_status === 'pending') stats.notificationsPending++;
                    else if (existing?.delivery_status !== 'sent') throw new Error('A entrega existente nao foi confirmada');
                  }
                } catch (erro) {
                  falhas++;
                  console.error(`WhatsApp error for ${user.id}:`, erro);
                }
              }
              if (falhas === destinatarios.length) throw new Error('Nenhum destinatario recebeu o lembrete');
            } catch (err) {
              stats.notificationsFailed++;
              console.error(`WhatsApp error for ${user.id}:`, err);
            }
          }
        }
      }
    }

    if (stats.notificationsFailed > 0) return jsonError('Não foi possível concluir as entregas. As reservas existentes impedem a repetição automática.', 502, req);
    if (stats.notificationsPending > 0) return new Response(JSON.stringify({ success: false, status: 'processing', stats }), {
      status: 202, headers: { ...cors, 'Content-Type': 'application/json' },
    });

    return jsonOk({ success: true, stats }, req);

  } catch (error: unknown) {
    console.error("smart-notify error:", error);
    return jsonError("Internal server error", 500, req);
  }
});