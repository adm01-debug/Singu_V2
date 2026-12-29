import { assert, assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';

/**
 * INFR-033: prova que o token de um cliente nao le nem grava dados de outro
 * pelo mcp-server. Sobe o handler real (index.ts) apontando para um PostgREST
 * em memoria que APLICA os filtros da query como o PostgREST real: se o
 * servidor esquecer um `.eq("user_id", donoDoToken)`, a consulta devolve a
 * linha do outro tenant e o teste falha.
 */

type Row = Record<string, unknown>;
type Db = Record<string, Row[]>;
interface WriteOp { table: string; method: string; body: unknown }

const USER_A = 'usuario-a';
const USER_B = 'usuario-b';
const TOKEN_A = 'token-tenant-a';
const TOKEN_B = 'token-tenant-b';
const TOKEN_RESTRITO = 'token-tool-unica';
const TOKEN_ORFAO = 'token-sem-dono';

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), { status, headers: { 'content-type': 'application/json' } });
}

function seed(): Db {
  return {
    connection_configs: [
      { id: 'conn-a', connection_type: 'mcp_claude', is_active: true, created_by: USER_A, config: { token: TOKEN_A } },
      { id: 'conn-b', connection_type: 'mcp_claude', is_active: true, created_by: USER_B, config: { token: TOKEN_B } },
      { id: 'conn-restrita', connection_type: 'mcp_claude', is_active: true, created_by: USER_A, config: { token: TOKEN_RESTRITO, allowed_tools: ['search_contacts'] } },
      { id: 'conn-orfa', connection_type: 'mcp_claude', is_active: true, created_by: null, config: { token: TOKEN_ORFAO } },
    ],
    contacts: [
      // O homonimo do tenant B vem primeiro de proposito: sem o filtro de
      // user_id na deduplicacao, o create_contact do tenant A o devolveria.
      { id: 'contato-b-homonimo', user_id: USER_B, first_name: 'Homonimo', last_name: 'Beta', email: 'alfa@a.test', phone: '11933333333', deleted_at: null },
      { id: 'contato-a', user_id: USER_A, first_name: 'Teste', last_name: 'Alfa', email: 'alfa@a.test', phone: '11911111111', deleted_at: null },
      { id: 'contato-b', user_id: USER_B, first_name: 'Teste', last_name: 'Beta', email: 'beta@b.test', phone: '11922222222', deleted_at: null },
    ],
    companies: [
      { id: 'empresa-a', user_id: USER_A, nome_crm: 'Alfa Ltda', cnpj: '111', industry: 'Vendas' },
      { id: 'empresa-b', user_id: USER_B, nome_crm: 'Beta Ltda', cnpj: '222', industry: 'Saude' },
    ],
    intent_scores: [
      { id: 'score-a', user_id: USER_A, scope: 'account', scope_id: 'empresa-a', intent_score: 90, score_trend: 'up', signal_count_30d: 3 },
      { id: 'score-b', user_id: USER_B, scope: 'account', scope_id: 'empresa-b', intent_score: 95, score_trend: 'up', signal_count_30d: 4 },
    ],
    deals: [
      { id: 'negocio-a', user_id: USER_A, titulo: 'Negocio A', valor: 1000, pipeline_stage: 'novo', status: 'aberto', company_id: 'empresa-a' },
      { id: 'negocio-b', user_id: USER_B, titulo: 'Negocio B', valor: 2000, pipeline_stage: 'novo', status: 'aberto', company_id: 'empresa-b' },
    ],
    interactions: [],
    mcp_tool_calls: [],
  };
}

function valueOf(row: Row, key: string): unknown {
  if (key.includes('->>')) {
    const [col, path] = key.split('->>');
    const obj = row[col];
    return obj && typeof obj === 'object' ? (obj as Row)[path] : undefined;
  }
  return row[key];
}

