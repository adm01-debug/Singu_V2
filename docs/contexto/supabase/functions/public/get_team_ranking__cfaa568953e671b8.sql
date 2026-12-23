CREATE OR REPLACE FUNCTION public.get_team_ranking(p_period_start date DEFAULT (date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone))::date, p_period_end date DEFAULT CURRENT_DATE, p_metric text DEFAULT 'interactions'::text)
 RETURNS TABLE(rank integer, user_id uuid, user_name text, metric_value bigint, delta_vs_avg numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  WITH metrics AS (
    SELECT 
      p.id as uid,
      p.full_name as uname,
      CASE p_metric
        WHEN 'interactions' THEN (
          SELECT COUNT(*) FROM interactions i 
          WHERE i.user_id = p.id AND i.created_at::date BETWEEN p_period_start AND p_period_end
        )
        WHEN 'companies' THEN (
          SELECT COUNT(*) FROM companies c 
          WHERE c.user_id = p.id AND c.created_at::date BETWEEN p_period_start AND p_period_end
        )
        ELSE (
          SELECT COUNT(*) FROM interactions i 
          WHERE i.user_id = p.id AND i.created_at::date BETWEEN p_period_start AND p_period_end
        )
      END as valor
    FROM profiles p
    WHERE p.id IN (SELECT DISTINCT interactions.user_id FROM interactions WHERE created_at >= NOW() - interval '90 days')
  ),
  avg_metric AS (
    SELECT AVG(m.valor)::numeric as avg_val FROM metrics m WHERE metric_value > 0
  )
  SELECT 
    ROW_NUMBER() OVER (ORDER BY m.valor DESC)::int as rank,
    m.uid,
    m.uname,
    m.valor,
    ROUND((m.valor - a.avg_val) / NULLIF(a.avg_val, 0) * 100, 2) as delta_vs_avg
  FROM metrics m
  CROSS JOIN avg_metric a
  WHERE m.valor > 0
  ORDER BY m.valor DESC;
END;
$function$
