import { createClient } from 'npm:@supabase/supabase-js@2';
import { scopedCorsHeaders, requireCronSecret } from "../_shared/auth.ts";

/**
 * Relatorio das empresas PAC de um grupo economico que ainda estao sem CNPJ, para
 * alimentar a `coop003-executor`.
 *
 * ## Procedencia (PLT-043)
 *
 * Como a `coop003-executor`, esta funcao ja rodava em producao (`coop004-pacs-report`,
 * ACTIVE) e **nunca passou pelo repositorio** — existia so na Management API. Recuperada
 * em 01/12/2026 lendo o bundle publicado e adaptada ao padrao do repositorio:
 * `requireCronSecret` e `scopedCorsHeaders` de `_shared/auth.ts` no lugar das copias
 * locais (a original repetia o `constantTimeEqual` e usava CORS `*`), e import `npm:`
 * no lugar de `jsr:`.
 *
 * So le: nenhum INSERT, UPDATE ou DELETE.
 *
 * O filtro `grupo_economico_id` ficou em constante nomeada porque na original era um UUID
 * solto no meio da query — e o grupo da campanha COOP, nao um parametro.
 */
const GRUPO_ECONOMICO_COOP = '45c6c11e-d898-4d98-a997-d427619d867d';

Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });

  const authError = await requireCronSecret(req);
  if (authError) return authError;

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  );

  const { data, error } = await supabase
    .from('companies')
    .select('id, cnpj_base, nome_crm, merge_notes')
    .eq('tipo_cooperativa', 'PAC')
    .eq('status', 'ativo')
    .is('cnpj', null)
    .not('cnpj_base', 'is', null)
    .eq('grupo_economico_id', GRUPO_ECONOMICO_COOP)
    .order('cnpj_base');

  if (error) {
    return new Response(JSON.stringify({ error: error.message }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  const pacs = (data ?? []).map((p) => ({
    id: p.id,
    base: p.cnpj_base,
    nome: p.nome_crm,
    mn: typeof p.merge_notes === 'object' ? JSON.stringify(p.merge_notes) : (p.merge_notes ?? ''),
  }));

  return new Response(JSON.stringify({ version: 'v3-repo', count: pacs.length, pacs }), {
    headers: { ...cors, 'Content-Type': 'application/json' },
  });
});
