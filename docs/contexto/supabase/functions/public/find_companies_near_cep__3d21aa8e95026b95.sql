CREATE OR REPLACE FUNCTION public.find_companies_near_cep(p_cep_prefix text, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, nome_crm text, cep text, endereco text, cidade text, uf text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    public.empresa_cep(c.id),
    public.empresa_logradouro(c.id),
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
  AND public.empresa_cep(c.id) LIKE p_cep_prefix || '%'
  ORDER BY public.empresa_cep(c.id), c.nome_crm
  LIMIT p_limit;
END;
$function$