function ilike(value: unknown, pattern: string): boolean {
  const re = new RegExp('^' + pattern.split('%').map((part) => part.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('.*') + '$', 'i');
  return typeof value === 'string' && re.test(value);
}

function matchFilter(row: Row, key: string, raw: string): boolean {
  if (key === 'or') {
    const inner = raw.replace(/^\(/, '').replace(/\)$/, '');
    return inner.split(',').some((part) => {
      const dot = part.indexOf('.');
      return dot > 0 && matchFilter(row, part.slice(0, dot), part.slice(dot + 1));
    });
  }
  const value = valueOf(row, key);
  if (raw.startsWith('eq.')) return String(value ?? '') === raw.slice(3);
  if (raw.startsWith('neq.')) return String(value ?? '') !== raw.slice(4);
  if (raw.startsWith('is.')) {
    const target = raw.slice(3);
    if (target === 'null') return value === null || value === undefined;
    if (target === 'true') return value === true;
    if (target === 'false') return value === false;
    return String(value ?? '') === target;
  }
  if (raw.startsWith('ilike.')) return ilike(value, raw.slice(6));
  if (raw.startsWith('like.')) return ilike(value, raw.slice(5));
  if (raw.startsWith('gte.')) return Number(value) >= Number(raw.slice(4));
  if (raw.startsWith('lte.')) return Number(value) <= Number(raw.slice(4));
  if (raw.startsWith('gt.')) return Number(value) > Number(raw.slice(3));
  if (raw.startsWith('lt.')) return Number(value) < Number(raw.slice(3));
  if (raw.startsWith('in.(')) {
    const list = raw.slice(4, -1).split(',').map((item) => item.replace(/^"|"$/g, ''));
    return list.includes(String(value ?? ''));
  }
  // Operador nao previsto: nao mascara o isolamento, apenas nao filtra.
  return true;
}

const NON_FILTERS = new Set(['select', 'order', 'limit', 'offset', 'columns', 'on_conflict']);

function filterRows(rows: Row[], params: URLSearchParams): Row[] {
  let result = rows;
  for (const [key, raw] of params.entries()) {
    if (NON_FILTERS.has(key)) continue;
    result = result.filter((row) => matchFilter(row, key, raw));
  }
  const order = params.get('order');
  if (order) {
    const [col, dir] = order.split('.');
    result = [...result].sort((a, b) => {
      const an = Number(a[col]);
      const bn = Number(b[col]);
      const cmp = Number.isNaN(an) || Number.isNaN(bn)
        ? String(a[col] ?? '').localeCompare(String(b[col] ?? ''))
        : an - bn;
      return dir === 'desc' ? -cmp : cmp;
    });
  }
  const offset = Number(params.get('offset') ?? 0);
  const limit = params.get('limit') ? Number(params.get('limit')) : undefined;
  return result.slice(offset, limit === undefined ? undefined : offset + limit);
}

function projectRows(rows: Row[], select: string | null): Row[] {
  if (!select || select.trim() === '*') return rows.map((row) => ({ ...row }));
  const cols = select.split(',').map((col) => col.trim()).filter(Boolean);
  return rows.map((row) => {
    const out: Row = {};
    for (const col of cols) out[col] = row[col];
    return out;
  });
}

function selectRows(db: Db, table: string, params: URLSearchParams): Row[] {
  return projectRows(filterRows(db[table] ?? [], params), params.get('select'));
}

async function withMcp(
  test: (
    call: (token: string | null, method: string, params?: Record<string, unknown>) => Promise<Record<string, unknown>>,
    db: Db,
    writes: WriteOp[],
  ) => Promise<void>,
) {
  const db = seed();
  const writes: WriteOp[] = [];
  const backend = Deno.serve({ hostname: '127.0.0.1', port: 0, onListen() {} }, async (req) => {
    const url = new URL(req.url);
    if (url.pathname === '/rest/v1/rpc/rate_limit_hit') {
      return json([{ hits: 1, allowed: true, retry_after_seconds: 0 }]);
    }
    if (url.pathname === '/rest/v1/rpc/verify_mcp_connection') {
      // Simula verify_mcp_connection(): casa o token com a conexao ativa e devolve
      // o id/created_by/allowed_tools. Config com token mascarado ('***') nunca casa.
      const raw = await req.json().catch(() => ({}));
      const p_token = String((raw as Row).p_token ?? '');
      const conn = (db['connection_configs'] ?? []).find((row) => {
        if (row['connection_type'] !== 'mcp_claude' || row['is_active'] !== true) return false;
        const cfg = row['config'] as Row | undefined;
        const tok = cfg ? cfg['token'] : undefined;
        return typeof tok === 'string' && tok !== '' && tok !== '***' && tok === p_token;
      });
      if (!conn) return json([]);
      const cfg = (conn['config'] ?? {}) as Row;
      return json([{
        id: conn['id'],
        created_by: conn['created_by'] ?? null,
        allowed_tools: cfg['allowed_tools'] ?? null,
      }]);
    }
    const table = url.pathname.replace('/rest/v1/', '');
    if (req.method === 'GET') return json(selectRows(db, table, url.searchParams));
    const body = req.method === 'POST' || req.method === 'PATCH' ? await req.json() : {};
    if (req.method === 'POST') {
      writes.push({ table, method: 'POST', body });
      const rows = Array.isArray(body) ? body : [body];
      const inserted = rows.map((row, index) => ({
        id: (row as Row).id ?? `${table}-${(db[table]?.length ?? 0) + index + 1}`,
        ...(row as Row),
      }));
      db[table] = [...(db[table] ?? []), ...inserted];
      return json(projectRows(inserted, url.searchParams.get('select')), 201);
    }
    if (req.method === 'PATCH') {
      writes.push({ table, method: 'PATCH', body });
      const hits = filterRows(db[table] ?? [], url.searchParams);
      for (const row of hits) Object.assign(row, body as Row);
      return json(projectRows(hits, url.searchParams.get('select')));
    }
    if (req.method === 'DELETE') {
      writes.push({ table, method: 'DELETE', body });
      const hits = filterRows(db[table] ?? [], url.searchParams);
      db[table] = (db[table] ?? []).filter((row) => !hits.includes(row));
      return json(projectRows(hits, url.searchParams.get('select')));
    }
    return json({ message: 'metodo nao suportado' }, 405);
  });
  const process = new Deno.Command(Deno.execPath(), {
    args: ['run', '--no-lock', '--node-modules-dir=none', '--allow-net=127.0.0.1,0.0.0.0:8000', '--allow-env', new URL('./index.ts', import.meta.url).pathname],
    clearEnv: true,
    env: {
      HOME: Deno.env.get('HOME')!,
      SUPABASE_URL: `http://127.0.0.1:${backend.addr.port}`,
      SUPABASE_SERVICE_ROLE_KEY: 'service-teste',
    },
    stdout: 'null',
    stderr: 'inherit',
  }).spawn();
  try {
    let ready = false;
    for (let i = 0; i < 100; i++) {
      try {
        const response = await fetch('http://127.0.0.1:8000', { method: 'OPTIONS', signal: AbortSignal.timeout(1_000) });
        await response.arrayBuffer();
        ready = true;
        break;
      } catch {
        await new Promise((resolve) => setTimeout(resolve, 30));
      }
    }
    assert(ready, 'O mcp-server deve iniciar');
    const call = async (token: string | null, method: string, params?: Record<string, unknown>) => {
      const headers: Record<string, string> = { 'content-type': 'application/json' };
      if (token !== null) headers['x-mcp-token'] = token;
      const response = await fetch('http://127.0.0.1:8000', {
        method: 'POST',
        headers,
        body: JSON.stringify({ jsonrpc: '2.0', id: 1, method, ...(params ? { params } : {}) }),
        signal: AbortSignal.timeout(10_000),
      });
      return await response.json();
    };
    await test(call, db, writes);
  } finally {
    try { process.kill('SIGTERM'); } catch { /* O processo pode ter terminado durante a inicializacao. */ }
    await process.status;
    await backend.shutdown();
  }
}

function toolText(response: Record<string, unknown>): unknown {
  const result = response.result as { content: Array<{ text: string }> };
  return JSON.parse(result.content[0].text);
}

function toolError(response: Record<string, unknown>): string {
  return String((response.error as { message?: string } | undefined)?.message ?? '');
}

Deno.test('INFR-033: busca de contatos do tenant A so devolve contatos do tenant A', () =>
  withMcp(async (call) => {
    const a = toolText(await call(TOKEN_A, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } })) as Row[];
    const b = toolText(await call(TOKEN_B, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } })) as Row[];
    assertEquals(a.map((row) => row.id), ['contato-a']);
    assertEquals(b.map((row) => row.id), ['contato-b']);
  }));

