import { assertEquals, assert } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { withHandler } from "../_shared/edge-test-harness.ts";
import {
  agruparAvisos,
  calculateHealthScore,
  contactDisplayName,
  decideAlertType,
  summarizeInteractions,
  type ContactRow,
} from "./health.ts";

const DIA = 24 * 60 * 60 * 1000;
const AGORA = Date.parse("2026-12-06T12:00:00Z");
const base: ContactRow = {
  id: "c1", user_id: "u1", first_name: "Ana", last_name: "Souza", full_name: "Ana Souza",
  relationship_score: 33, sentiment: "neutral",
};
const limites = { notify_on_critical: true, notify_on_warning: true, critical_threshold: 30, warning_threshold: 50 };

Deno.test("nome do contato nunca vira 'null' no título", () => {
  assertEquals(contactDisplayName({ first_name: "Sem nome", last_name: null, full_name: null }), "Contato sem nome");
  assertEquals(contactDisplayName({ first_name: "Sem nome", last_name: null, full_name: "Sem nome" }), "Contato sem nome");
  assertEquals(contactDisplayName({ first_name: "Ana", last_name: null, full_name: null }), "Ana");
  assertEquals(contactDisplayName({ first_name: "Ana", last_name: "null", full_name: "" }), "Ana");
  assertEquals(contactDisplayName({ first_name: null, last_name: null, full_name: "  Ana Souza " }), "Ana Souza");
  assertEquals(contactDisplayName({ first_name: null, last_name: null, full_name: null }), "Contato sem nome");
});

Deno.test("contato sem nenhuma interação não gera score (sem alerta)", () => {
  assertEquals(calculateHealthScore(base, undefined, AGORA), null);
});

Deno.test("severidade sai do histórico real: recente = saudável, antigo = crítico", () => {
  const rows = [
    { contact_id: "c1", created_at: new Date(AGORA - 2 * DIA).toISOString() },
    { contact_id: "c1", created_at: new Date(AGORA - 5 * DIA).toISOString() },
    { contact_id: "c1", created_at: new Date(AGORA - 9 * DIA).toISOString() },
    { contact_id: "c2", created_at: new Date(AGORA - 300 * DIA).toISOString() },
    { contact_id: null, created_at: new Date(AGORA).toISOString() },
  ];
  const stats = summarizeInteractions(rows, AGORA);
  assertEquals(stats.get("c1"), { lastAt: AGORA - 2 * DIA, count30d: 3 });
  assertEquals(stats.get("c2")?.count30d, 0);

  const ativo = calculateHealthScore(base, stats.get("c1"), AGORA)!;
  assertEquals(ativo.factors.lastInteractionDays, 2);
  assertEquals(ativo.status, "healthy");
  assertEquals(decideAlertType(ativo.score, limites), null);

  const parado = calculateHealthScore({ ...base, id: "c2" }, stats.get("c2"), AGORA)!;
  assertEquals(parado.factors.lastInteractionDays, 300);
  assertEquals(parado.status, "critical");
  assertEquals(decideAlertType(parado.score, limites), "critical");
});

Deno.test("faixa de atenção só alerta quando o usuário liga notify_on_warning", () => {
  assertEquals(decideAlertType(45, limites), "warning");
  assertEquals(decideAlertType(45, { ...limites, notify_on_warning: false }), null);
  assertEquals(decideAlertType(20, { ...limites, notify_on_critical: false }), null);
  assertEquals(decideAlertType(60, limites), null);
});

Deno.test("muitos alertas do mesmo usuário viram 1 aviso-resumo", () => {
  const avisos = Array.from({ length: 7 }, (_, i) => ({ alertKey: `k${i}`, title: "t", body: "b", contactId: `c${i}`, contactName: "n" }));
  assertEquals(agruparAvisos(avisos.slice(0, 5), "u1", 5).length, 5);
  const resumo = agruparAvisos(avisos, "u1", 5);
  assertEquals(resumo.length, 1);
  assertEquals(resumo[0].title, "⚠️ 7 clientes com saúde em alerta");
  assertEquals(resumo[0].contactId, undefined);
});

const usuario = '11111111-1111-4111-8111-111111111111';
const contato = '22222222-2222-4222-8222-222222222222';

interface Alerta { id: string; user_id: string; contact_id: string; alert_type: string; dismissed: boolean; notified_via: string[] }

/**
 * VEND-079: o alerta de saude precisa de canal de notificacao real. Antes, `health_alerts` era
 * gravado com `notified_via` vazio e nenhuma notificacao chegava ao sino (tabela `notifications`),
 * entao nao havia prova de que o cliente tinha sido avisado.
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
    // O sino aponta para a ficha do contato, que e onde o alerta de saude e resolvido.
    assertEquals(notificacoes[0].action_url, `/contatos/${contato}`);
    assertEquals(notificacoes[0].entity_type, 'contact');
    assertEquals(notificacoes[0].entity_id, contato);
    assert(!('metadata' in notificacoes[0]), 'o vinculo usa entity_*, nao metadata');

    // notified_via passa a registrar o canal que entregou de verdade.
    assert(marcacoes.length >= 1, 'nenhuma marcacao de canal gravada');
    assertEquals((marcacoes[0].corpo as { notified_via: string[] }).notified_via, ['in_app']);
    assertEquals(alertas[0].notified_via, ['in_app']);
  }, false, (base) => ({
    EXTERNAL_SUPABASE_URL: base,
    EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
  }));
});
