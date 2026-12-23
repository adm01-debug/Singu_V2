CREATE OR REPLACE FUNCTION public.get_pending_notifications(p_vendedor_id integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'timestamp', now(),
    'followups_hoje', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.resumo, i.assunto), COALESCE(i.data_followup, i.follow_up_date)
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date)::date = CURRENT_DATE
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT 10
      ) t
    ),
    'followups_atrasados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date), EXTRACT(DAY FROM now() - COALESCE(i.data_followup, i.follow_up_date))::int as dias_atraso
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date) < CURRENT_DATE
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT 10
      ) t
    ),
    'alertas_urgentes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT a.id, a.type, a.message, c.nome_crm
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        JOIN customers cu ON cu.company_id = a.company_id
        WHERE cu.vendedor_id = p_vendedor_id
        AND COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed')
        AND a.priority = 'high'
        LIMIT 5
      ) t
    ),
    'clientes_sem_contato_30d', (
      SELECT COUNT(*)
      FROM customers cu
      JOIN companies c ON c.id = cu.company_id
      WHERE cu.vendedor_id = p_vendedor_id
      AND cu.cliente_ativado = true
      AND cu.deleted_at IS NULL
      AND NOT EXISTS (
        SELECT 1 FROM interactions i 
        WHERE i.company_id = cu.company_id 
        AND i.created_at >= now() - interval '30 days'
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