Deno.test('INFR-033: busca de empresas e de intent do tenant B so devolve dados do tenant B', () =>
  withMcp(async (call) => {
    const empresasA = toolText(await call(TOKEN_A, 'tools/call', { name: 'search_companies', arguments: { query: 'Ltda' } })) as Row[];
    const empresasB = toolText(await call(TOKEN_B, 'tools/call', { name: 'search_companies', arguments: { query: 'Ltda' } })) as Row[];
    assertEquals(empresasA.map((row) => row.id), ['empresa-a']);
    assertEquals(empresasB.map((row) => row.id), ['empresa-b']);

    const intentA = toolText(await call(TOKEN_A, 'tools/call', { name: 'search_companies_by_intent', arguments: { min_score: 70 } })) as { results: Row[] };
    const intentB = toolText(await call(TOKEN_B, 'tools/call', { name: 'search_companies_by_intent', arguments: { min_score: 70 } })) as { results: Row[] };
    assertEquals(intentA.results.map((row) => row.company_id), ['empresa-a']);
    assertEquals(intentB.results.map((row) => row.company_id), ['empresa-b']);
  }));

Deno.test('INFR-033: lista de negocios e resumo do pipeline so contam o tenant do token', () =>
  withMcp(async (call) => {
    const dealsA = toolText(await call(TOKEN_A, 'tools/call', { name: 'list_deals', arguments: {} })) as Row[];
    const dealsB = toolText(await call(TOKEN_B, 'tools/call', { name: 'list_deals', arguments: {} })) as Row[];
    assertEquals(dealsA.map((row) => row.id), ['negocio-a']);
    assertEquals(dealsB.map((row) => row.id), ['negocio-b']);

    const resumoA = toolText(await call(TOKEN_A, 'tools/call', { name: 'get_pipeline_summary', arguments: {} })) as { abertos_por_estagio: Record<string, { count: number; total_value: number }> };
    const resumoB = toolText(await call(TOKEN_B, 'tools/call', { name: 'get_pipeline_summary', arguments: {} })) as { abertos_por_estagio: Record<string, { count: number; total_value: number }> };
    assertEquals(resumoA.abertos_por_estagio.novo, { count: 1, total_value: 1000 });
    assertEquals(resumoB.abertos_por_estagio.novo, { count: 1, total_value: 2000 });
  }));

