-- Volta de 20261224190000_fator_x_resumo_institucional.
-- A ida troca a funcao e passa a permitir visitante sem login. A volta devolve a mesma funcao sem o acesso
-- de visitante: e o unico ponto que realmente muda para o atacante. O corpo fica, porque o dado nao muda.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

REVOKE ALL ON FUNCTION public.fator_x_resumo_institucional() FROM anon;
GRANT EXECUTE ON FUNCTION public.fator_x_resumo_institucional() TO authenticated;

COMMIT;
