import { assert, assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';

type Scenario = 'ausente' | 'sem-id' | 'confirmado' | 'log-falha' | 'evento-falha' | 'avanco-vazio' | 'consulta-falha' | 'contato-alheio' | 'legado' | 'legado-retomado' | 'legado-sem-recibo' | 'confirmado-existente' | 'manual' | 'sequencia-pausada' | 'resposta' | 'bounce-espera' | 'bounce-apos' | 'progresso-nulo' | 'progresso-nulo-falha' | 'logs-paginados' | 'arquivado-apos-preload' | 'arquivado-antes-reserva' | 'reserva-ocupada' | 'reserva-resposta-perdida' | 'reserva-rejeitada-sem-reserva' | 'reserva-rejeitada-com-reserva' | 'provedor-incerto' | 'pediu-para-sair' | 'saida-sem-resposta';
interface Operation { table: string; method: string; body: Record<string, unknown>; query: URLSearchParams }

const owner = '11111111-1111-4111-8111-111111111111';
const enrollment = '22222222-2222-4222-8222-222222222222';
const sequence = '33333333-3333-4333-8333-333333333333';
const contact = '44444444-4444-4444-8444-444444444444';
const step = '55555555-5555-4555-8555-555555555555';

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), { status, headers: { 'content-type': 'application/json' } });
}

const pendingReservations: Partial<Record<Scenario, unknown[]>> = { 'reserva-rejeitada-com-reserva': [{ token: 'reserva-anterior' }] };

/**
 * Espelho do `next_action_at` no banco entre chamadas: o claim (EF-6) grava esse
 * valor com UPDATE condicional e o PostgREST so devolve linha quando o CAS casou.
 * Sem esse estado o retry do teste veria a linha ainda vencida.
 */
const state: { nextActionAt: string | null; claimActive: boolean } = { nextActionAt: null, claimActive: false };

// A reserva por contato existe enquanto o envio esta em andamento; nas rejeicoes
// conhecidas (42501) ela nunca chegou a ser gravada.
function mockReservationRead(scenario: Scenario): Response {
  if (scenario.startsWith('reserva-rejeitada-')) return json(pendingReservations[scenario] ?? []);
  return json([{ contact_id: contact }]);
}