Deno.test('INFR-033: token do tenant A nao altera o estagio do negocio do tenant B', () =>
  withMcp(async (call, db) => {
    const tentativa = await call(TOKEN_A, 'tools/call', { name: 'update_deal_stage', arguments: { deal_id: 'negocio-b', stage: 'ganho' } });
    assertEquals(toolText(tentativa), null);
    assertEquals(db.deals.find((row) => row.id === 'negocio-b')?.pipeline_stage, 'novo');

    const propria = await call(TOKEN_A, 'tools/call', { name: 'update_deal_stage', arguments: { deal_id: 'negocio-a', stage: 'ganho' } });
    assertEquals((toolText(propria) as Row).pipeline_stage, 'ganho');
    assertEquals(db.deals.find((row) => row.id === 'negocio-a')?.pipeline_stage, 'ganho');
    assertEquals(db.deals.find((row) => row.id === 'negocio-b')?.pipeline_stage, 'novo');
  }));

Deno.test('INFR-033: token do tenant A nao registra interacao em contato do tenant B', () =>
  withMcp(async (call, db) => {
    const tentativa = await call(TOKEN_A, 'tools/call', { name: 'add_interaction', arguments: { contact_id: 'contato-b', type: 'nota', summary: 'invasao' } });
    assert(toolError(tentativa).includes('access denied'));
    assertEquals(db.interactions.length, 0);

    const propria = await call(TOKEN_A, 'tools/call', { name: 'add_interaction', arguments: { contact_id: 'contato-a', type: 'nota', summary: 'ligacao' } });
    const criada = toolText(propria) as Row;
    assertEquals(db.interactions.length, 1);
    assertEquals(db.interactions[0].contact_id, 'contato-a');
    assertEquals(db.interactions[0].user_id, USER_A);
    assert(criada.id !== undefined);
  }));

