-- Fecha o acesso de anon/authenticated a funcoes de diagnostico e de teste em public.
--
-- ESTADO: escrita na branch, NAO APLICADA em producao. Decisao do dono (DDL/grant em producao).
--
-- Contexto (consulta em pg_proc, 2026-12-09):
--   * plpgsql_check* e plpgsql_profiler* (17 funcoes, extensao plpgsql_check instalada em public):
--     EXECUTE para `anon` e `authenticated`. Qualquer visitante, sem login, consegue chamar
--     /rest/v1/rpc/plpgsql_check_function e ler o corpo/avisos de qualquer funcao, ou ligar o
--     profiler (plpgsql_check_profiler, plpgsql_profiler_reset_all).
--   * seed_test_data(): EXECUTE para `authenticated`. Bloqueia por dentro quando ha auth.uid(),
--     mas nao tem motivo para ficar exposta.
--   * coop003_exec(text): EXECUTE para `authenticated`. Unico chamador no repositorio e a edge
--     function coop003-executor, que usa SERVICE_ROLE_KEY (supabase/functions/coop003-executor/index.ts:53).
--
-- Nenhuma tela do app chama estas funcoes (grep em src/, supabase/functions/, scripts/, e2e/, tests/
-- em 2026-12-09; types.ts nao conta). Nada e apagado e nenhum corpo e alterado.
--
-- Mantidas de proposito: singu_insert/update/delete/query exigem auth.uid() e uma lista de tabelas
-- permitidas dentro da propria funcao; sao uma interface em uso por integracoes externas.
--
-- Idempotente: avalia o catalogo atual; funcao ja sem grant sai sem efeito; funcao inexistente
-- (banco novo sem a extensao) nem entra no laco.
--
-- Rollback (por funcao, a partir dos NOTICE 'revogada: <assinatura>' do log desta execucao):
--   GRANT EXECUTE ON FUNCTION public.<nome>(<tipos>) TO anon, authenticated;

SET LOCAL lock_timeout = '5s';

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
        p.proname LIKE 'plpgsql\_check%'
        OR p.proname LIKE 'plpgsql\_profiler%'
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
END $$;
