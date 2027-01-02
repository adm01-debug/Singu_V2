-- Volta de 20261224190000_fator_x_resumo_institucional.
-- A ida cria a funcao de resumo institucional, libera para visitante sem login (chave anon) e depois a derruba no
-- fim do proprio arquivo. A volta devolve o estado anterior: nenhuma funcao com esse nome.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
BEGIN
  IF to_regprocedure('public.fator_x_resumo_institucional()') IS NULL THEN
    RETURN;
  END IF;
  REVOKE ALL ON FUNCTION public.fator_x_resumo_institucional() FROM PUBLIC, anon, authenticated;
END $g$;

DROP FUNCTION IF EXISTS public.fator_x_resumo_institucional();

COMMIT;