function mockRead(table: string, scenario: Scenario, query: URLSearchParams): Response {
  if (table === 'sequence_email_reservations') return mockReservationRead(scenario);
  const currentStep = scenario.startsWith('progresso-nulo') ? null : 0;
  if (table === 'sequence_enrollments') return json([{
    id: enrollment, sequence_id: sequence, contact_id: contact, user_id: owner,
    status: 'active', current_step: scenario.startsWith('bounce-') ? 1 : currentStep, next_action_at: state.nextActionAt ?? '2020-01-01T00:00:00Z',
    enrolled_at: '2020-01-01T00:00:00Z', replied_at: null, last_step_executed_at: null,
    // 'legado' puro nao tem retry pendente: o recibo so existe quando ha retomada pendente.
    metadata: scenario.startsWith('legado') ? { retry_unconfirmed_email: {
      step_order: 1, receipt_id: '88888888-8888-4888-8888-888888888888',
    } } : {},
  }]);
  if (table === 'sequences') return json([{ id: sequence, user_id: owner, status: scenario === 'sequencia-pausada' ? 'paused' : 'active', pause_on_reply: true }]);
  if (table === 'sequence_steps') {
    if (scenario === 'consulta-falha') return json({ code: '42703', message: 'Coluna ausente' }, 400);
    const steps = [{
      id: step, sequence_id: sequence, step_order: 1,
      channel: scenario === 'manual' ? 'phone' : 'email', delay_days: 0, delay_hours: 0,
      subject: 'Olá {{first_name}}', message_template: 'Mensagem {{first_name}}',
      condition_type: scenario.startsWith('bounce-') ? 'if_not_opened' : 'always',
      condition_wait_hours: 24, branch_on_yes_step: 3, branch_on_no_step: 2,
    }];
    if (scenario.startsWith('bounce-')) steps.push(
      { ...steps[0], id: '66666666-6666-4666-8666-666666666666', step_order: 2, channel: 'phone' },
      { ...steps[0], id: '77777777-7777-4777-8777-777777777777', step_order: 3, channel: 'email' },
    );
    return json(steps);
  }
  if (table === 'sequence_events') {
    if (query.get('event_type') === 'eq.email_resumed') {
      assertEquals(query.get('user_id'), `eq.${owner}`);
      assertEquals(query.get('enrollment_id'), `eq.${enrollment}`);
      assertEquals(query.get('sequence_id'), `eq.${sequence}`);
      assertEquals(query.get('contact_id'), `eq.${contact}`);
      assertEquals(query.get('step_order'), 'eq.1');
      // So o cenario com recibo emitido devolve a linha; 'legado-sem-recibo' simula
      // evento ainda inexistente, entao a retomada tem de ser recusada.
      return json(scenario === 'legado-retomado' ? { id: '88888888-8888-4888-8888-888888888888' } : null);
    }
    return json(scenario === 'resposta' ? [{ enrollment_id: enrollment }] : []);
  }
  if (table === 'contacts') {
    if (scenario === 'arquivado-apos-preload' && query.get('id') === `eq.${contact}`) return json([]);
    return json([{ id: contact, user_id: scenario === 'contato-alheio' ? sequence : owner, first_name: 'Pessoa', last_name: 'Teste', email: 'teste@example.invalid' }]);
  }
  if (table === 'sequence_send_log' && scenario === 'logs-paginados') return json(query.get('offset') === '1000' ? [{
    enrollment_id: enrollment, step_order: 1, sent_at: '2020-01-01T00:00:00Z', opened_at: null, clicked_at: null, status: 'sent', message_id: 'provedor-123',
  }] : Array.from({ length: 1000 }, (_, index) => ({
    enrollment_id: enrollment, step_order: 100 + index, sent_at: '2019-01-01T00:00:00Z', opened_at: null, clicked_at: null, status: 'sent', message_id: `antigo-${index}`,
  })));
  if (table === 'sequence_send_log') return json(scenario.startsWith('legado') || ['confirmado-existente', 'bounce-espera', 'bounce-apos'].includes(scenario) ? [{
    enrollment_id: enrollment, step_order: 1, sent_at: scenario === 'bounce-espera' ? new Date().toISOString() : '2020-01-01T00:00:00Z',
    opened_at: null, clicked_at: null, status: scenario.startsWith('bounce-') ? 'bounced' : 'sent', message_id: scenario.startsWith('legado') ? null : 'provedor-123',
  }] : []);
  return json([]);
}

/**
 * EF-6: o processador reserva cada linha com um PATCH em `next_action_at` antes de
 * trabalhar (claimDueRows) e devolve depois. Esse PATCH e controle de concorrencia,
 * nao mudanca de estado de negocio -- so ele fica de fora das asserts abaixo.
 */
function isClaim(operation: Operation): boolean {
  const keys = Object.keys(operation.body ?? {});
  return operation.method === 'PATCH' && operation.table === 'sequence_enrollments' && keys.length === 1 && keys[0] === 'next_action_at';
}

function businessPatch(operation: Operation): boolean {
  return operation.method === 'PATCH' && !isClaim(operation);
}

