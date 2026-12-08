CREATE OR REPLACE FUNCTION public.get_geographic_analysis()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_result JSONB;
BEGIN
  SELECT jsonb_build_object(
    'by_state', (
      SELECT jsonb_object_agg(state, cnt)
      FROM (
        SELECT 
          COALESCE(
            (SELECT estado FROM company_addresses ca WHERE ca.company_id = c.id AND ca.id = public.empresa_endereco_id(c.id) LIMIT 1),
            'Não informado'
          ) as state,
          COUNT(*) as cnt
        FROM companies c
        WHERE c.deleted_at IS NULL AND c.status = 'ativo'
        GROUP BY 1
        ORDER BY cnt DESC
      ) sub
    ),
    'top_cities', (
      SELECT jsonb_agg(jsonb_build_object('city', city, 'state', state, 'count', cnt))
      FROM (
        SELECT 
          ca.cidade as city,
          ca.estado as state,
          COUNT(*) as cnt
        FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id
        WHERE c.deleted_at IS NULL AND c.status = 'ativo'
          AND ca.id = public.empresa_endereco_id(c.id)
        GROUP BY ca.cidade, ca.estado
        ORDER BY cnt DESC
        LIMIT 20
      ) sub
    ),
    'coverage_summary', jsonb_build_object(
      'total_states', (
        SELECT COUNT(DISTINCT ca.estado) FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id WHERE c.deleted_at IS NULL
      ),
      'total_cities', (
        SELECT COUNT(DISTINCT cidade) FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id WHERE c.deleted_at IS NULL
      ),
      'companies_with_address', (
        SELECT COUNT(DISTINCT company_id) FROM company_addresses
      )
    )
  ) INTO v_result;
  
  RETURN v_result;
END;
$function$
