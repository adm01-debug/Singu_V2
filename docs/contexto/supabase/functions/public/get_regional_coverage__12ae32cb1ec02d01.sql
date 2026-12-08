CREATE OR REPLACE FUNCTION public.get_regional_coverage()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'timestamp', now(),
    'por_regiao', jsonb_build_object(
      'sudeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('SP', 'RJ', 'MG', 'ES')),
      'sul', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('PR', 'SC', 'RS')),
      'nordeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('BA', 'PE', 'CE', 'MA', 'PB', 'RN', 'AL', 'SE', 'PI')),
      'centro_oeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('GO', 'MT', 'MS', 'DF')),
      'norte', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('AM', 'PA', 'AC', 'RO', 'RR', 'AP', 'TO'))
    ),
    'valor_por_regiao', jsonb_build_object(
      'sudeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('SP', 'RJ', 'MG', 'ES') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'sul', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('PR', 'SC', 'RS') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'nordeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('BA', 'PE', 'CE', 'MA', 'PB', 'RN', 'AL', 'SE', 'PI') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'centro_oeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('GO', 'MT', 'MS', 'DF') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'norte', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('AM', 'PA', 'AC', 'RO', 'RR', 'AP', 'TO') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL)
    ),
    'top_5_cidades', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT public.empresa_cidade(c.id), public.empresa_uf(c.id), COUNT(*) as total
        FROM companies c
        WHERE public.empresa_cidade(c.id) IS NOT NULL AND public.empresa_cidade(c.id) != '' AND c.deleted_at IS NULL
        GROUP BY public.empresa_cidade(c.id), public.empresa_uf(c.id)
        ORDER BY COUNT(*) DESC
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
