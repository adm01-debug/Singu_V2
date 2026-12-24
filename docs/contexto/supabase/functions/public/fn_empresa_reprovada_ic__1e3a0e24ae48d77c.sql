CREATE OR REPLACE FUNCTION public.fn_empresa_reprovada_ic(p_company_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_company_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.companies co
    WHERE co.id = p_company_id AND co.ic_reprovada_em IS NOT NULL
  );
$function$
