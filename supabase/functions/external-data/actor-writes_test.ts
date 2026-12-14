import { assertEquals, assert } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { withHandler } from '../_shared/edge-test-harness.ts';

const row = '88888888-8888-4888-8888-888888888888';
const jwt = { Authorization: 'Bearer usuario-teste' };
const setup = (base: string) => ({
  EXTERNAL_SUPABASE_URL: base, EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
});
const daTabela = (req: Request, table: string) => new URL(req.url).pathname === `/rest/v1/${table}`;

// Ficha de contato tem 145 FKs em CASCADE: DELETE físico apagava telefones,
// e-mails e históricos sem chance de Desfazer. A exclusão passa a ser lógica.
Deno.test('delete de contacts é exclusão lógica (PATCH em deleted_at)', async () => {
  const chamadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async req => {
    if (!daTabela(req, 'contacts')) return Response.json([]);
    assertEquals(req.method, 'PATCH');
    chamadas.push(await req.json());
    return Response.json([{ id: row }]);
  }, async submit => {
    const res = await submit({ action: 'delete', table: 'contacts', id: row }, jwt);
    assertEquals(res.status, 200, await res.text());
  }, false, setup);
  assertEquals(chamadas.length, 1);
  const [corpo] = chamadas;
  assert(typeof corpo.deleted_at === 'string' && !Number.isNaN(Date.parse(corpo.deleted_at as string)), 'deleted_at deve ser timestamp ISO');
  assert(typeof corpo.deleted_by === 'string' && (corpo.deleted_by as string).length > 0, 'deleted_by deve identificar quem excluiu');
});

// A empresa é a entidade principal do CRM: bloquear a escrita no app devolvia 405 no
// botão Excluir/Restaurar da ficha. A policy companies_owner_or_admin é FOR ALL, então
// a escrita escopada por RLS é legítima; a exclusão usa soft_delete_company porque só
// a RPC do banco leva contatos e clientes junto (PATCH direto deixaria órfãos ativos).
Deno.test('delete de companies por usuário usa soft_delete_company (cascata)', async () => {
  const caminhos: string[] = [];
  let corpo: Record<string, unknown> = {};
  await withHandler('external-data', async req => {
    const url = new URL(req.url);
    caminhos.push(`${req.method} ${url.pathname}`);
    if (url.pathname === '/rest/v1/rpc/soft_delete_company') {
      corpo = await req.json();
      return Response.json({ success: true, company_id: row });
    }
    return Response.json([]);
  }, async submit => {
    const res = await submit({ action: 'delete', table: 'companies', id: row }, jwt);
    const texto = await res.text();
    assertEquals(res.status, 200, texto);
    assertEquals(JSON.parse(texto).soft_deleted, true);
  }, false, setup);
  assertEquals(caminhos.filter(c => c.includes('/rpc/soft_delete_company')), ['POST /rest/v1/rpc/soft_delete_company']);
  assertEquals(caminhos.filter(c => c.startsWith('PATCH')), []);
  assertEquals(corpo.p_company_id, row);
});

Deno.test('delete de companies recusado pela RPC responde 403', async () => {
  await withHandler('external-data', async req => {
    const url = new URL(req.url);
    if (url.pathname === '/rest/v1/rpc/soft_delete_company') {
      return Response.json({ success: false, message: 'Empresa não encontrada ou acesso negado' });
    }
    return Response.json([]);
  }, async submit => {
    const res = await submit({ action: 'delete', table: 'companies', id: row }, jwt);
    assertEquals(res.status, 403, await res.text());
  }, false, setup);
});

// Restaurar a empresa é o mesmo caminho de update: tem de passar pelo guard.
Deno.test('update de companies por usuário limpa deleted_at (restauração)', async () => {
  const chamadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async req => {
    if (!daTabela(req, 'companies')) return Response.json([]);
    assertEquals(req.method, 'PATCH');
    chamadas.push(await req.json());
    return Response.json([{ id: row, deleted_at: null }]);
  }, async submit => {
    const res = await submit({ action: 'update', table: 'companies', id: row, updates: { deleted_at: null, deleted_by: null } }, jwt);
    assertEquals(res.status, 200, await res.text());
  }, false, setup);
  assertEquals(chamadas.length, 1);
  assertEquals(chamadas[0].deleted_at, null);
  assertEquals(chamadas[0].user_id, undefined);
});

