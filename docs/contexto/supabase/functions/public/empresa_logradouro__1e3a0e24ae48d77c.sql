CREATE OR REPLACE FUNCTION public.empresa_logradouro(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT ca.logradouro::text FROM company_addresses ca
  WHERE ca.company_id = p_company_id AND ca.logradouro IS NOT NULL
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$
