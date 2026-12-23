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
$function$
