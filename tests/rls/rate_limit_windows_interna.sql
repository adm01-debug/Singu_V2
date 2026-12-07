-- Contrato de rate_limit_windows: tabela interna do limitador persistente.
-- Invariantes:
--   1. anon e authenticated nao tem grant (nem select, nem escrita) na tabela;
--   2. existe policy declarando o acesso do service_role (gate rls-coverage exige >= 1 policy);
--   3. service_role tem grant e le/escreve a tabela.
\set ON_ERROR_STOP on

BEGIN;

DO $test$
DECLARE
  v_cmd text;
  v_rls boolean;
BEGIN
  IF has_table_privilege('anon', 'public.rate_limit_windows', 'select') THEN
    RAISE EXCEPTION 'anon consegue ler rate_limit_windows';
  END IF;
  IF has_table_privilege('authenticated', 'public.rate_limit_windows', 'select') THEN
    RAISE EXCEPTION 'authenticated consegue ler rate_limit_windows';
  END IF;
  IF has_table_privilege('authenticated', 'public.rate_limit_windows', 'insert') THEN
    RAISE EXCEPTION 'authenticated consegue escrever rate_limit_windows';
  END IF;

  SELECT cmd INTO v_cmd
    FROM pg_policies
   WHERE schemaname = 'public' AND tablename = 'rate_limit_windows'
     AND policyname = 'rate_limit_windows_service_only'
     AND 'service_role' = ANY (roles);
  IF v_cmd IS NULL THEN
    RAISE EXCEPTION 'policy rate_limit_windows_service_only ausente';
  END IF;

  IF NOT has_table_privilege('service_role', 'public.rate_limit_windows', 'select') THEN
    RAISE EXCEPTION 'service_role perdeu o grant de leitura';
  END IF;

  SELECT relrowsecurity INTO v_rls
    FROM pg_class WHERE oid = 'public.rate_limit_windows'::regclass;
  IF v_rls IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'RLS desligada em rate_limit_windows';
  END IF;
END
$test$;

ROLLBACK;