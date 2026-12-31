-- Volta de 20261231147000_apagar_exige_segundo_fator.
-- A ida cria a funcao de gatilho que exige segundo fator para apagar. Os gatilhos em si nasceram na 20261231130000.
-- A volta so tem efeito junto com a volta da 20261231130000, que derruba os gatilhos. Aqui a funcao fica, porque
-- gatilho que a use pode existir em qualquer tabela e derrubar a funcao antes dos gatilhos travaria o banco.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
BEGIN
  IF to_regprocedure('public.fn_apagar_exige_segundo_fator()') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: fn_apagar_exige_segundo_fator nao existe';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_trigger WHERE tgfoid = 'public.fn_apagar_exige_segundo_fator()'::regprocedure AND NOT tgisinternal) THEN
    RAISE EXCEPTION 'desfazer recusado: ainda ha gatilho usando a funcao; rode antes a volta da 20261231130000';
  END IF;
END $g$;

DROP FUNCTION IF EXISTS public.fn_apagar_exige_segundo_fator();

DROP TRIGGER IF EXISTS trg_apagar_exige_segundo_fator ON public.companies;

COMMIT;
