CREATE OR REPLACE FUNCTION public.get_alerts_report(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'resumo', jsonb_build_object(
      'criados', (SELECT COUNT(*) FROM alerts WHERE created_at >= now() - (p_days || ' days')::interval),
      'resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - (p_days || ' days')::interval),
      'pendentes', (SELECT COUNT(*) FROM alerts WHERE COALESCE(status, 'pending') NOT IN ('actioned', 'dismissed'))
    ),
    'por_prioridade', (
      SELECT jsonb_object_agg(COALESCE(priority, 'normal'), cnt)
      FROM (SELECT priority, COUNT(*) as cnt FROM alerts WHERE COALESCE(status, 'pending') NOT IN ('actioned', 'dismissed') GROUP BY priority) t
    ),
    'por_tipo', (
      SELECT jsonb_object_agg(COALESCE(type, 'outro'), cnt)
      FROM (SELECT type, COUNT(*) as cnt FROM alerts WHERE COALESCE(status, 'pending') NOT IN ('actioned', 'dismissed') GROUP BY type) t
    ),
    'recentes', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT a.id, a.type, a.message, a.priority, c.nome_crm, a.created_at
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        WHERE COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed')
        ORDER BY a.created_at DESC
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
