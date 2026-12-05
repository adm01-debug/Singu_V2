-- Passo: conta com papel simples (salesperson). Nunca le papel de outra conta: o ramo de admin da
-- policy e falso para ela, antes e depois da correcao.
-- Cada passo abre a propria conexao: `\connect` novo deixa o psql como superusuario de novo
-- (SET ROLE sem RESET vaza para o arquivo seguinte) e zera o GUC do JWT.
\connect - postgres
SET request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
BEGIN;
SET LOCAL ROLE authenticated;
SELECT count(*) FILTER (WHERE user_id = '22222222-2222-2222-2222-222222222222') AS proprio,
       count(*) FILTER (WHERE user_id <> '22222222-2222-2222-2222-222222222222') > 0 AS alheios
  FROM public.user_roles \gset r_
\echo RODADA_B p=:r_proprio alheios=:r_alheios
\if :r_proprio
\else
  \echo 'FALHA: conta de papel simples perdeu o proprio papel'
\endif
\if :r_alheios
  \echo 'FALHA: conta de papel simples le papel alheio pela RPC exposta user_roles'
\endif
ROLLBACK;
