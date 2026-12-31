CREATE OR REPLACE FUNCTION public.search_by_cnae(p_cnae text, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, nome_crm text, cnpj text, cnae text, cidade text, uf text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    c.cnpj,
    public.empresa_cnae(c.id),
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
  AND public.empresa_cnae(c.id) LIKE '%' || p_cnae || '%'
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$
