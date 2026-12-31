CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$
