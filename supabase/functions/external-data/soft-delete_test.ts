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
// a escrita escopada por RLS é legítima e a exclusão também vira lógica.
Deno.test('delete de companies por usuário exclui logicamente (PATCH em deleted_at)', async () => {
  const metodos: string[] = [];
  const chamadas: Record<string, unknown>[] = [];
  await withHandler('external-data', async req => {
    if (!daTabela(req, 'companies')) return Response.json([]);
    metodos.push(req.method);
    chamadas.push(await req.json());
    return Response.json([{ id: row }]);
  }, async submit => {
    const res = await submit({ action: 'delete', table: 'companies', id: row }, jwt);
    const corpo = await res.text();
    assertEquals(res.status, 200, corpo);
    assertEquals(JSON.parse(corpo).soft_deleted, true);
  }, false, setup);
  assertEquals(metodos, ['PATCH']);
  assert(typeof chamadas[0].deleted_at === 'string', 'deleted_at deve ser timestamp ISO');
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