async function withProcessor(scenario: Scenario, test: (call: (manual?: boolean, headers?: Record<string, string>) => Promise<Response>, operations: Operation[]) => Promise<void>) {
  const operations: Operation[] = [];
  let heldToken: string | null = null;
  // O claim (EF-6) grava next_action_at no banco; sem refletir isso a segunda
  // chamada veria a linha ainda vencida e reservaria de novo.
  state.nextActionAt = null;
  state.claimActive = false;
  const backend = Deno.serve({ hostname: '127.0.0.1', port: 0, onListen() {} }, async req => {
    const url = new URL(req.url);
    const table = url.pathname.split('/').pop()!;
    // Rate limit no banco (limiter.checkAsync -> RPC rate_limit_hit): e infra do
    // proprio Supabase. Nao entra em `operations`, que mede o que o processador
    // pediu ao banco -- senao toda contagem de chamadas ganha +1.
    if (url.pathname === '/rest/v1/rpc/rate_limit_hit') {
      return json([{ hits: 1, allowed: true, retry_after_seconds: 0 }]);
    }
    // Quem pediu para sair (migration 20270101210000): fora de `operations` pelo mesmo motivo do limite acima.
    if (url.pathname === '/rest/v1/rpc/contatos_bloqueados_para_envio') {
      assertEquals(await req.json(), { p_contact_ids: [contact], p_canal: 'email' });
      if (scenario === 'saida-sem-resposta') return json({ code: 'XX000', message: 'fora' }, 500);
      return json(scenario === 'pediu-para-sair' ? [{ contact_id: contact, motivo: 'saiu_deste_canal' }] : []);
    }
    const body = req.method === 'GET' ? {} : await req.json();
    operations.push({ table, method: req.method, body, query: url.searchParams });
    if (url.pathname === '/auth/v1/user') return json({ id: owner });
    if (url.pathname.startsWith('/functions/')) {
      if (scenario === 'ausente' || scenario === 'progresso-nulo-falha') return json({ code: 'NOT_FOUND', message: 'Função não encontrada' }, 404);
      if (scenario === 'provedor-incerto') return json({ error: 'Resposta perdida após a solicitação ao provedor' }, 500);
      return json(scenario === 'sem-id' ? { ok: true } : { ok: true, messageId: 'provedor-123' });
    }
    if (table === 'reserve_sequence_email_send') {
      if (scenario === 'arquivado-antes-reserva' || scenario.startsWith('reserva-rejeitada-')) return json({ code: '42501', message: 'Contato indisponível para envio' }, 403);
      if (heldToken || scenario === 'reserva-ocupada') return json(null);
      assertEquals(typeof body.p_token, 'string');
      heldToken = String(body.p_token);
      if (scenario === 'reserva-resposta-perdida') return json({ code: '503', message: 'Resposta perdida após a reserva' }, 503);
      return json({
        id: contact, user_id: owner, first_name: 'Pessoa', last_name: 'Silva',
        email: 'maria@example.test', token: heldToken,
      });
    }
    if (table === 'release_sequence_email_send') {
      assertEquals(body.p_token, heldToken);
      heldToken = null;
      return json(true);
    }
    if (table === 'complete_sequence_email_delivery') return atomicResponse(scenario);
    if (req.method === 'GET') return mockRead(table, scenario, url.searchParams);
    if (req.method === 'PATCH') {
      // claimDueRows (EF-6) pede return=representation e decide pelo CAS no banco:
      // resposta vazia = linha ja reservada por outro processador. Sem o Prefer,
      // o PATCH e update cego e o PostgREST devolve 204 sem corpo.
      if (req.headers.get('prefer')?.includes('return=representation')) {
        // Claim: o snapshot vem em next_action_at=eq.<valor>; devolver vazio equivale
        // a "outro processador ja reservou a linha". O release nao passa esse filtro.
        // 'avanco-vazio' simula o CAS de current_step falhando, nao o claim: com claim
        // falho nada mais acontece e os cenarios de retomada perdem o sentido.
        if (scenario === 'avanco-vazio' && url.searchParams.has('current_step')) return json([]);
        // releaseClaim manda so id + next_action_at e ignora o corpo; qualquer outro
        // filtro (current_step/pausa) e CAS e responde vazio quando falha.
        if (!url.searchParams.has('current_step') && !url.searchParams.has('status')) return json({ id: enrollment });
        state.claimActive = true;
        state.nextActionAt = String(body.next_action_at);
        return json([{ id: enrollment }]);
      }
      return json({ id: enrollment });
    }
    if ((scenario === 'log-falha' && table === 'sequence_send_log' && body.status === 'sent') || (scenario === 'evento-falha' && table === 'sequence_events')) return json({ code: 'XX000', message: 'Falha de gravação' }, 500);
    return json(null);
  });
  const process = new Deno.Command(Deno.execPath(), {
    args: ['run', '--no-lock', '--node-modules-dir=none', '--allow-net=127.0.0.1,0.0.0.0:8000', '--allow-env', new URL('../sequence-processor/index.ts', import.meta.url).pathname],
    clearEnv: true,
    env: { HOME: Deno.env.get('HOME')!, SUPABASE_URL: `http://127.0.0.1:${backend.addr.port}`, SUPABASE_SERVICE_ROLE_KEY: 'service-teste', SUPABASE_ANON_KEY: 'anon-teste', CRON_SECRET: 'cron-teste' },
    stdout: 'null', stderr: 'inherit',
  }).spawn();
  try {
    let ready = false;
    for (let i = 0; i < 100; i++) {
      try {
        const response = await fetch('http://127.0.0.1:8000', { method: 'OPTIONS', signal: AbortSignal.timeout(1_000) });
        await response.arrayBuffer();
        ready = true;
        break;
      } catch { await new Promise(resolve => setTimeout(resolve, 30)); }
    }
    assert(ready, 'O processador deve iniciar');
    await test((manual = false, headers) => fetch('http://127.0.0.1:8000', {
      method: 'POST', headers: headers ?? (manual ? { authorization: 'Bearer usuario-teste' } : { 'x-cron-secret': 'cron-teste' }),
      signal: AbortSignal.timeout(10_000),
    }), operations);
    assert(!operations.some(operation => operation.table === 'increment'), 'Nenhum RPC inexistente deve ser chamado');
  } finally {
    try { process.kill('SIGTERM'); } catch { /* O processo pode ter terminado durante a inicialização. */ }
    await process.status;
    await backend.shutdown();
  }
}

