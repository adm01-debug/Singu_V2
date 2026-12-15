CREATE OR REPLACE FUNCTION public.fn_evento_cadastro_em_carga()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  SELECT lower(coalesce(current_setting('app.bulk_import_mode', true), '')) IN ('true', 'on', '1');
$function$
