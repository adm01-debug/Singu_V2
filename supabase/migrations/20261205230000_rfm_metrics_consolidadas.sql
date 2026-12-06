-- DA-1: produtor das métricas RFM consolidadas (public.rfm_metrics).
-- O painel RFMSegmentDashboard lê public.rfm_metrics, mas nada escrevia nela:
-- rfm-analyzer grava análise por contato em rfm_analysis e o painel ficava
-- sempre vazio. Esta função agrega rfm_analysis no período e grava a linha.
-- Reversão: DROP FUNCTION public.recalcular_rfm_metrics(uuid); o painel volta
-- ao estado vazio, sem perda de dados de análise por contato.

CREATE OR REPLACE FUNCTION public.recalcular_rfm_metrics(
  _user_id uuid DEFAULT NULL,
  _periodo text DEFAULT 'monthly'
)
RETURNS integer
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
DECLARE
  _owner uuid := COALESCE(_user_id, auth.uid());
  _inicio date;
  _fim date;
  _gravadas integer := 0;
  _u uuid;
BEGIN
  IF _owner IS NULL THEN
    RAISE EXCEPTION 'usuário RFM não informado' USING ERRCODE = '22004';
  END IF;
  -- Chamada de trigger roda como SECURITY DEFINER: current_user é o dono da
  -- função, não o cliente, então não dá para checar aqui. A autorização do
  -- caminho direto é provada pelo próprio INSERT/UPDATE em rfm_metrics, que
  -- passa pela RLS da tabela (auth.uid() = user_id).
  IF _periodo NOT IN ('daily', 'weekly', 'monthly', 'quarterly') THEN
    RAISE EXCEPTION 'período RFM inválido: %', _periodo USING ERRCODE = '22023';
  END IF;

  _fim := current_date;
  _inicio := CASE _periodo
    WHEN 'daily' THEN _fim
    WHEN 'weekly' THEN date_trunc('week', _fim)::date
    WHEN 'quarterly' THEN date_trunc('quarter', _fim)::date
    ELSE date_trunc('month', _fim)::date
  END;

  FOR _u IN
    SELECT DISTINCT a.user_id FROM public.rfm_analysis a
    WHERE (_user_id IS NOT NULL AND a.user_id = _owner)
       OR (_user_id IS NULL AND a.user_id = _owner)
  LOOP
    INSERT INTO public.rfm_metrics (
      user_id, period_start, period_end, period_type,
      champions_count, loyal_count, potential_loyalist_count, recent_customers_count,
      promising_count, needing_attention_count, about_to_sleep_count, at_risk_count,
      cant_lose_count, hibernating_count, lost_count,
      total_contacts_analyzed, average_rfm_score, average_monetary_value, total_revenue,
      segment_transitions
    )
    SELECT
      _u, _inicio, _fim, _periodo,
      count(*) FILTER (WHERE a.segment = 'champions'),
      count(*) FILTER (WHERE a.segment = 'loyal_customers'),
      count(*) FILTER (WHERE a.segment = 'potential_loyalists'),
      count(*) FILTER (WHERE a.segment = 'recent_customers'),
      count(*) FILTER (WHERE a.segment = 'promising'),
      count(*) FILTER (WHERE a.segment = 'needing_attention'),
      count(*) FILTER (WHERE a.segment = 'about_to_sleep'),
      count(*) FILTER (WHERE a.segment = 'at_risk'),
      count(*) FILTER (WHERE a.segment = 'cant_lose'),
      count(*) FILTER (WHERE a.segment = 'hibernating'),
      count(*) FILTER (WHERE a.segment = 'lost'),
      count(*),
      round(avg(a.total_score)::numeric, 2),
      round(avg(a.total_monetary_value)::numeric, 2),
      coalesce(sum(a.total_monetary_value), 0),
      coalesce(jsonb_object_agg(a.segment, a.qtd), '{}'::jsonb)
    FROM (
      SELECT d.segment, d.total_score, d.total_monetary_value, d.user_id,
             count(*) OVER (PARTITION BY d.segment) AS qtd
      FROM public.rfm_analysis d
      WHERE d.user_id = _u AND d.analyzed_at::date BETWEEN _inicio AND _fim
    ) a
    GROUP BY a.user_id
    ON CONFLICT (user_id, period_start, period_end, period_type) DO UPDATE SET
      champions_count = EXCLUDED.champions_count,
      loyal_count = EXCLUDED.loyal_count,
      potential_loyalist_count = EXCLUDED.potential_loyalist_count,
      recent_customers_count = EXCLUDED.recent_customers_count,
      promising_count = EXCLUDED.promising_count,
      needing_attention_count = EXCLUDED.needing_attention_count,
      about_to_sleep_count = EXCLUDED.about_to_sleep_count,
      at_risk_count = EXCLUDED.at_risk_count,
      cant_lose_count = EXCLUDED.cant_lose_count,
      hibernating_count = EXCLUDED.hibernating_count,
      lost_count = EXCLUDED.lost_count,
      total_contacts_analyzed = EXCLUDED.total_contacts_analyzed,
      average_rfm_score = EXCLUDED.average_rfm_score,
      average_monetary_value = EXCLUDED.average_monetary_value,
      total_revenue = EXCLUDED.total_revenue,
      segment_transitions = EXCLUDED.segment_transitions;
    _gravadas := _gravadas + 1;
  END LOOP;

  RETURN _gravadas;
END;
$$;

REVOKE ALL ON FUNCTION public.recalcular_rfm_metrics(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.recalcular_rfm_metrics(uuid, text) TO authenticated, service_role;

-- Garante que a consolidação roda logo depois da análise de contato ser gravada.
CREATE OR REPLACE FUNCTION public.trg_rfm_analysis_consolida()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  PERFORM public.recalcular_rfm_metrics(NEW.user_id, 'monthly');
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.trg_rfm_analysis_consolida() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS rfm_analysis_consolida_metrics ON public.rfm_analysis;
CREATE TRIGGER rfm_analysis_consolida_metrics
AFTER INSERT OR UPDATE OF recency_score, frequency_score, monetary_score, total_monetary_value, segment
ON public.rfm_analysis
FOR EACH ROW
EXECUTE FUNCTION public.trg_rfm_analysis_consolida();