for (const scenario of ['legado-retomado', 'legado-sem-recibo'] as const) {
  Deno.test(`Sequências: ${scenario} valida o recibo antes de consumir a retomada`, () => withProcessor(scenario, async (call, operations) => {
    const result = await (await call()).json();
    const resumed = scenario === 'legado-retomado';
    assertEquals(result.stats.sent, resumed ? 1 : 0);
    assertEquals(result.stats.advanced, resumed ? 1 : 0);
    assertEquals(result.stats.paused, resumed ? 0 : 1);
    const delivery = operations.find(operation => operation.table === 'send-transactional-email');
    assertEquals(!!delivery, resumed);
    if (delivery) assertEquals(delivery.body.idempotencyKey, `seq-${enrollment}-step-1`);
    assertEquals(operations.some(operation => operation.table === 'complete_sequence_email_delivery'), resumed);
  }));
}

function atomicResponse(scenario: Scenario): Response {
  const failed = scenario === 'log-falha' || scenario === 'evento-falha';
  // 'avanco-vazio' simula o CAS de current_step falhando na pausa, nao a RPC:
  // a confirmacao em si grava e devolve o id da inscricao.
  // 'avanco-vazio' simula o CAS da RPC nao gravando (devolve null): o e-mail saiu,
  // entao a inscricao tem de ser pausada para revisao.
  return new Response(JSON.stringify(failed ? { code: 'XX000', message: 'Transacao rejeitada' } : scenario === 'avanco-vazio' ? null : enrollment), {
    status: failed ? 500 : 200, headers: { 'content-type': 'application/json' },
  });
}

for (const scenario of ['sem-id', 'provedor-incerto', 'log-falha', 'evento-falha', 'avanco-vazio'] as const) {
  Deno.test(`Sequências: ${scenario} mantém a reserva e impede uma segunda chamada ao provedor`, () => withProcessor(scenario, async (call, operations) => {
    const first = await (await call()).json();
    assertEquals(first.stats.advanced, 0);
    const retry = await (await call()).json();
    assertEquals(retry.stats.sent, 0);
    assertEquals(retry.stats.advanced, 0);
    assertEquals(operations.filter(operation => operation.table === 'send-transactional-email').length, 1);
    assert(!operations.some(operation => operation.table === 'release_sequence_email_send'));
  }));
}

Deno.test('Sequências: reserva ocupada não envia nem pausa o trabalho de outro processador', () => withProcessor('reserva-ocupada', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.paused, 0);
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || businessPatch(operation)));
}));

