import { assertEquals } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { withHandler } from '../_shared/edge-test-harness.ts';

const contato = '88888888-8888-4888-8888-888888888888';
const jwt = { Authorization: 'Bearer usuario-teste' };
const setup = (base: string) => ({
  EXTERNAL_SUPABASE_URL: base, EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
});
const telefone = { contact_id: contato, number: '11999999999' };

// Timeout e queda de conexao na checagem de vinculo eram respondidos como 403
// Forbidden. O usuario via "sem permissao" quando o certo era poder tentar de
// novo — foi o que escondeu escritas estourando o statement_timeout em contacts.
Deno.test('filho: banco indisponivel na checagem de vinculo responde 503, nao 403', async () => {
  await withHandler('external-data', req => {
    if (new URL(req.url).pathname !== '/rest/v1/contacts') return Response.json([]);
    // PostgREST devolve 5xx quando a consulta estoura o tempo; o supabase-js
    // transforma isso em `error`, nao em lista vazia.
    return Response.json({ message: 'canceling statement due to statement timeout', code: '57014' }, { status: 500 });
  }, async submit => {
    const res = await submit({ action: 'insert', table: 'contact_phones', record: telefone }, jwt);
    assertEquals(res.status, 503, await res.clone().text());
    const corpo = await res.json() as { error?: string };
    assertEquals(corpo.error?.includes('tente novamente'), true, JSON.stringify(corpo));
  }, false, setup);
});

Deno.test('filho: contato de outro dono continua respondendo 403', async () => {
  await withHandler('external-data', req => {
    if (new URL(req.url).pathname !== '/rest/v1/contacts') return Response.json([]);
    return Response.json(null);
  }, async submit => {
    const res = await submit({ action: 'insert', table: 'contact_phones', record: telefone }, jwt);
    assertEquals(res.status, 403, await res.clone().text());
  }, false, setup);
});

Deno.test('filho: vinculo do proprio usuario grava', async () => {
  let gravou = false;
  await withHandler('external-data', req => {
    const url = new URL(req.url);
    if (url.pathname === '/rest/v1/contacts') return Response.json({ id: contato });
    if (url.pathname === '/rest/v1/contact_phones' && req.method === 'POST') {
      gravou = true;
      return Response.json([{ id: contato, ...telefone }]);
    }
    return Response.json([]);
  }, async submit => {
    const res = await submit({ action: 'insert', table: 'contact_phones', record: telefone }, jwt);
    assertEquals(res.status, 200, await res.clone().text());
    assertEquals(gravou, true);
  }, false, setup);
});
