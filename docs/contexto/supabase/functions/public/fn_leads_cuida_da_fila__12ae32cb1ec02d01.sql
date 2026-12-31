CREATE OR REPLACE FUNCTION public.fn_leads_cuida_da_fila()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT coalesce(public.has_role(auth.uid(), 'manager'::public.app_role)
    OR (public.has_role(auth.uid(), 'admin'::public.app_role) AND auth.jwt()->>'aal' = 'aal2'), false)
$function$