Deno.test('Sequências: resposta perdida após a reserva não oferece retomada nem repete envio', () => withProcessor('reserva-resposta-perdida', async (call, operations) => {
  const first = await (await call()).json();
  assertEquals(first.stats.errors, 1);
  assertEquals(first.stats.paused, 0);
  const retry = await (await call()).json();
  assertEquals(retry.stats.sent, 0);
  assertEquals(retry.stats.paused, 0);
  assertEquals(operations.filter(operation => operation.table === 'reserve_sequence_email_send').length, 2);
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || operation.table === 'release_sequence_email_send' || businessPatch(operation)));
}));

Deno.test('Sequências: rejeição confirmada sem reserva pausa e registra falha', () => withProcessor('reserva-rejeitada-sem-reserva', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.paused, 1);
  assert(operations.some(operation => operation.table === 'sequence_send_log' && operation.body.status === 'failed'));
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || operation.table === 'release_sequence_email_send'));
}));

Deno.test('Sequências: quem pediu para sair não recebe, e a pausa diz o motivo', () => withProcessor('pediu-para-sair', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals([result.stats.sent, result.stats.paused], [0, 1]);
  assertEquals(operations.find(businessPatch)?.body.paused_reason, 'O contato pediu para não receber mensagens por e-mail');
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || operation.table === 'reserve_sequence_email_send'));
}));

Deno.test('Sequências: sem saber quem pode receber, não envia', () => withProcessor('saida-sem-resposta', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals([result.stats.sent, result.stats.advanced], [0, 0]);
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || operation.table === 'reserve_sequence_email_send'));
}));

Deno.test('Sequências: rejeição confirmada com reserva concorrente não pausa', () => withProcessor('reserva-rejeitada-com-reserva', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.paused, 0);
  assert(!operations.some(operation => businessPatch(operation) || operation.table === 'send-transactional-email' || operation.table === 'release_sequence_email_send'));
}));

Deno.test('Sequências: arquivamento entre consulta e reserva impede a chamada externa', () => withProcessor('arquivado-antes-reserva', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.advanced, 0);
  assert(!operations.some(operation => operation.table === 'send-transactional-email'));
}));

Deno.test('Sequências: função comprovadamente ausente libera a reserva sem registrar envio', () => withProcessor('ausente', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.advanced, 0);
  assertEquals(operations.filter(operation => operation.table === 'release_sequence_email_send').length, 1);
  assert(!operations.some(operation => operation.table === 'complete_sequence_email_delivery'));
}));

for (const scenario of ['ausente', 'sem-id', 'contato-alheio', 'legado'] as const) {
  Deno.test(`Sequências: ${scenario} não confirma envio nem avança`, () => withProcessor(scenario, async (call, operations) => {
    const response = await call();
    assertEquals(response.status, 200);
    const result = await response.json();
    assertEquals(result.ok, false);
    assertEquals(result.stats.sent, 0);
    assertEquals(result.stats.advanced, 0);
    assertEquals(result.stats.paused, 1);
    assert(!operations.some(operation => operation.body.status === 'sent' || operation.body.current_step === 1));
    if (['contato-alheio', 'legado'].includes(scenario)) assert(!operations.some(operation => operation.table === 'send-transactional-email'));
  }));
}

Deno.test('Sequências: confirmação precede log, evento e avanço canônico', () => withProcessor('confirmado', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.sent, 1);
  assertEquals(result.stats.advanced, 1);
  assertEquals(result.stats.completed, 1);
  const writes = operations.filter(operation => operation.method !== 'GET' && !isClaim(operation));
  assertEquals(writes.map(operation => operation.table), [
    'reserve_sequence_email_send', 'send-transactional-email', 'attribution_touchpoints',
    'complete_sequence_email_delivery', 'release_sequence_email_send',
  ]);
  assertEquals(writes[3].body.p_message_id, 'provedor-123');
  assertEquals(writes[3].body.p_current_step, 0);
  assertEquals(writes[3].body.p_user_id, owner);
  assertEquals(writes[3].body.p_step_id, step);
  assertEquals(writes[3].body.p_next_action_at, null);
  assertEquals(writes[3].body.p_subject, 'Olá Pessoa');
  assertEquals(writes[1].body.idempotencyKey, `seq-${enrollment}-step-1`);
  assertEquals(writes[4].body.p_token, writes[0].body.p_token);
}));

