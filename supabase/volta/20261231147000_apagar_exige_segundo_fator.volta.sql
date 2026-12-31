-- Volta de 20261231147000_apagar_exige_segundo_fator.
-- A ida cria a funcao de gatilho que exige segundo fator para apagar. Os 76 gatilhos que a usam nasceram na
-- 20261231130000. Para rodar sozinha, esta volta derruba os gatilhos que apontam para a funcao e depois a funcao.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
DECLARE
  r record;
BEGIN
  IF to_regprocedure('public.fn_apagar_exige_segundo_fator()') IS NULL THEN
    RETURN;
  END IF;
  FOR r IN
    SELECT c.relname AS tabela, g.tgname AS gatilho
      FROM pg_trigger g
      JOIN pg_class c ON c.oid = g.tgrelid
     WHERE NOT g.tgisinternal
       AND g.tgfoid = 'public.fn_apagar_exige_segundo_fator()'::regprocedure
  LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS %I ON public.%I', r.gatilho, r.tabela);
  END LOOP;
END $g$;

DROP FUNCTION IF EXISTS public.fn_apagar_exige_segundo_fator();

COMMIT;
