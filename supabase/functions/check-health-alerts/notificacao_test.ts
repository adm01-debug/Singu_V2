import { assertEquals, assert } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { withHandler } from '../_shared/edge-test-harness.ts';

const usuario = '11111111-1111-4111-8111-111111111111';
const contato = '22222222-2222-4222-8222-222222222222';

interface Alerta { id: string; user_id: string; contact_id: string; alert_type: string; dismissed: boolean; notified_via: string[] }

/**
 * VEND-079: o alerta de saude precisa de canal de notificacao real. Antes, `health_alerts` era
 * gravado com `notified_via` vazio e os canais dependiam de push/e-mail configurados — sem prova de
 * entrega e sem nenhum canal que funcione so com o app aberto. O sino (NotificationCenter) ja le
 * `health_alerts`; `notifications` alimenta a Central de notificacoes, que tem leitura e historico.
 */
Deno.test('cria alerta, avisa no sino e registra o canal in_app em notified_via', async () => {
  const notificacoes: Record<string, unknown>[] = [];
  const alertas: Alerta[] = [];
  const marcacoes: Record<string, unknown>[] = [];

  await withHandler('check-health-alerts', async (req) => {
    const path = new URL(req.url).pathname;
    if (path === '/rest/v1/health_alert_settings') {
      return Response.json([{ user_id: usuario, email_notifications: false, push_notifications: false,
        critical_threshold: 80, warning_threshold: 95, notify_on_critical: true, notify_on_warning: false,
        email_address: null }]);
    }
    if (path === '/rest/v1/contacts') {
      return Response.json([{ id: contato, user_id: usuario, first_name: 'Ana', last_name: 'Souza',
        full_name: 'Ana Souza', relationship_score: 10, sentiment: 'negative' }]);
    }
    if (path === '/rest/v1/interactions') {
      // calculateHealthScore devolve null sem interacao: o contato precisa ter historico.
      return Response.json([{ contact_id: contato, user_id: usuario,
        created_at: new Date(Date.now() - 90 * 24 * 3600 * 1000).toISOString() }]);
    }
    if (path === '/rest/v1/health_alerts') {
      if (req.method === 'GET') return Response.json(alertas.map(a => ({
        id: a.id, user_id: a.user_id, contact_id: a.contact_id, alert_type: a.alert_type,
        dismissed: a.dismissed, notified_via: a.notified_via,
      })));
      if (req.method === 'POST') {
        const corpo = await req.json();
        for (const row of Array.isArray(corpo) ? corpo : [corpo]) {
          alertas.push({ id: `alerta-${alertas.length + 1}`, ...row, dismissed: false });
        }
        return Response.json([], { status: 201 });
      }
      if (req.method === 'PATCH') {
        const corpo = await req.json() as { notified_via?: string[] };
        const url = new URL(req.url);
        const id = (url.searchParams.get('id') ?? '').replace('eq.', '');
        marcacoes.push({ id, corpo });
        const alvo = alertas.find(a => a.id === id);
        if (alvo && corpo.notified_via) alvo.notified_via = corpo.notified_via;
        return new Response(null, { status: 204 });
      }
    }
    if (path === '/rest/v1/notifications' && req.method === 'POST') {
      const corpo = await req.json();
      notificacoes.push(...(Array.isArray(corpo) ? corpo : [corpo]));
      return Response.json([], { status: 201 });
    }
    if (path.includes('/auth/v1/admin/users')) return Response.json({ user: { id: usuario } });
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { 'x-cron-secret': 'cron-teste' });
    assertEquals(res.status, 200, await res.clone().text());

    // O canal dentro do sistema e sempre tentado: nao depende de push/e-mail configurados.
    assertEquals(notificacoes.length, 1);
    assertEquals(notificacoes[0].type, 'health_alert');
    assertEquals(notificacoes[0].user_id, usuario);
    // Central de notificacoes monta o link por entity_type/entity_id (linkInternoSeguro): a ficha do contato.
    assertEquals(notificacoes[0].entity_type, 'contact');
    assertEquals(notificacoes[0].entity_id, contato);
    assertEquals(notificacoes[0].action_url, `/contatos/${contato}`);
    assert(!('metadata' in notificacoes[0]), 'metadata existe na tabela mas fica de fora de proposito');

    // notified_via passa a registrar o canal que entregou de verdade.
    assert(marcacoes.length >= 1, 'nenhuma marcacao de canal gravada');
    assertEquals((marcacoes[0].corpo as { notified_via: string[] }).notified_via, ['in_app']);
    assertEquals(alertas[0].notified_via, ['in_app']);
  }, false, (base) => ({
    EXTERNAL_SUPABASE_URL: base,
    EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
  }));
});

/**
 * A3-009: a tela nunca gravou `email_address` (a coluna não existe no formulário), então a
 * configuração nasce com o e-mail ligado e sem endereço. Em produção eram 23 configurações assim
 * e nenhuma com endereço, ou seja, o canal de e-mail nunca disparava. O endereço de quem não
 * digitou um próprio é o do perfil.
 */