Deno.test('Sequências: progresso nulo usa a primeira etapa após normalização', () => withProcessor('progresso-nulo', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 1);
  assertEquals(result.stats.advanced, 1);
  assertEquals(operations.find(operation => operation.table === 'complete_sequence_email_delivery')?.body.p_current_step, 0);
}));

Deno.test('Sequências: confirmação após 1.000 logs evita novo envio', () => withProcessor('logs-paginados', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.advanced, 1);
  assert(!operations.some(operation => operation.table === 'send-transactional-email'));
  assertEquals(operations.filter(operation => operation.table === 'sequence_send_log' && operation.method === 'GET').map(operation => operation.query.get('offset')), ['0', '1000']);
}));

Deno.test('Sequências: falha com progresso nulo pausa sem repetir o envio', () => withProcessor('progresso-nulo-falha', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.paused, 1);
  assertEquals(operations.find(operation => operation.table === 'sequence_enrollments' && businessPatch(operation))?.query.get('current_step'), 'is.null');
  assert(!operations.some(operation => operation.table === 'complete_sequence_email_delivery'));
}));

for (const scenario of ['log-falha', 'evento-falha', 'avanco-vazio'] as const) {
  Deno.test(`Sequências: ${scenario} não confirma avanço`, () => withProcessor(scenario, async (call, operations) => {
    const result = await (await call()).json();
    assertEquals(result.ok, false);
    assertEquals(result.stats.sent, 1);
    assertEquals(result.stats.advanced, 0);
    assert(!operations.some(operation => operation.body.status === 'failed'), 'Aceite conhecido do provedor deve ser preservado');
    // Em todos os tres o e-mail saiu e a inscricao ficou pausada para revisao:
    // 'avanco-vazio' e o CAS de current_step falhando, nao o claim.
    assertEquals(result.stats.paused, 1);
    assert(!operations.some(operation => operation.body.current_step === 1));
  }));
}

Deno.test('Sequências: consulta inválida retorna erro em vez de concluir inscrição', () => withProcessor('consulta-falha', async call => {
  const response = await call();
  assertEquals(response.status, 500);
  assertEquals((await response.json()).ok, false);
}));

Deno.test('Sequências: envio já confirmado não é repetido', () => withProcessor('confirmado-existente', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.advanced, 1);
  assert(!operations.some(operation => operation.table === 'send-transactional-email' || (operation.method === 'POST' && operation.table === 'sequence_send_log')));
  assertEquals(operations.find(operation => operation.table === 'complete_sequence_email_delivery')?.body.p_message_id, 'provedor-123');
}));

Deno.test('Sequências: sequência pausada não consome o limite do lote', () => withProcessor('sequencia-pausada', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  const query = operations.find(operation => operation.table === 'sequence_enrollments')?.query;
  assertEquals(query?.get('sequences.status'), 'eq.active');
  assertEquals(query?.get('select'), '*,sequences!inner(status)');
  assertEquals(query?.get('limit'), '100');
}));

Deno.test('Sequências: devolução confirmada aguarda prazo sem tentar enviar', () => withProcessor('bounce-espera', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.sent, 0);
  const wait = operations.find(operation => operation.table === 'sequence_enrollments' && businessPatch(operation));
  assert(wait && new Date(wait.body.next_action_at as string).getTime() > Date.now() + 23 * 3600_000);
  assert(!operations.some(operation => operation.table === 'send-transactional-email'));
}));

Deno.test('Sequências: devolução confirmada segue o ramo não aberto após prazo', () => withProcessor('bounce-apos', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  const delivered = operations.find(operation => operation.table === 'complete_sequence_email_delivery');
  assertEquals(delivered?.body.p_step_id, '77777777-7777-4777-8777-777777777777');
  assertEquals(delivered?.body.p_current_step, 1);
}));

