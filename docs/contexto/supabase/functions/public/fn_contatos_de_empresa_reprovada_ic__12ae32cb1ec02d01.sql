CREATE OR REPLACE FUNCTION public.fn_contatos_de_empresa_reprovada_ic()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT c.id
  FROM public.contacts c
  JOIN public.companies co ON co.id = c.company_id
  WHERE co.ic_reprovada_em IS NOT NULL;
$function$
