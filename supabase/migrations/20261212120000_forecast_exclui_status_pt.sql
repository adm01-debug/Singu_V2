-- VEND-229: o forecast do pipeline contava negócio GANHO como aberto.
-- deals.status foi padronizado em português ('ganho'/'perdido'), mas o filtro da
-- RPC continuava em inglês ('won'/'lost') — nenhum negócio casava, e fechar um
-- negócio AUMENTAVA o forecast. 'won'/'lost' continuam aceitos: são o legado que
-- src/lib/dealClosing.ts trata como fechados.
CREATE OR REPLACE FUNCTION public.get_weighted_forecast(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT COALESCE(jsonb_agg(row_to_json(t) ORDER BY t.stage), '[]'::jsonb)
  FROM (
    SELECT pipeline_stage AS stage,
           COUNT(*)::int AS count,
           COALESCE(SUM(valor), 0)::numeric AS total_value,
           COALESCE(AVG(probabilidade), 0)::numeric AS probability,
           COALESCE(SUM(valor * probabilidade / 100.0), 0)::numeric AS weighted_value
    FROM deals
    WHERE user_id = p_user_id
      AND COALESCE(status, '') NOT IN ('ganho', 'perdido', 'won', 'lost')
    GROUP BY pipeline_stage
  ) t;
$function$;

REVOKE ALL ON FUNCTION public.get_weighted_forecast(uuid) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_weighted_forecast(uuid) TO authenticated, service_role;
