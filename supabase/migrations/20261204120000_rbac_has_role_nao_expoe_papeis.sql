-- SEG-RBAC: `has_role` é SECURITY DEFINER e era executável por `authenticated`. O corpo aceita
-- qualquer `_user_id` quando o chamador é admin, mas — o que importa aqui — devolve `true` para o
-- próprio usuário sempre que ele tem o papel pedido. Como a função roda como owner, ela contornava a
-- RLS de `user_roles`, que libera só a PRÓPRIA linha: qualquer conta logada perguntava
-- `has_role(<uuid meu>, 'admin')` para cada uuid que conhecesse e descobria papéis alheios.
--
-- Correção: a verificação passa a ser função INTERNA, sem EXECUTE para anon/authenticated — quem a
-- usa são as policies (que rodam como owner e não precisam do grant), as edges via service_role e o
-- corpo de `compute_attribution`, que é DEFINER. `has_role(uuid, app_role)` vira SECURITY INVOKER,
-- aceita apenas o próprio usuário e devolve false para qualquer outro, inclusive admin.
--
-- `user_roles` segue exposta a `authenticated` (a allowlist de RPC e a RLS da tabela não mudam):
-- quem tem papel continua vendo a própria linha, mas não consegue mais perguntar por outra conta.

CREATE OR REPLACE FUNCTION public.has_role_interno(_user_id uuid, _role app_role)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN _user_id IS NULL THEN false
    -- Sem JWT (service_role, jobs, RPC interna): responde sobre o alvo. Quem chama aqui nao e
    -- `authenticated` (sem EXECUTE para ele), entao nao ha o que vazar; o ELSE abaixo exigiria um
    -- uid que nao existe e negaria a decisao de admin tomada por rotina.
    WHEN (SELECT auth.uid()) IS NULL THEN EXISTS (
      SELECT 1 FROM public.user_roles AS target_role
      WHERE target_role.user_id = _user_id AND target_role.role = _role
    )
    WHEN _user_id = (SELECT auth.uid()) THEN EXISTS (
      SELECT 1 FROM public.user_roles AS ur
      WHERE ur.user_id = _user_id AND ur.role = _role
    )
    ELSE EXISTS (
      SELECT 1 FROM public.user_roles AS caller_role
      WHERE caller_role.user_id = (SELECT auth.uid())
        AND caller_role.role = 'admin'::public.app_role
    ) AND EXISTS (
      SELECT 1 FROM public.user_roles AS target_role
      WHERE target_role.user_id = _user_id AND target_role.role = _role
    )
  END
$function$;

REVOKE ALL ON FUNCTION public.has_role_interno(uuid, app_role) FROM PUBLIC, anon, authenticated;
-- `authenticated` precisa de EXECUTE: a condicao de uma policy e avaliada com o privilegio de QUEM
-- CONSULTA (nao com o dono da tabela), e sem o grant a policy inteira falha com "permission denied",
-- derrubando qualquer SELECT em user_roles. O que impede a chamada direta pela API e `has_role` ser
-- INVOKER e so responder sobre o proprio chamador; `has_role_interno` responde sobre o alvo (visao
-- de admin) e so deve ser alcancavel por policy, nunca pelo PostgREST.
GRANT EXECUTE ON FUNCTION public.has_role_interno(uuid, app_role) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY INVOKER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT _user_id IS NOT NULL
     AND _user_id = (SELECT auth.uid())
     AND EXISTS (
       SELECT 1 FROM public.user_roles AS ur
       WHERE ur.user_id = _user_id AND ur.role = _role
     )
$function$;

REVOKE ALL ON FUNCTION public.has_role(uuid, app_role) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_role(uuid, app_role) TO authenticated, service_role;
-- As policies de `user_roles` que davam visão total ao admin passam a chamar a função interna:
-- `authenticated` não tem EXECUTE nela e quem avalia a condição é o dono da tabela, então o veredito
-- continua o mesmo para o admin. O `user_roles_auth_select` tem de ser reescrito: ele chamava
-- `has_role`, que agora é invoker e devolveria false para o admin, escondendo papéis de terceiros de
-- quem é admin. "Admins can view all roles" só existe em alguns ambientes, daí o `IF EXISTS`.
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'user_roles'
      AND policyname = 'user_roles_auth_select'
  ) THEN
    ALTER POLICY user_roles_auth_select ON public.user_roles
      USING ((user_id = (SELECT auth.uid())) OR public.has_role_interno((SELECT auth.uid()), 'admin'::public.app_role));
  END IF;
  IF EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'user_roles'
      AND policyname = 'Admins can view all roles'
  ) THEN
    ALTER POLICY "Admins can view all roles" ON public.user_roles
      USING (public.has_role_interno((SELECT auth.uid()), 'admin'::public.app_role));
  END IF;
END $$;