Deno.test('delete de tabela filha sem coluna deleted_at continua físico', async () => {
  const metodos: string[] = [];
  await withHandler('external-data', async req => {
    const url = new URL(req.url);
    if (req.method === 'GET') {
      return Response.json(url.pathname.endsWith('/contacts') ? [{ id: row }] : [{ contact_id: row }]);
    }
    if (!daTabela(req, 'contact_emails')) return Response.json([{ id: row }]);
    metodos.push(req.method);
    return Response.json([{ id: row }]);
  }, async submit => {
    const res = await submit({ action: 'delete', table: 'contact_emails', id: row }, jwt);
    assertEquals(res.status, 200, await res.text());
  }, false, setup);
  assertEquals(metodos, ['DELETE']);
});

// A-014: dono do registro não é campo de tela. Nas tabelas em que a policy decide
// (companies) e nas filhas (contact_emails) o update passava com `user_id`,
// `owner_id` e `created_by` do cliente, então quem editasse um registro acessível
// podia transferi-lo de dono. O payload agora sai sem essas chaves.
Deno.test('update de companies descarta user_id e owner_id enviados pelo cliente', async () => {
  const chamadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async req => {
    if (!daTabela(req, 'companies')) return Response.json([]);
    assertEquals(req.method, 'PATCH');
    chamadas.push(await req.json());
    return Response.json([{ id: row, name: 'Empresa Editada' }]);
  }, async submit => {
    const res = await submit({
      action: 'update',
      table: 'companies',
      id: row,
      updates: { name: 'Empresa Editada', user_id: '22222222-2222-4222-8222-222222222222', owner_id: '22222222-2222-4222-8222-222222222222' },
    }, jwt);
    assertEquals(res.status, 200, await res.text());
  }, false, setup);
  assertEquals(chamadas.length, 1);
  assertEquals(chamadas[0].name, 'Empresa Editada');
  assertEquals(chamadas[0].user_id, undefined);
  assertEquals(chamadas[0].owner_id, undefined);
});

Deno.test('update de tabela filha descarta created_by enviado pelo cliente', async () => {
  const chamadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async req => {
    const url = new URL(req.url);
    if (req.method === 'GET') {
      return Response.json(url.pathname.endsWith('/contacts') ? [{ id: row }] : [{ contact_id: row }]);
    }
    if (!daTabela(req, 'contact_emails')) return Response.json([{ id: row }]);
    chamadas.push(await req.json());
    return Response.json([{ id: row, email: 'novo@exemplo.com' }]);
  }, async submit => {
    const res = await submit({
      action: 'update',
      table: 'contact_emails',
      id: row,
      updates: { email: 'novo@exemplo.com', created_by: '22222222-2222-4222-8222-222222222222' },
    }, jwt);
    assertEquals(res.status, 200, await res.text());
  }, false, setup);
  assertEquals(chamadas.length, 1);
  assertEquals(chamadas[0].email, 'novo@exemplo.com');
  assertEquals(chamadas[0].created_by, undefined);
});

Deno.test('update só com chaves de dono é recusado sem tocar no registro', async () => {
  const metodos: string[] = [];
  await withHandler('external-data', async req => {
    metodos.push(req.method);
    if (req.method === 'GET') return Response.json([{ id: row }]);
    return Response.json([{ id: row }]);
  }, async submit => {
    const res = await submit({
      action: 'update',
      table: 'companies',
      id: row,
      updates: { user_id: '22222222-2222-4222-8222-222222222222' },
    }, jwt);
    assertEquals(res.status, 400, await res.text());
  }, false, setup);
  assertEquals(metodos.includes('PATCH'), false);
});
