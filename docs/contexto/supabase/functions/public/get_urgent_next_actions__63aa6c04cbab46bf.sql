CREATE OR REPLACE FUNCTION public.get_urgent_next_actions(p_vendedor_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'followups_atrasados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date), COALESCE(i.resumo, i.assunto),
               EXTRACT(DAY FROM now() - COALESCE(i.data_followup, i.follow_up_date))::int as dias_atraso
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true AND COALESCE(i.data_followup, i.follow_up_date) < now()
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT p_limit
      ) t
    ),
    'alertas_urgentes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT a.id, a.type, a.message, c.nome_crm
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        LEFT JOIN customers cu ON cu.company_id = a.company_id
        WHERE COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed') AND a.priority = 'high'
        AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
        LIMIT p_limit
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
