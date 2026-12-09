-- Conserta duas RPCs que hoje falham para qualquer usuario comum.
--
-- ESTADO: escrita na branch, NAO APLICADA em producao. Decisao do dono (DDL em producao).
-- Nenhuma das duas esta versionada em supabase/migrations: a definicao vive so no banco.
--
-- 1) predict_churn(p_contact_id)
--    Defeitos (conferidos em pg_proc/pg_policies em 2026-12-09):
--      a) INSERT em churn_predictions nao informa user_id, que e NOT NULL sem default -> erro 23502;
--      b) churn_predictions so tem politica de escrita para admin e service_role; a funcao e SECURITY
--         INVOKER, entao o UPDATE (is_current = false) e o INSERT de um vendedor tambem seriam barrados pela RLS.
--    Correcao: SECURITY DEFINER (a porta de entrada continua sendo assert_contact_access, que valida o
--    acesso do chamador ao contato), grava user_id = dono do contato (ou o proprio chamador) e fixa o search_path.
--
-- 2) update_goal_progress(p_goal_id, p_new_value)
--    Defeito: assert_goal_access consulta sales_goals, mas a funcao opera em user_goals -> toda meta
--    pessoal e recusada como "nao pertence ao usuario". Correcao: assert_user_goal_access (user_goals)
--    e update_goal_progress passa a usa-la. assert_goal_access nao muda (continua valendo para sales_goals).
--
-- Idempotente (CREATE OR REPLACE). Os grants existentes sao mantidos; anon continua sem EXECUTE.
--
-- Rollback:
--   ALTER FUNCTION public.predict_churn(uuid) SECURITY INVOKER;
--   -- e recriar update_goal_progress trocando a chamada para public.assert_goal_access(p_goal_id);
--   DROP FUNCTION IF EXISTS public.assert_user_goal_access(uuid);

SET LOCAL lock_timeout = '5s';

CREATE OR REPLACE FUNCTION public.assert_user_goal_access(p_goal_id uuid)
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF auth.uid() IS NOT NULL AND p_goal_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM user_goals WHERE id = p_goal_id AND user_id = auth.uid()) THEN
    RAISE EXCEPTION 'Unauthorized: goal % does not belong to the current user', p_goal_id
      USING ERRCODE = 'insufficient_privilege';
  END IF;
END;
$function$;