Deno.test('e-mail do alerta sai pelo endereço do perfil quando a configuração não tem endereço', async () => {
  let corpo: { details?: { emailFailures?: string[] } } = {};
  await withHandler('check-health-alerts', async (req) => {
    const path = new URL(req.url).pathname;
    if (path === '/rest/v1/health_alert_settings') {
      return Response.json([{ user_id: usuario, email_notifications: true, push_notifications: false,
        critical_threshold: 80, warning_threshold: 95, notify_on_critical: true, notify_on_warning: false,
        email_address: null }]);
    }
    if (path === '/rest/v1/profiles') return Response.json([{ id: usuario, email: 'dono@perfil.invalid' }]);
    if (path === '/rest/v1/contacts') {
      return Response.json([{ id: contato, user_id: usuario, first_name: 'Ana', last_name: 'Souza',
        full_name: 'Ana Souza', relationship_score: 10, sentiment: 'negative' }]);
    }
    if (path === '/rest/v1/interactions') {
      return Response.json([{ contact_id: contato, user_id: usuario,
        created_at: new Date(Date.now() - 90 * 24 * 3600 * 1000).toISOString() }]);
    }
    if (path === '/rest/v1/health_alerts') {
      if (req.method === 'GET') return Response.json([]);
      return Response.json([], { status: 201 });
    }
    if (path === '/rest/v1/notifications') return Response.json([], { status: 201 });
    if (path.includes('/auth/v1/admin/users')) return Response.json({ user: { id: usuario } });
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { 'x-cron-secret': 'cron-teste' });
    assert(res.ok || res.status === 200, `status ${res.status}`);
    corpo = await res.clone().json();
  }, false, (base) => ({
    EXTERNAL_SUPABASE_URL: base,
    EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
  }));

  // Sem a chave do provedor no processo isolado, o envio não é confirmado e entra em
  // emailFailures — mas só entra quando o endereço existiu. Antes da correção, sem
  // email_address não havia nem tentativa: emailFailures ficava vazio.
  const falhas = corpo.details?.emailFailures ?? [];
  // Sem RESEND_API_KEY no processo isolado o provedor não confirma: a tentativa aparece em
  // emailFailures com o endereço do perfil resolvido antes do envio.
  assert(falhas.some(f => f.includes('RESEND_API_KEY')),
    `o canal de e-mail nem foi tentado: ${JSON.stringify(corpo)}`);
});

/** Roda um alerta critico com as preferencias dadas e devolve o que foi ao sino e ao e-mail. */
async function rodarComPreferencias(canais: string[], urgenciaMinimaEmail: string) {
  const notificacoes: unknown[] = [];
  let corpo: { details?: { emailFailures?: string[] } } = {};
  await withHandler('check-health-alerts', async (req) => {
    const path = new URL(req.url).pathname;
    if (path === '/rest/v1/health_alert_settings') {
      return Response.json([{ user_id: usuario, email_notifications: true, push_notifications: false,
        critical_threshold: 80, warning_threshold: 95, notify_on_critical: true, notify_on_warning: false,
        email_address: 'dono@exemplo.invalid' }]);
    }
    if (path === '/rest/v1/notification_preferences') {
      return Response.json([{ user_id: usuario, enabled_channels: canais, min_urgency_push: 'critical',
        min_urgency_email: urgenciaMinimaEmail, quiet_hours_start: 22, quiet_hours_end: 8, weekend_silence: false }]);
    }
    if (path === '/rest/v1/contacts') {
      return Response.json([{ id: contato, user_id: usuario, first_name: 'Ana', last_name: 'Souza',
        full_name: 'Ana Souza', relationship_score: 10, sentiment: 'negative' }]);
    }
    if (path === '/rest/v1/interactions') {
      return Response.json([{ contact_id: contato, user_id: usuario,
        created_at: new Date(Date.now() - 90 * 24 * 3600 * 1000).toISOString() }]);
    }
    if (path === '/rest/v1/health_alerts') {
      if (req.method === 'GET') return Response.json([]);
      return Response.json([], { status: 201 });
    }
    if (path === '/rest/v1/notifications') {
      notificacoes.push(await req.json());
      return Response.json([], { status: 201 });
    }
    if (path.includes('/auth/v1/admin/users')) return Response.json({ user: { id: usuario } });
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { 'x-cron-secret': 'cron-teste' });
    assertEquals(res.status, 200);
    corpo = await res.json();
  });

  // Sem RESEND_API_KEY qualquer tentativa de envio aparece em emailFailures.
  return { sino: notificacoes.length, tentativasDeEmail: corpo.details?.emailFailures?.length };
}

/** Canal desligado na tela: o alerta fica no sino e nao tenta o provedor. */
Deno.test('e-mail do alerta não sai quando o canal está desligado nas preferências', async () => {
  assertEquals(await rodarComPreferencias(['in_app'], 'low'), { sino: 1, tentativasDeEmail: 0 });
});

Deno.test('e-mail de alerta crítico sai mesmo com urgência mínima crítica', async () => {
  assertEquals(await rodarComPreferencias(['email'], 'critical'), { sino: 1, tentativasDeEmail: 1 });
});

/** A resposta traz nomes de clientes: quem chama logado só pode processar a própria conta. */
Deno.test('chamada de usuário processa só a própria conta; o cron processa todas', async () => {
  const filtros: Array<string | null> = [];

  await withHandler('check-health-alerts', (req) => {
    const url = new URL(req.url);
    if (url.pathname === '/rest/v1/health_alert_settings') {
      filtros.push(url.searchParams.get('user_id'));
      return Response.json([]);
    }
    return Response.json([]);
  }, async (submit) => {
    const doUsuario = await submit({}, { Authorization: 'Bearer token-teste' });
    assertEquals(doUsuario.status, 200, await doUsuario.clone().text());
    const doCron = await submit({}, { 'x-cron-secret': 'cron-teste' });
    assertEquals(doCron.status, 200, await doCron.clone().text());

    assertEquals(filtros, [`eq.${usuario}`, null]);
  });
});
