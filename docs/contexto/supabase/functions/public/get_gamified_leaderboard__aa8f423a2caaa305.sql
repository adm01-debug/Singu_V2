CREATE OR REPLACE FUNCTION public.get_gamified_leaderboard(p_days integer DEFAULT 30)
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
    'leaderboard', (
      SELECT jsonb_agg(row_to_json(x) ORDER BY x.posicao)
      FROM (
        SELECT
          ROW_NUMBER() OVER (ORDER BY t.score DESC) as posicao,
          t.id,
          t.name,
          t.interacoes,
          t.novos_clientes,
          t.score,
          CASE ROW_NUMBER() OVER (ORDER BY t.score DESC)
            WHEN 1 THEN 'MEDALHA-OURO' WHEN 2 THEN 'MEDALHA-PRATA' WHEN 3 THEN 'MEDALHA-BRONZE' ELSE '' END as medalha
        FROM (
          SELECT
            s.id,
            s.name,
            COUNT(i.id) as interacoes,
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true
               AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL) as novos_clientes,
            ROUND(COUNT(i.id)::numeric
              + (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true
                   AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10, 0) as score
          FROM users s
          LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id
            AND i.created_at >= now() - (p_days || ' days')::interval
          GROUP BY s.id, s.name
        ) t
      ) x
    )
  ) INTO result;
  RETURN result;
END;
$function$
