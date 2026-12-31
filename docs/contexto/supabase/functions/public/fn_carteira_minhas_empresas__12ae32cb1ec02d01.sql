CREATE OR REPLACE FUNCTION public.fn_carteira_minhas_empresas()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT c.company_id
    FROM public.customers c
   WHERE c.vendedor_id = public.fn_usuario_app_id()
     AND c.deleted_at IS NULL
     AND c.company_id IS NOT NULL
  UNION
  SELECT p.company_id
    FROM public.carteira_protecoes p
   WHERE p.vendedor_id = public.fn_usuario_app_id()
     AND p.encerrada_em IS NULL
     AND p.company_id IS NOT NULL
$function$
