CREATE OR REPLACE FUNCTION public.get_heatmap_by_uf()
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
    'por_uf', (
      SELECT jsonb_object_agg(COALESCE(uf, 'N/I'), total)
      FROM (
        SELECT x.uf, COUNT(*) as total
        FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x
        GROUP BY x.uf
      ) t
    ),
    'valor_por_uf', (
      SELECT jsonb_object_agg(COALESCE(uf, 'N/I'), valor)
      FROM (
        SELECT public.empresa_uf(c.id) AS uf, COALESCE(SUM(cu.valor_total_compras), 0) as valor
        FROM companies c
        LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        WHERE c.deleted_at IS NULL
        GROUP BY public.empresa_uf(c.id)
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
