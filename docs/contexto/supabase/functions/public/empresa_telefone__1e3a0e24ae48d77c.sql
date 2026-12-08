CREATE OR REPLACE FUNCTION public.empresa_telefone(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT cp.numero::text FROM company_phones cp
  WHERE cp.company_id = p_company_id AND cp.numero IS NOT NULL
  ORDER BY cp.is_primary DESC NULLS LAST, cp.is_whatsapp DESC NULLS LAST,
           cp.updated_at DESC NULLS LAST, cp.id
  LIMIT 1
$function$