Deno.test('Sequências: canal manual sem execução confirmada fica pausado', () => withProcessor('manual', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.errors, 0);
  assertEquals(result.stats.paused, 1);
  assertEquals(result.stats.advanced, 0);
  assert(!operations.some(operation => operation.body.event_type === 'sent' || operation.body.current_step === 1));
  const pause = operations.find(operation => operation.table === 'sequence_enrollments' && businessPatch(operation));
  assertEquals(pause?.body.metadata, {
    pending_manual_step: { step_id: step, step_order: 1, channel: 'phone' },
  });
}));

Deno.test('Sequências: sequência pausada não envia nem muda inscrições', () => withProcessor('sequencia-pausada', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.sent, 0);
  assert(!operations.some(operation => operation.method !== 'GET' && !isClaim(operation)));
}));

Deno.test('Sequências: resposta pausa com UPDATE condicional, sem upsert incompleto', () => withProcessor('resposta', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.ok, true);
  assertEquals(result.stats.paused, 1);
  assertEquals(operations.filter(operation => operation.table === 'sequence_enrollments' && operation.method !== 'GET' && !isClaim(operation)).map(operation => operation.method), ['PATCH']);
}));

Deno.test('Sequências: chamada manual usa somente o usuário autenticado', () => withProcessor('ausente', async (call, operations) => {
  const response = await call(true);
  assertEquals(response.status, 200);
  await response.arrayBuffer();
  assertEquals(operations.find(operation => operation.table === 'sequence_enrollments')?.query.get('user_id'), `eq.${owner}`);
}));

Deno.test('Sequências: cron inválido e serviço sem cron são recusados', () => withProcessor('confirmado', async (call, operations) => {
  const attempts: Array<Record<string, string>> = [{ 'x-cron-secret': 'invalido' }, { authorization: 'Bearer service-teste' }];
  for (const headers of attempts) {
    const response = await call(false, headers);
    assertEquals(response.status, 401);
    await response.arrayBuffer();
  }
  assertEquals(operations.length, 0);
}));

Deno.test('Sequências: arquivamento após preload bloqueia o disparo e pausa a inscrição', () => withProcessor('arquivado-apos-preload', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 0);
  assertEquals(result.stats.advanced, 0);
  assertEquals(result.stats.paused, 1);
  assert(!operations.some(operation => operation.table === 'send-transactional-email'));
  const revalidation = operations.find(operation => operation.table === 'contacts' && operation.query.get('id') === `eq.${contact}`);
  assertEquals(revalidation?.query.get('user_id'), `eq.${owner}`);
  assertEquals(revalidation?.query.get('deleted_at'), 'is.null');
}));

// MARK-063: a entrega confirmada pelo provedor precisa entrar na atribuicao como
// ponto de contato da sequencia, uma vez so e depois de a reserva existir.
Deno.test('Sequências: e-mail confirmado grava o touchpoint da sequência para o contato reservado', () => withProcessor('confirmado', async (call, operations) => {
  const result = await (await call()).json();
  assertEquals(result.stats.sent, 1);
  const touchpoints = operations.filter(operation => operation.table === 'attribution_touchpoints' && operation.method === 'POST');
  assertEquals(touchpoints.length, 1);
  const body = touchpoints[0].body as { user_id: string; contact_id: string; touchpoint_type: string; metadata: Record<string, unknown> };
  assertEquals(body.user_id, owner);
  assertEquals(body.contact_id, contact);
  assertEquals(body.touchpoint_type, 'sequence');
  assertEquals(body.metadata.enrollment_id, enrollment);
  assertEquals(body.metadata.step_order, 1);
  // O registro acontece antes da confirmacao atomica do envio.
  const touchpointIndex = operations.indexOf(touchpoints[0]);
  const confirmationIndex = operations.findIndex(operation => operation.table === 'complete_sequence_email_delivery');
  assert(touchpointIndex >= 0 && confirmationIndex > touchpointIndex, 'O touchpoint deve ser gravado antes do avanco');
}));
