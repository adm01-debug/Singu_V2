CREATE OR REPLACE FUNCTION public.get_stats_by_city(p_cidade text, p_uf text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'cidade', p_cidade,
    'uf', p_uf,
    'empresas', (SELECT COUNT(*) FROM (SELECT c.id, c.status, public.empresa_cidade(c.id) AS cidade, public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE LOWER(x.cidade) = LOWER(p_cidade) AND (p_uf IS NULL OR x.uf = p_uf)),
    'empresas_ativas', (SELECT COUNT(*) FROM (SELECT c.id, c.status, public.empresa_cidade(c.id) AS cidade, public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE LOWER(x.cidade) = LOWER(p_cidade) AND (p_uf IS NULL OR x.uf = p_uf) AND x.status = 'ativo'),
    'clientes_ativados', (
      SELECT COUNT(*) FROM customers cu 
      JOIN companies c ON c.id = cu.company_id 
      WHERE LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade) AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf) AND cu.cliente_ativado = true AND cu.deleted_at IS NULL
    ),
    'valor_total', (
      SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu 
      JOIN companies c ON c.id = cu.company_id 
      WHERE LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade) AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf) AND cu.deleted_at IS NULL
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
