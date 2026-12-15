import { assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { recordTelemetry, severityOf, telemetryRow } from './telemetry.ts';
import { withHandler } from '../_shared/edge-test-harness.ts';

/** A gravação é aguardada antes da resposta, mas o canal até o backend falso pode atrasar: espera curta evita flake. */
async function esperarAte(condicao: () => boolean, rotulo: string, limiteMs = 3000): Promise<void> {
  const inicio = performance.now();
  while (!condicao()) {
    if (performance.now() - inicio > limiteMs) throw new Error(`tempo esgotado esperando ${rotulo}`);
    await new Promise(resolve => setTimeout(resolve, 25));
  }
}

Deno.test('severity acompanha o limite dos SLOs do RUNBOOK', () => {
  assertEquals(severityOf(0, 200), 'normal');
  assertEquals(severityOf(1999, 200), 'normal');
  assertEquals(severityOf(2000, 200), 'slow');
  assertEquals(severityOf(5000, 200), 'very_slow');
  assertEquals(severityOf(10, 502), 'error');
  assertEquals(severityOf(10, 500), 'error');
  // 409 é conflito esperado de edição concorrente: o SLO de 409 conta por error_message, não por severity.
  assertEquals(severityOf(10, 409), 'normal');
});

Deno.test('linha usa as colunas reais de query_telemetry', () => {
  const linha = telemetryRow({ operation: 'select', table: 'contacts', durationMs: 1200, userId: 'u1', status: 200, recordCount: 3 });
  assertEquals(Object.keys(linha).sort(), [
    'duration_ms', 'error_message', 'operation', 'record_count', 'rpc_name', 'severity', 'table_name',
  ]);
  // Não gravar user_id evita que a telemetria agregada vire lista de quem usa o quê (RLS por user_id).
  assertEquals('user_id' in linha, false);
  assertEquals(linha.duration_ms, 1200);
  assertEquals(linha.severity, 'normal');
  assertEquals(linha.record_count, 3);
  assertEquals(linha.rpc_name, null);
  assertEquals(linha.error_message, null);
});

Deno.test('falha ao gravar telemetria não derruba a resposta', async () => {
  const inseridos: unknown[] = [];
  const quebrado = { from: () => ({ insert: (row: unknown) => { inseridos.push(row); return Promise.reject(new Error('sem rede')); } }) };
  await recordTelemetry(quebrado, { operation: 'select', table: 'contacts', durationMs: 5, userId: 'u1', status: 200 });
  assertEquals(inseridos.length, 1);
});

Deno.test('grava a linha quando o banco aceita', async () => {
  const inseridos: Record<string, unknown>[] = [];
  const ok = { from: (tabela: string) => ({ insert: (row: unknown) => { inseridos.push({ tabela, ...(row as object) }); return Promise.resolve({ error: null }); } }) };
  await recordTelemetry(ok, { operation: 'update_with_version', table: 'contacts', durationMs: 42, userId: 'u1', status: 200 });
  assertEquals(inseridos.length, 1);
  assertEquals(inseridos[0].tabela, 'query_telemetry');
  assertEquals(inseridos[0].operation, 'update_with_version');
});

Deno.test('handler grava telemetria de leitura e não derruba a resposta se a gravação falhar', async () => {
  const gravadas: Record<string, unknown>[] = [];
  let insertFalha = false;
  await withHandler('external-data', async (req) => {
    const url = new URL(req.url);
    if (req.method === 'POST' && url.pathname.endsWith('/query_telemetry')) {
      const corpo = await req.json();
      gravadas.push(...(Array.isArray(corpo) ? corpo : [corpo]));
      return insertFalha ? new Response('indisponivel', { status: 503 }) : Response.json([], { status: 201 });
    }
    if (req.method === 'GET') return Response.json([{ id: 'contato-1' }]);
    return Response.json([]);
  }, async (submit) => {
    const ok = await submit({ operation: 'select', table: 'contacts' }, { Authorization: 'Bearer usuario-teste' });
    assertEquals(ok.status, 200);
    await ok.body?.cancel();
    await esperarAte(() => gravadas.length === 1, 'primeira telemetria');
    assertEquals(gravadas[0].operation, 'select');
    assertEquals(gravadas[0].table_name, 'contacts');
    assertEquals(gravadas[0].severity, 'normal');
    assertEquals(gravadas[0].record_count, 1);

    insertFalha = true;
    const aindaOk = await submit({ operation: 'select', table: 'contacts' }, { Authorization: 'Bearer usuario-teste' });
    assertEquals(aindaOk.status, 200);
    await aindaOk.body?.cancel();
    await esperarAte(() => gravadas.length === 2, 'segunda telemetria');
  }, false, (base) => ({ EXTERNAL_SUPABASE_URL: base, EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste' }));
});

Deno.test('conflito de versão conta no SLO de 409 com severidade normal', async () => {
  const gravadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async (req) => {
    const url = new URL(req.url);
    if (req.method === 'POST' && url.pathname.endsWith('/query_telemetry')) {
      const corpo = await req.json();
      gravadas.push(...(Array.isArray(corpo) ? corpo : [corpo]));
      return Response.json([], { status: 201 });
    }
    // logAudit usa o cliente service role do próprio modulo de auditoria, então a única escrita no backend falso é a telemetria.
    if (req.method === 'PATCH') return Response.json([]);
    if (req.method === 'DELETE') return new Response(null, { status: 406 });
    return Response.json([]);
  }, async (submit) => {
    // UPDATE condicional sem linha devolvida = conflito de versão (assertVersionMatch).
    const conflito = await submit({ action: 'update_with_version', table: 'contacts',
      id: '11111111-1111-4111-8111-111111111111', version: 99, updates: { notes: 'concorrente' } },
      { Authorization: 'Bearer usuario-teste' });
    assertEquals(conflito.status, 409);
    await conflito.body?.cancel();
    const linha = gravadas.find((g) => g.operation === 'update_with_version');
    assertEquals(linha?.error_message, '409 concurrent_edit');
    assertEquals(linha?.severity, 'normal');
  }, false, (base) => ({ EXTERNAL_SUPABASE_URL: base, EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste' }));
});
