CREATE OR REPLACE FUNCTION public.fn_vendas_meu_vendedor()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  select sp.id from public.salespeople sp
   where sp.auth_user_id = (select auth.uid())
   order by sp.is_active desc, sp.created_at
   limit 1
$function$
