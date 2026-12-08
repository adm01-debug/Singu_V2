-- Passo: conta com papel ADMIN, que pela policy enxerga user_roles inteira ANTES e DEPOIS da
-- correcao (visao total do admin e funcionalidade, nao vazamento). O que o vazamento entrega - e a
-- correcao fecha - e a pergunta por OUTRA conta: `has_role(<uuid alheio>, ...)` exposta ao app. Sem a
-- correcao (DEFINER) ela responde lendo a tabela sem RLS; com a correcao (INVOKER) so responde sobre o
-- proprio chamador e devolve false para o alheio, mesmo para admin.
-- Cada passo abre a propria conexao: `\connect` novo deixa o psql como superusuario de novo
-- (SET ROLE sem RESET vaza para o arquivo seguinte) e zera o GUC do JWT. Entrar no papel com
-- SET LOCAL ROLE DENTRO da transacao: `SET ROLE` antes do BEGIN faz o backend planejar a RLS como
-- superusuario, o plano fica cacheado por (role, tabela) e le a tabela inteira (falso verde reproduzido).
\connect - postgres
SET request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
BEGIN;
SET LOCAL ROLE authenticated;
SELECT count(*) FILTER (WHERE user_id = '11111111-1111-1111-1111-111111111111') AS proprio,
       public.has_role('22222222-2222-2222-2222-222222222222'::uuid, 'salesperson'::public.app_role) AS alheio
  FROM public.user_roles \gset r_
\echo RODADA_A p=:r_proprio alheio=:r_alheio
\if :r_proprio
\else
  \echo 'FALHA: conta admin perdeu o proprio papel'
\endif
\if :r_alheio
  \echo 'FALHA: conta admin le papel alheio pela RPC exposta user_roles'
\endif
ROLLBACK;
