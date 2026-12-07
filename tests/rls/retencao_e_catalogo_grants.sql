-- Guarda dos objetos que o gate de cobertura de RLS ignora por desenho
-- (scripts/migration/verify/rls-coverage.sql exclui 'zz\_%' e '\_%').
-- Classe : GUARD (CI: psql -v ON_ERROR_STOP=1 -f tests/rls/retencao_e_catalogo_grants.sql)
-- Saída  : 0 = ok; exceção = regressão.
\set ON_ERROR_STOP on

\echo 'TEST: zz_rt_pol com RLS, policy e sem escrita de authenticated'
DO $$
BEGIN
  IF to_regclass('public.zz_rt_pol') IS NULL THEN
    RAISE NOTICE 'ok (tabela ausente neste ambiente)';
    RETURN;
  END IF;
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.zz_rt_pol'::regclass) THEN
    RAISE EXCEPTION 'zz_rt_pol sem RLS habilitada';
  END IF;
  IF (SELECT count(*) FROM pg_policy WHERE polrelid = 'public.zz_rt_pol'::regclass) = 0 THEN
    RAISE EXCEPTION 'zz_rt_pol sem nenhuma policy';
  END IF;
  IF has_table_privilege('authenticated', 'public.zz_rt_pol', 'INSERT')
     OR has_table_privilege('authenticated', 'public.zz_rt_pol', 'UPDATE')
     OR has_table_privilege('authenticated', 'public.zz_rt_pol', 'DELETE') THEN
    RAISE EXCEPTION 'zz_rt_pol: authenticated voltou a ter escrita';
  END IF;
  RAISE NOTICE 'ok';
END $$;

\echo 'TEST: _stg_pac_nums sem privilégio de authenticated'
DO $$
BEGIN
  IF to_regclass('public._stg_pac_nums') IS NULL THEN
    RAISE NOTICE 'ok (tabela ausente neste ambiente)';
    RETURN;
  END IF;
  IF has_table_privilege('authenticated', 'public._stg_pac_nums', 'SELECT')
     OR has_table_privilege('authenticated', 'public._stg_pac_nums', 'INSERT')
     OR has_table_privilege('authenticated', 'public._stg_pac_nums', 'UPDATE')
     OR has_table_privilege('authenticated', 'public._stg_pac_nums', 'DELETE') THEN
    RAISE EXCEPTION '_stg_pac_nums: privilégio de staging voltou para authenticated';
  END IF;
  RAISE NOTICE 'ok';
END $$;

\echo 'TEST: trigger_templates sem policy de escrita aberta (true) para authenticated/public'
DO $$
DECLARE offenders text;
BEGIN
  IF to_regclass('public.trigger_templates') IS NULL THEN
    RAISE NOTICE 'ok (tabela ausente neste ambiente)';
    RETURN;
  END IF;
  SELECT string_agg(policyname, ', ') INTO offenders
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'trigger_templates'
    AND ('authenticated' = ANY (roles) OR 'public' = ANY (roles))
    AND cmd IN ('ALL', 'INSERT', 'UPDATE', 'DELETE')
    AND coalesce(qual, 'true') = 'true'
    AND coalesce(with_check, 'true') = 'true';
  IF offenders IS NOT NULL THEN
    RAISE EXCEPTION 'trigger_templates: policy de escrita sem filtro: %', offenders;
  END IF;
  RAISE NOTICE 'ok';
END $$;
