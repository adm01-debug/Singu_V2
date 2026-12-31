CREATE OR REPLACE FUNCTION public.fn_tenho_papel()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$ SELECT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid()) $function$
