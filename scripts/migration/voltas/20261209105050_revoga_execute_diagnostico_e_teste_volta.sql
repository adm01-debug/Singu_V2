-- Volta da 20261209105050_revoga_execute_diagnostico_e_teste.sql (E180 - registro de versao ja aplicada).
-- So registro; nao execute. A ida revogou EXECUTE de PUBLIC, anon e authenticated nas funcoes de
-- diagnostico/teste (plpgsql_check%, plpgsql_profiler%, seed_test_data, coop003_exec) e deu
-- EXECUTE a service_role. O desfazer devolve o que valia antes: EXECUTE para PUBLIC/anon/authenticated.
SET lock_timeout TO '5s';
DO $e180_volta$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure AS assinatura
    FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND (
        p.proname LIKE 'plpgsql\_check%'
        OR p.proname LIKE 'plpgsql\_profiler%'
        OR p.proname IN ('seed_test_data', 'coop003_exec')
      )
  LOOP
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO PUBLIC, anon, authenticated', r.assinatura);
  END LOOP;
END $e180_volta$;
