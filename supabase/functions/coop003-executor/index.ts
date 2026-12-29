import { createClient } from 'npm:@supabase/supabase-js@2';
import { scopedCorsHeaders, requireCronSecret, guardBody } from "../_shared/auth.ts";
import { validateAll } from "../_shared/validate.ts";
import { jsonValidationError } from "../_shared/contract-error.ts";

/**
 * Preenche o CNPJ de empresas a partir de uma lista enviada no corpo da requisicao.
 *
 * ## Procedencia (PLT-043)
 *
 * Esta funcao ja rodava em producao (`coop003-executor`, versao 27, ACTIVE) mas **nunca
 * passou pelo repositorio**: existia so na Management API do Supabase, sem PR, sem review
 * e sem CI. Foi recuperada em 01/12/2026 lendo o bundle publicado
 * (`GET /v1/projects/pgxfvjmuubtbowutlide/functions/coop003-executor/body`) e trazida para
 * ca com o mesmo comportamento, adaptada ao padrao do repositorio:
 *  - `requireCronSecret` e `scopedCorsHeaders` de `_shared/auth.ts` no lugar das copias
 *    locais (a original repetia o constantTimeEqual e usava `Access-Control-Allow-Origin: *`)
 *  - import `npm:@supabase/supabase-js@2` no lugar de `jsr:`
 *
 * A guarda da original foi preservada: `verify_jwt=false` em `supabase/config.toml` e
 * autenticacao pelo header `x-cron-secret`, que e como o pg_cron a chama.
 *
 * ## O que ela faz
 *
 * Chama a RPC `public.coop003_exec(p_data text)`, que percorre as linhas de `p_data` no
 * formato `uuid|cnpj|metodo` e, para cada uma, roda
 * `UPDATE companies SET cnpj = <cnpj>, merge_notes = merge_notes || '|COOP-005:...'`
 * **somente quando `cnpj IS NULL`** — nunca sobrescreve um CNPJ existente. Devolve as
 * contagens `updated` / `skipped` / `duplicates`.
 *
 * Nao e um job autonomo: a lista de CNPJs vem de fora, por isso nao existe cron para ela.
 * Historico em producao: 1.135 empresas receberam a tag `COOP-005`, a ultima em 23/10/2026.
 */
Deno.serve(async (req) => {
  const cors = scopedCorsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });

  const authError = await requireCronSecret(req);
  if (authError) return authError;

  const { body, error: bodyError } = await guardBody(req, 8 * 1024 * 1024); // 8 MB — lista de CNPJs
  if (bodyError) return bodyError;

  const contrato = validateAll<{ data: string }>(body, {
    data: { type: 'string', required: true },
  });
  if (!contrato.ok) return jsonValidationError(contrato.fields, req);
  const { data } = contrato.data;

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );

    const { data: result, error } = await supabase.rpc('coop003_exec', { p_data: data });
    if (error) {
      return new Response(JSON.stringify({ error: error.message }), {
        status: 500,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    return new Response(JSON.stringify({ ok: true, result, version: 'v3-repo' }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (e) {
    return new Response(JSON.stringify({ error: e instanceof Error ? e.message : String(e) }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
