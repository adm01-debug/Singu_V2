-- Passo: has_role e a funcao EXPOSTA ao app. Sem a correcao ela e DEFINER e responde sobre
-- qualquer conta; com a correcao (INVOKER) so responde sobre o proprio chamador, mesmo para admin.
-- Cada passo abre a propria conexao: `\connect` novo deixa o psql como superusuario de novo
-- (SET ROLE sem RESET vaza para o arquivo seguinte) e zera o GUC do JWT.
\connect - postgres
SET request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
BEGIN;
SET LOCAL ROLE authenticated;
SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role) AS proprio,
       public.has_role('22222222-2222-2222-2222-222222222222'::uuid, 'salesperson'::public.app_role) AS alheio
       \gset r_
\echo RODADA_D proprio=:r_proprio alheio=:r_alheio
\if :r_alheio
  \echo 'FALHA: has_role responde sobre o papel de outra conta'
\endif
ROLLBACK;
