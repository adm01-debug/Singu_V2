-- REGISTRO, NAO MIGRATION NOVA: esta versao ja esta aplicada em producao (pgxfvjmuubtbowutlide) e nao existia em nenhum arquivo do repositorio.
-- O conteudo abaixo foi copiado do proprio registro do banco, para que reconstruir o banco do zero chegue ao mesmo estado.
-- Aplicar num banco novo reproduz o que a producao ja tem; nao muda a producao.

{"SET LOCAL lock_timeout = '5s';

DO $$
DECLARE
  r record;
  v_total int := 0;
BEGIN
  FOR r IN
    SELECT p.oid::regprocedure AS assinatura
    FROM pg_proc p
    WHERE p.pronamespace = 'public'::regnamespace
      AND (
        p.proname LIKE 'plpgsql\\_check%'
        OR p.proname LIKE 'plpgsql\\_profiler%'
        OR p.proname IN ('seed_test_data', 'coop003_exec')
      )
      AND (
        has_function_privilege('anon', p.oid, 'EXECUTE')
        OR has_function_privilege('authenticated', p.oid, 'EXECUTE')
      )
  LOOP
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', r.assinatura);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', r.assinatura);
    v_total := v_total + 1;
    RAISE NOTICE 'revogada: %', r.assinatura;
  END LOOP;
  RAISE NOTICE 'funcoes de diagnostico/teste revogadas: %', v_total;
END $$;"}
