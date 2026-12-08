CREATE OR REPLACE FUNCTION public.empresa_cnae(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT cn.cnae_codigo::text FROM company_cnaes cn
  WHERE cn.company_id = p_company_id
  ORDER BY cn.is_principal DESC NULLS LAST, cn.updated_at DESC NULLS LAST,
           cn.created_at DESC NULLS LAST, cn.id
  LIMIT 1
$function$
