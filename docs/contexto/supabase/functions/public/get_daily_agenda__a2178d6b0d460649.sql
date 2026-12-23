CREATE OR REPLACE FUNCTION public.get_daily_agenda(p_vendedor_id integer DEFAULT NULL::integer, p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'data', p_date,
    'vendedor_id', p_vendedor_id,
    'followups_agendados', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.data_followup)
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date) AS data_followup, COALESCE(i.resumo, i.assunto) AS resumo, i.channel
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date)::date = p_date
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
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
        LIMIT 5
      ) t
    ),
    'followups_atrasados', (
      SELECT COUNT(*) FROM interactions i
      LEFT JOIN customers cu ON cu.company_id = i.company_id
      WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true AND COALESCE(i.data_followup, i.follow_up_date) < p_date
      AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
