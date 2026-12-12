import { assertEquals, assert } from 'https://deno.land/std@0.224.0/assert/mod.ts';
import { withHandler } from '../_shared/edge-test-harness.ts';

const usuario = '33333333-3333-4333-8333-333333333333';
const contato = '44444444-4444-4444-8444-444444444444';
const interacao = '55555555-5555-4555-8555-555555555555';
const empresa = '66666666-6666-4666-8666-666666666666';

const TEXTO = 'Eu vejo a imagem com clareza, a visao visual do projeto ficou excelente. '
  + 'Preciso evitar o problema e resolver o risco, sempre foi assim. Adorei, estou animado!';

/**
 * IA_I-089/090: a analise de PNL precisa rodar no servidor. Aqui a edge analisa uma interacao
 * pendente e grava as tres trilhas (VAK, metaprograma, estado emocional), alem de atualizar o
 * perfil comportamental do contato e da empresa dele.
 */
Deno.test('analisa interacao pendente, grava as tres trilhas e atualiza contato e empresa', async () => {
  const insertados: Record<string, Record<string, unknown>[]> = {
    vak_analysis_history: [], metaprogram_analysis: [], emotional_states_history: [],
  };
  const updatesContato: Record<string, unknown>[] = [];
  const updatesEmpresa: Record<string, unknown>[] = [];

  await withHandler('nlp-analyze', async (req) => {
    const path = new URL(req.url).pathname;
    if (path === '/rest/v1/interactions' && req.method === 'GET') {
      return Response.json([{ id: interacao, user_id: usuario, contact_id: contato, type: 'whatsapp',
        content: TEXTO, transcription: null, created_at: '2026-12-01T10:00:00Z' }]);
    }
    if (path === '/rest/v1/vak_analysis_history' && req.method === 'GET') return Response.json([]);
    const tabelas = ['vak_analysis_history', 'metaprogram_analysis', 'emotional_states_history'];
    for (const tabela of tabelas) {
      if (path === `/rest/v1/${tabela}` && req.method === 'POST') {
        const corpo = await req.json();
        insertados[tabela].push(...(Array.isArray(corpo) ? corpo : [corpo]));
        return Response.json([], { status: 201 });
      }
    }
    if (path === '/rest/v1/contacts' && req.method === 'PATCH') {
      updatesContato.push(await req.json());
      return Response.json({ company_id: empresa });
    }
    if (path === '/rest/v1/companies' && req.method === 'PATCH') {
      updatesEmpresa.push(await req.json());
      return Response.json([]);
    }
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { 'x-cron-secret': 'cron-teste' });
    const corpo = await res.json();
    assertEquals(res.status, 200, JSON.stringify(corpo));
    assertEquals(corpo.analyzed, 1);
    assertEquals(corpo.contactsUpdated, 1);
    assertEquals(corpo.failures, []);

    assertEquals(insertados.vak_analysis_history.length, 1);
    const vak = insertados.vak_analysis_history[0];
    assertEquals(vak.interaction_id, interacao);
    assertEquals(vak.contact_id, contato);
    assertEquals(vak.analysis_source, 'keyword_match');
    assert(typeof vak.digital_score === 'number');

    assertEquals(insertados.metaprogram_analysis.length, 1);
    assert((insertados.metaprogram_analysis[0].away_from_score as number) > 0);

    assertEquals(insertados.emotional_states_history.length, 1);
    assertEquals(insertados.emotional_states_history[0].emotional_state, 'excited');

    // Perfil agregado no contato (e espelhado na empresa) — mesma decisao que o front tomava.
    assertEquals(updatesContato.length, 1);
    assert('vak_dominant' in updatesContato[0]);
    assert('metaprogram_profile' in updatesContato[0]);
    assertEquals(updatesEmpresa.length, 1);
    assertEquals(updatesEmpresa[0].vak_dominant, updatesContato[0].vak_dominant);
  }, false, (base) => ({
    EXTERNAL_SUPABASE_URL: base,
    EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
  }));
});

Deno.test('nao reanalisa interacao que ja tem VAK gravado', async () => {
  let inserts = 0;
  await withHandler('nlp-analyze', async (req) => {
    const path = new URL(req.url).pathname;
    if (path === '/rest/v1/interactions' && req.method === 'GET') {
      return Response.json([{ id: interacao, user_id: usuario, contact_id: contato, type: 'whatsapp',
        content: TEXTO, transcription: null, created_at: '2026-12-01T10:00:00Z' }]);
    }
    if (path === '/rest/v1/vak_analysis_history') {
      if (req.method === 'GET') return Response.json([{ interaction_id: interacao }]);
      inserts++;
      return Response.json([], { status: 201 });
    }
    return Response.json([]);
  }, async (submit) => {
    const res = await submit({}, { 'x-cron-secret': 'cron-teste' });
    const corpo = await res.json();
    assertEquals(res.status, 200, JSON.stringify(corpo));
    assertEquals(corpo.analyzed, 0);
    assertEquals(inserts, 0);
  }, false, (base) => ({
    EXTERNAL_SUPABASE_URL: base,
    EXTERNAL_SUPABASE_SERVICE_ROLE_KEY: 'servico-teste',
  }));
});
