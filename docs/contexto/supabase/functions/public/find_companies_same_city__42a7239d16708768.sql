CREATE OR REPLACE FUNCTION public.find_companies_same_city(p_company_id uuid, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, nome_crm text, endereco text, cidade text, uf text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  ref_cidade text;
  ref_uf text;
BEGIN
  SELECT public.empresa_cidade(p_company_id), public.empresa_uf(p_company_id) INTO ref_cidade, ref_uf;
  
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    public.empresa_logradouro(c.id),
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
  AND c.id != p_company_id
  AND LOWER(public.empresa_cidade(c.id)) = LOWER(ref_cidade)
  AND public.empresa_uf(c.id) = ref_uf
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$
