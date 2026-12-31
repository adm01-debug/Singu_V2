CREATE OR REPLACE FUNCTION public.fn_gestao_com_segundo_fator()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.has_role(auth.uid(), 'manager'::public.app_role)
      OR (public.has_role(auth.uid(), 'admin'::public.app_role) AND coalesce(auth.jwt()->>'aal', '') = 'aal2')
$function$
