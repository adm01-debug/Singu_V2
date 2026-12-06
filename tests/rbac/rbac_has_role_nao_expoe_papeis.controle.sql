-- Controle do ambiente: confirma, com a RLS ligada e SEM nenhuma policy de admin, que a persona lê só a
-- própria linha. Se o controle derrubar algo e a persona ainda ler linha alheia, a persona não está
-- submetida à RLS e nenhum veredito deste arquivo vale. Não cria nem depende de has_role (roda com a
-- fixture crua, antes de o cenário ser montado).
DROP POLICY IF EXISTS "Admins can view all roles" ON public.user_roles;
DROP POLICY IF EXISTS user_roles_auth_select ON public.user_roles;

-- A policy de admin NAO e criada aqui. Criar uma policy que chama has_role_interno antes de a funcao
-- existir faz o primeiro planejamento da RLS (feito por um backend que ja viu "permission denied") ser
-- rejeitado e adotar em definitivo o ramo da propria linha: as rodadas davam alheios=t com um
-- authenticated sem EXECUTE na funcao. Quem monta a policy de admin e o runner, depois da migration.


-- Consulta DIRETA (a mesma que o app faz), nao em bloco DO: dentro de DO a leitura pelo dono
-- esconde a RLS e o controle daria falso verde.
BEGIN;
SET LOCAL ROLE persona;
SELECT set_config('request.jwt.claim.sub', '11111111-1111-1111-1111-111111111111', true) \g /dev/null
SELECT count(DISTINCT user_id) = 1 AS controle_p,
       count(DISTINCT user_id) FILTER (WHERE user_id <> '11111111-1111-1111-1111-111111111111') = 0 AS controle_a
  FROM public.user_roles \gset
\if :controle_p
\else
  \echo 'CONTROLE: persona nao le a propria linha (RLS/ambiente invalido)'
  \quit 3
\endif
\if :controle_a
\else
  \echo 'CONTROLE: persona leu linha alheia sem nenhuma policy de admin (RLS nao esta valendo)'
  \quit 3
\endif
ROLLBACK;