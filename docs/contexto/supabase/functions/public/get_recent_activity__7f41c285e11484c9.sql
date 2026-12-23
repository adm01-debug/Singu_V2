CREATE OR REPLACE FUNCTION public.get_recent_activity(p_hours integer DEFAULT 24)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_horas', p_hours,
    'interacoes', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT i.id, i.type, i.channel, c.nome_crm, s.name as vendedor, i.created_at
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        LEFT JOIN users s ON s.id = i.usuario_responsavel_id
        WHERE i.created_at >= now() - (p_hours || ' hours')::interval
        ORDER BY i.created_at DESC
        LIMIT 20
      ) t
    ),
    'empresas_novas', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT c2.id, c2.nome_crm, public.empresa_cidade(c2.id) AS cidade, public.empresa_uf(c2.id) AS uf, c2.created_at
        FROM companies c2
        WHERE created_at >= now() - (p_hours || ' hours')::interval AND deleted_at IS NULL
        ORDER BY created_at DESC
        LIMIT 10
      ) t
    ),
    'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - (p_hours || ' hours')::interval)
  ) INTO result;
  
  RETURN result;
END;
$function$
