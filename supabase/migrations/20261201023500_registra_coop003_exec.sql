-- PLT-043: registro no repositorio da funcao `public.coop003_exec`, que existe em producao
-- desde antes de 23/10/2026 e nunca passou por PR, review ou CI. Recuperada em 01/12/2026
-- lendo `pg_get_functiondef` no banco canonico `pgxfvjmuubtbowutlide`.
--
-- O corpo abaixo e identico ao que esta em producao, exceto por este cabecalho. O
-- `CREATE OR REPLACE` e inofensivo: reaplica o mesmo texto.
--
-- O que ela faz: percorre as linhas de `p_data` no formato `uuid|cnpj|metodo` e preenche
-- `companies.cnpj` **somente quando esta nulo** (`AND cnpj IS NULL`), anexando a marca
-- `COOP-005` em `merge_notes`. Nunca sobrescreve CNPJ existente, e trata
-- `unique_violation` contando como duplicata em vez de abortar o lote.
--
-- Estado em producao em 01/12/2026: 1.135 empresas com a marca `COOP-005`, a ultima
-- gravacao em 23/10/2026; 2.208 empresas `tipo_cooperativa='PAC'` seguem sem CNPJ.
-- Nao existe cron chamando a edge `coop003-executor`: a lista de CNPJs vem de fora, por
-- isso retomar a campanha e decisao de quem produz a lista, nao desta migration.
--
-- SECURITY INVOKER de proposito: quem chama e a edge function com a service_role key.
--
-- ROLLBACK:
--   DROP FUNCTION IF EXISTS public.coop003_exec(text);

CREATE OR REPLACE FUNCTION public.coop003_exec(p_data text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  parts text[];
  line text;
  upd int := 0;
  skp int := 0;
  dup int := 0;
BEGIN
  FOREACH line IN ARRAY string_to_array(p_data, E'\n')
  LOOP
    IF line = '' OR line IS NULL THEN CONTINUE; END IF;
    parts := string_to_array(line, '|');
    IF array_length(parts, 1) = 3 THEN
      BEGIN
        UPDATE companies SET
          cnpj = parts[2],
          merge_notes = to_jsonb(CONCAT(COALESCE(merge_notes #>> '{}', ''), '|COOP-005:cnpj=' || parts[2] || '|metodo=' || parts[3]))
        WHERE id = parts[1]::uuid AND cnpj IS NULL;
        IF FOUND THEN upd := upd + 1; ELSE skp := skp + 1; END IF;
      EXCEPTION WHEN unique_violation THEN
        dup := dup + 1;
      END;
    END IF;
  END LOOP;
  RETURN jsonb_build_object('updated', upd, 'skipped', skp, 'duplicates', dup);
END $function$;
