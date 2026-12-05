-- Passo: conta SEM papel cadastrado. Nenhuma policy vale para ela, logo nao le nada.
-- Cada passo abre a propria conexao: `\connect` novo deixa o psql como superusuario de novo
-- (SET ROLE sem RESET vaza para o arquivo seguinte) e zera o GUC do JWT.
\connect - postgres
SET request.jwt.claim.sub = '44444444-4444-4444-4444-444444444444';
BEGIN;
SET LOCAL ROLE authenticated;
SELECT count(*) > 0 AS linhas FROM public.user_roles \gset r_
\echo RODADA_C linhas=:r_linhas
\if :r_linhas
  \echo 'FALHA: conta sem papel le linhas de user_roles'
\endif
ROLLBACK;
