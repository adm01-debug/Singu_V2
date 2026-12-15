-- VEND-220: os KPIs de ganhos/perdidos em compute_revops_kpis sempre davam 0.
--
-- Causa: a funcao contava em audit_log com (new_data->>'category') = 'won'/'lost',
-- mas deal_forecasts_category_check aceita apenas commit/best_case/pipeline/omitted.
-- Nenhuma linha de audit_log de deal_forecasts podia ter esses valores, entao
-- won_count, lost_count, win_rate e sql_to_won_rate saiam 0 para sempre — e o
-- painel de RevOps (src/hooks/useRevOps.ts) exibia "taxa de vitoria 0%".
--
-- Correcao: contar em public.deals pela fonte canonica do proprio repo
-- (status 'ganho'/'perdido' + closed_at), como em 20261011130000_report_payload_contracts.sql
-- e 20261207192000_funcoes_metricas_alertas_interacao.sql. Os sinonimos 'won'/'lost'
-- existem no CHECK, por isso entram tambem. won_value passa a cair para SUM(deals.valor)
-- quando forecast_periods nao tem realizado lancado.
--
-- Idempotente: CREATE OR REPLACE com o corpo final, mesma assinatura e security.
CREATE OR REPLACE FUNCTION public.compute_revops_kpis(_user_id uuid, _period_start date, _period_end date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  _mql_count INT := 0;
  _sql_count INT := 0;
  _opp_count INT := 0;
  _won_count INT := 0;
  _lost_count INT := 0;
  _won_value NUMERIC := 0;
  _won_value_deals NUMERIC := 0;
  _open_pipeline NUMERIC := 0;
  _quota NUMERIC := 0;
  _avg_cycle NUMERIC := 0;
BEGIN
  IF auth.uid() IS NULL OR auth.uid() <> _user_id THEN
    RAISE EXCEPTION 'Forbidden';
  END IF;

  SELECT COUNT(*) INTO _mql_count
  FROM public.mql_classifications
  WHERE user_id = _user_id
    AND status = 'mql'
    AND created_at::date BETWEEN _period_start AND _period_end;

  SELECT COUNT(*) INTO _sql_count
  FROM public.mql_classifications
  WHERE user_id = _user_id
    AND status = 'sql'
    AND created_at::date BETWEEN _period_start AND _period_end;

  -- Opportunities (deal_forecasts as proxy)
  SELECT COUNT(*) INTO _opp_count
  FROM public.deal_forecasts
  WHERE user_id = _user_id
    AND created_at::date BETWEEN _period_start AND _period_end;

  -- Won deals via forecast_periods (actual_won_amount) when present
  SELECT COALESCE(SUM(actual_won_amount), 0), COALESCE(SUM(quota_amount), 0)
  INTO _won_value, _quota
  FROM public.forecast_periods
  WHERE user_id = _user_id
    AND period_start >= _period_start
    AND period_end <= _period_end;

  SELECT COALESCE(SUM(forecasted_amount), 0)
  INTO _open_pipeline
  FROM public.deal_forecasts
  WHERE user_id = _user_id
    AND category IN ('commit','best_case','pipeline');

  -- VEND-220: ganhos e perdidos vem de public.deals (audit_log nunca teve esses valores)
  SELECT COUNT(*), COALESCE(SUM(valor), 0)
  INTO _won_count, _won_value_deals
  FROM public.deals
  WHERE user_id = _user_id
    AND status IN ('ganho', 'won')
    AND closed_at IS NOT NULL
    AND closed_at::date BETWEEN _period_start AND _period_end;

  SELECT COUNT(*) INTO _lost_count
  FROM public.deals
  WHERE user_id = _user_id
    AND status IN ('perdido', 'lost')
    AND closed_at IS NOT NULL
    AND closed_at::date BETWEEN _period_start AND _period_end;

  -- Sem realizado lancado em forecast_periods, usa o valor fechado nos negocios ganhos
  IF _won_value = 0 AND _won_value_deals > 0 THEN
    _won_value := _won_value_deals;
  END IF;

  RETURN jsonb_build_object(
    'mql_count', _mql_count,
    'sql_count', _sql_count,
    'opp_count', _opp_count,
    'won_count', _won_count,
    'lost_count', _lost_count,
    'won_value', _won_value,
    'open_pipeline', _open_pipeline,
    'quota', _quota,
    'mql_to_sql_rate', CASE WHEN _mql_count > 0 THEN ROUND((_sql_count::numeric / _mql_count) * 100, 2) ELSE 0 END,
    'sql_to_opp_rate', CASE WHEN _sql_count > 0 THEN ROUND((_opp_count::numeric / _sql_count) * 100, 2) ELSE 0 END,
    'sql_to_won_rate', CASE WHEN _sql_count > 0 THEN ROUND((_won_count::numeric / _sql_count) * 100, 2) ELSE 0 END,
    'win_rate', CASE WHEN (_won_count + _lost_count) > 0 THEN ROUND((_won_count::numeric / (_won_count + _lost_count)) * 100, 2) ELSE 0 END,
    'pipeline_coverage', CASE WHEN _quota > 0 THEN ROUND((_open_pipeline / _quota), 2) ELSE 0 END,
    'quota_attainment', CASE WHEN _quota > 0 THEN ROUND((_won_value / _quota) * 100, 2) ELSE 0 END,
    'avg_cycle_days', _avg_cycle,
    'period_start', _period_start,
    'period_end', _period_end
  );
END;
$function$;

-- ─────────────── Grants ───────────────
-- Sem chamador de app nem cron: EXECUTE revogado de anon e authenticated.
-- Produção já está assim (has_function_privilege = false para os dois, 2026-12-15).
REVOKE EXECUTE ON FUNCTION public.compute_revops_kpis(uuid, date, date) FROM anon;
GRANT EXECUTE ON FUNCTION public.compute_revops_kpis(uuid, date, date) TO authenticated;
