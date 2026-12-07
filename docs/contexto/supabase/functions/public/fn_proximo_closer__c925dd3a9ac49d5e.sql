CREATE OR REPLACE FUNCTION public.fn_proximo_closer(p_customer_id uuid)
 RETURNS integer
 LANGUAGE sql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT public.fn_proximo_closer(p_customer_id, '{}'::integer[]);
$function$