Deno.test('INFR-033: create_contact grava no tenant do token e nao reaproveita homonimo de outro tenant', () =>
  withMcp(async (call, db) => {
    const criado = toolText(await call(TOKEN_A, 'tools/call', { name: 'create_contact', arguments: { first_name: 'Teste', last_name: 'Beta', email: 'beta@b.test' } })) as Row;
    assertEquals(criado.reused, undefined);
    assert(criado.id !== 'contato-b' && criado.id !== 'contato-b-homonimo');
    assertEquals(db.contacts.find((row) => row.id === criado.id)?.user_id, USER_A);

    const reutilizado = toolText(await call(TOKEN_A, 'tools/call', { name: 'create_contact', arguments: { first_name: 'Teste', last_name: 'Alfa', email: 'ALFA@a.test' } })) as Row;
    assertEquals(reutilizado.id, 'contato-a');
    assertEquals(reutilizado.reused, true);
  }));

Deno.test('INFR-033: token ausente, invalido ou sem dono nao executa ferramenta', () =>
  withMcp(async (call, db) => {
    const semToken = await call(null, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } });
    assert(toolError(semToken).includes('Missing X-MCP-Token'));
    const invalido = await call('token-inventado', 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } });
    assert(toolError(invalido).includes('inválido'));
    const orfao = await call(TOKEN_ORFAO, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } });
    assert(toolError(orfao).includes('invalid'));
    assertEquals(db.mcp_tool_calls.length, 0);
  }));

Deno.test('INFR-033: allowlist da conexao bloqueia ferramenta fora da lista', () =>
  withMcp(async (call) => {
    const permitida = await call(TOKEN_RESTRITO, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } });
    assertEquals((toolText(permitida) as Row[]).map((row) => row.id), ['contato-a']);
    const bloqueada = await call(TOKEN_RESTRITO, 'tools/call', { name: 'list_deals', arguments: {} });
    assert(toolError(bloqueada).includes('not permitted'));
  }));

Deno.test('INFR-033: chamada registrada em mcp_tool_calls pertence a conexao do token', () =>
  withMcp(async (call, db) => {
    await call(TOKEN_A, 'tools/call', { name: 'search_contacts', arguments: { query: 'Teste' } });
    await call(TOKEN_B, 'tools/call', { name: 'list_deals', arguments: {} });
    assertEquals(db.mcp_tool_calls.map((row) => row.connection_id), ['conn-a', 'conn-b']);
    assertEquals(db.mcp_tool_calls.map((row) => row.status), ['success', 'success']);
  }));
