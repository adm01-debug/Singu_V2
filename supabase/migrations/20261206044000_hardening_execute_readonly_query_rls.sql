-- Hardening de public.execute_readonly_query.
--
-- Estado encontrado em producao (SELECT pg_get_functiondef), reproduzido em
-- Postgres 16 local com a definicao viva:
--   1. A guarda de schemas do sistema estava MORTA: comparava upper(query_text)
--      contra o padrao minusculo '(auth\.|pg_|information_schema|supabase_)',
--      que nunca casa com texto em maiuscula. Prova local com a definicao viva:
--      execute_readonly_query('SELECT 1 AS x FROM auth.uid() t2')
--        -> [{"x":1}]   (deveria ter levantado excecao)
--   2. Sem limite de tempo: service_role nao tem statement_timeout definido
--      (SELECT rolconfig FROM pg_roles: anon=3s, authenticated=8s,
--      service_role=sem limite), e um timeout NAO pode ser imposto de dentro
--      da funcao — verificado em Postgres 16 local: nem SET LOCAL no corpo nem
--      ALTER FUNCTION ... SET statement_timeout interrompem a consulta em
--      curso, porque o timer e armado no inicio do statement de fora. As
--      migrations antigas prometiam esse timeout e por isso nunca funcionaram.
--      Guarda efetiva aqui: bloquear os amplificadores de linhas.
--   3. As migrations 20260417105132, 20260719000001 e 20260720000016 descrevem
--      um hardening que NAO esta na funcao viva (drift); esta migration e
--      idempotente e passa a ser a definicao corrente.
--
-- O que muda:
--   - guardas aplicadas com ~* (case-insensitive) sobre a consulta sem os
--     literais de texto, para nao recusar busca legitima (ILIKE '%do%' nao e
--     a palavra-chave DO);
--   - bloqueio de dollar-quoting, que esconderia texto das guardas;
--   - lista de palavras e de funcoes perigosas ampliada (DoS e I/O de arquivo);
--   - bloqueio de generate_series e amplificadores de linhas, no lugar do
--     statement_timeout que nao funciona de dentro da funcao;
--   - limite de 2000 chars na consulta;
--   - assinatura, SECURITY DEFINER e grants inalterados: so service_role tem
--     EXECUTE, entao nenhum cliente perde acesso e nenhum deploy depende desta
--     migration.
--
-- Fora de escopo (decisao de arquitetura, nao DDL mecanica): fazer a consulta
-- rodar sob RLS do usuario. SET ROLE nao e permitido dentro de SECURITY
-- DEFINER ("cannot set parameter role within security-definer function",
-- verificado localmente), entao isso exige trocar o dono da funcao por um
-- papel sem BYPASSRLS e passar o user_id — muda o contrato com ask-crm.
-- Hoje o isolamento entre usuarios e garantido no edge (sql-guard.ts).
--
-- ROLLBACK: recriar a versao anterior a partir de
--   supabase/migrations/20260720000016_harden_execute_readonly_query.sql

CREATE OR REPLACE FUNCTION public.execute_readonly_query(query_text text)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  result json;
  consulta text;
  sem_literais text;
BEGIN
  consulta := trim(coalesce(query_text, ''));

  IF length(consulta) = 0 OR length(consulta) > 2000 THEN
    RAISE EXCEPTION 'Query size out of bounds';
  END IF;

  IF consulta !~* '^select\s' THEN
    RAISE EXCEPTION 'Only SELECT queries are allowed';
  END IF;

  -- Dollar-quoting permitiria esconder texto das guardas abaixo.
  IF consulta ~ '\$' THEN
    RAISE EXCEPTION 'Dollar-quoted strings are not allowed';
  END IF;

  -- Guardas sobre a consulta sem literais de texto.
  sem_literais := regexp_replace(rtrim(consulta, ';'), '''[^'']*''', '''''', 'g');

  IF sem_literais ~ ';' THEN
    RAISE EXCEPTION 'Multiple statements are not allowed';
  END IF;

  IF sem_literais ~ '--' OR sem_literais ~ '/\*' THEN
    RAISE EXCEPTION 'SQL comments are not allowed';
  END IF;

  IF sem_literais ~* '\y(insert|update|delete|drop|alter|create|truncate|grant|revoke|copy|call|do|vacuum|analyze|cluster|listen|notify|reindex|refresh|lock)\y' THEN
    RAISE EXCEPTION 'Query contains forbidden keywords';
  END IF;

  IF sem_literais ~* '\y(pg_sleep|pg_sleep_for|pg_sleep_until|dblink|dblink_exec|lo_import|lo_export|pg_read_file|pg_read_binary_file|pg_ls_dir|pg_stat_file|query_to_xml|pg_logical_emit_message|generate_series|generate_subscripts|repeat|random|setseed)\y' THEN
    RAISE EXCEPTION 'Query contains forbidden functions';
  END IF;

  -- Case-insensitive: era este o bug que deixava 'FROM AUTH.USERS' passar.
  IF sem_literais ~* '(auth\.|pg_|information_schema|supabase_|vault\.|storage\.|extensions\.|graphql\.)' THEN
    RAISE EXCEPTION 'Access to system schemas is not allowed';
  END IF;

  EXECUTE 'SELECT coalesce(json_agg(row_to_json(t)), ''[]''::json) FROM ('
    || rtrim(consulta, ';') || ') t'
    INTO result;

  RETURN result;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.execute_readonly_query(text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.execute_readonly_query(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.execute_readonly_query(text) FROM authenticated;
GRANT EXECUTE ON FUNCTION public.execute_readonly_query(text) TO service_role;

COMMENT ON FUNCTION public.execute_readonly_query(text) IS
  'SELECT unico, sem comentarios, sem dollar-quoting, sem schemas internos, sem funcoes de I/O/DoS; sem generate_series nem amplificadores de linhas; guardas case-insensitive aplicadas fora dos literais; EXECUTE apenas para service_role. Limite de tempo so e possivel via statement_timeout do papel chamador.';
