-- Política de admin: com a migração ela chama has_role_interno (a versão corrigida troca a chamada
-- nesta mesma policy); sem a migração chama a has_role antiga. Criada DEPOIS da função e DEPOIS da
-- policy user_roles_auth_select, senão o OR de auth_select sozinho não reproduz o vazamento.
-- Policies e grants de user_roles que dependem de public.has_role (aplicar sempre depois da função).
-- Com a correção, `has_role` é INVOKER e só responde sobre o próprio chamador; o admin só enxerga as
-- linhas alheias se a policy de admin chamar a verificação interna (`has_role_interno`). Por isso a
-- policy é criada aqui, DEPOIS da função, e não junto da fixture.
DROP POLICY IF EXISTS "Admins can view all roles" ON public.user_roles;
CREATE POLICY "Admins can view all roles" ON public.user_roles
  FOR SELECT TO authenticated, persona
  USING (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
GRANT EXECUTE ON FUNCTION public.has_role(uuid, public.app_role) TO authenticated, persona;