REVOKE ALL ON FUNCTION public.assert_user_goal_access(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assert_user_goal_access(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.update_goal_progress(p_goal_id uuid, p_new_value numeric)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_goal user_goals%ROWTYPE;
  v_achieved boolean;
BEGIN
  PERFORM public.assert_user_goal_access(p_goal_id);
  SELECT * INTO v_goal FROM user_goals WHERE id = p_goal_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('error', 'Meta não encontrada');
  END IF;
  v_achieved := p_new_value >= v_goal.target_value;
  UPDATE user_goals
     SET current_value = p_new_value,
         is_achieved = v_achieved,
         achieved_at = CASE WHEN v_achieved AND NOT v_goal.is_achieved THEN NOW() ELSE achieved_at END,
         updated_at = NOW()
   WHERE id = p_goal_id;
  RETURN jsonb_build_object('goal_id', p_goal_id, 'new_value', p_new_value, 'achieved', v_achieved);
END;
$function$;

CREATE OR REPLACE FUNCTION public.predict_churn(p_contact_id uuid)
RETURNS TABLE(contact_id uuid, churn_probability numeric, risk_level character varying, risk_factors jsonb, recommended_actions text[], confidence_level numeric)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_churn_prob DECIMAL(5,2) := 0;
  v_risk_level VARCHAR(20);
  v_risk_factors JSONB := '{}';
  v_actions TEXT[] := ARRAY[]::TEXT[];
  v_confidence DECIMAL(5,2) := 50;
  v_days_since_contact INTEGER;
  v_interaction_count INTEGER;
  v_avg_sentiment DECIMAL(5,2);
  v_relationship_score INTEGER;
  v_recency_risk DECIMAL(5,2) := 0;
  v_frequency_risk DECIMAL(5,2) := 0;
  v_sentiment_risk DECIMAL(5,2) := 0;
  v_engagement_risk DECIMAL(5,2) := 0;
  v_company_id UUID;
  v_user_id UUID;
BEGIN
  -- Porta de entrada: o chamador precisa ter acesso ao contato (a funcao grava como DEFINER).
  PERFORM public.assert_contact_access(p_contact_id);

  SELECT EXTRACT(DAY FROM NOW() - MAX(i.created_at))::INTEGER INTO v_days_since_contact
    FROM interactions i WHERE i.contact_id = p_contact_id;
  v_recency_risk := CASE
    WHEN v_days_since_contact IS NULL THEN 90 WHEN v_days_since_contact > 90 THEN 90
    WHEN v_days_since_contact > 60 THEN 70 WHEN v_days_since_contact > 30 THEN 50
    WHEN v_days_since_contact > 14 THEN 30 ELSE 10 END;

  SELECT COUNT(*) INTO v_interaction_count
    FROM interactions i WHERE i.contact_id = p_contact_id AND i.created_at > NOW() - INTERVAL '90 days';
  v_frequency_risk := CASE
    WHEN v_interaction_count = 0 THEN 90 WHEN v_interaction_count < 3 THEN 70
    WHEN v_interaction_count < 6 THEN 50 WHEN v_interaction_count < 10 THEN 30 ELSE 10 END;

  SELECT AVG(CASE WHEN i.sentiment = 'positive' THEN 10 WHEN i.sentiment = 'neutral' THEN 50
                  WHEN i.sentiment = 'negative' THEN 90 ELSE 50 END)::DECIMAL(5,2)
    INTO v_avg_sentiment
    FROM interactions i WHERE i.contact_id = p_contact_id AND i.created_at > NOW() - INTERVAL '90 days';
  v_sentiment_risk := COALESCE(v_avg_sentiment, 50);

  SELECT COALESCE(c.relationship_score, 50), c.company_id, COALESCE(c.user_id, auth.uid())
    INTO v_relationship_score, v_company_id, v_user_id
    FROM contacts c WHERE c.id = p_contact_id;
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'contato % sem responsavel para gravar a previsao', p_contact_id USING ERRCODE = '22004';
  END IF;
  v_engagement_risk := 100 - COALESCE(v_relationship_score, 50);

  v_churn_prob := (v_recency_risk * 0.30 + v_frequency_risk * 0.25 + v_sentiment_risk * 0.25 + v_engagement_risk * 0.20);
  v_risk_level := CASE
    WHEN v_churn_prob >= 80 THEN 'critical' WHEN v_churn_prob >= 60 THEN 'high'
    WHEN v_churn_prob >= 40 THEN 'medium' ELSE 'low' END;

  v_risk_factors := jsonb_build_object(
    'recency', jsonb_build_object('score', v_recency_risk, 'days_since_contact', v_days_since_contact),
    'frequency', jsonb_build_object('score', v_frequency_risk, 'interactions_90d', v_interaction_count),
    'sentiment', jsonb_build_object('score', v_sentiment_risk, 'avg_sentiment', v_avg_sentiment),
    'engagement', jsonb_build_object('score', v_engagement_risk, 'relationship_score', v_relationship_score));

  IF v_recency_risk >= 70 THEN v_actions := array_append(v_actions, 'Fazer contato imediato - cliente sem interação há muito tempo'); END IF;
  IF v_frequency_risk >= 70 THEN v_actions := array_append(v_actions, 'Aumentar frequência de touchpoints'); END IF;
  IF v_sentiment_risk >= 70 THEN v_actions := array_append(v_actions, 'Identificar e resolver insatisfações'); END IF;
  IF v_engagement_risk >= 70 THEN v_actions := array_append(v_actions, 'Reengajar com conteúdo ou oferta especial'); END IF;
  IF array_length(v_actions, 1) IS NULL THEN
    v_actions := ARRAY['Manter relacionamento ativo com contatos periódicos'];
  END IF;

  v_confidence := LEAST(50 + (v_interaction_count * 5), 95);

  UPDATE churn_predictions SET is_current = false WHERE churn_predictions.contact_id = p_contact_id;
  INSERT INTO churn_predictions (
    contact_id, user_id, company_id, churn_probability, confidence_level, risk_level,
    recency_factor, frequency_factor, engagement_factor, sentiment_factor, risk_factors, recommended_actions
  ) VALUES (
    p_contact_id, v_user_id, v_company_id, v_churn_prob, v_confidence, v_risk_level,
    v_recency_risk, v_frequency_risk, v_engagement_risk, v_sentiment_risk, v_risk_factors, v_actions
  );

  RETURN QUERY SELECT p_contact_id, v_churn_prob, v_risk_level, v_risk_factors, v_actions, v_confidence;
END;
$function$;

REVOKE ALL ON FUNCTION public.predict_churn(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.predict_churn(uuid) TO authenticated, service_role;
