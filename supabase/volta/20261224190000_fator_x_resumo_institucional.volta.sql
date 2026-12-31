-- Volta de 20261224190000_fator_x_resumo_institucional.
-- A ida cria a funcao de resumo institucional e a libera para visitante sem login (chave anon). A ida ainda a
-- derruba no fim; a funcao so existe onde ela nao chegou ao DROP. Por isso a volta trata os dois estados:
-- se a funcao existe, ela volta a valer so para quem entrou; se nao existe, nao ha o que desfazer.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $g$
BEGIN
  IF to_regprocedure('public.fator_x_resumo_institucional()') IS NULL THEN
    RETURN;
  END IF;
  REVOKE ALL ON FUNCTION public.fator_x_resumo_institucional() FROM PUBLIC, anon;
  GRANT EXECUTE ON FUNCTION public.fator_x_resumo_institucional() TO authenticated, service_role;
END $g$;

COMMIT;
