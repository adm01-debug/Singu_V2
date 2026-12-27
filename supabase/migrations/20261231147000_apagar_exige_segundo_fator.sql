-- Administrador só apaga com o segundo fator, nas tabelas em que ainda apagava sem ele.
--
-- Aviso em vez de silêncio: sem isto a tela diria que apagou, e nada teria acontecido. Vale para quem apaga direto pela API.
-- As funções do banco e o servidor seguem iguais, e quem não é administrador também: as regras de cada tabela não mudam.

SET lock_timeout TO '5s';

CREATE OR REPLACE FUNCTION public.fn_apagar_exige_segundo_fator()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $fn$
BEGIN
  IF current_user = 'authenticated' AND coalesce(auth.jwt()->>'aal', '') <> 'aal2' AND public.has_role(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'Para apagar, o administrador precisa entrar com o segundo fator' USING ERRCODE = '42501';
  END IF;
  RETURN NULL;
END;
$fn$;
REVOKE ALL ON FUNCTION public.fn_apagar_exige_segundo_fator() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_apagar_exige_segundo_fator() TO service_role;

DO $gatilhos$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'activity_feed', 'alert_rules', 'cadence_enrollments', 'churn_predictions', 'commissions', 'company_addresses',
    'company_cadences', 'company_emails', 'company_phones', 'company_rfm_scores', 'company_stakeholder_map',
    'connection_anomalies', 'connection_configs', 'connection_quotas', 'contact_behavior', 'contact_business_context',
    'contact_decision_making', 'contact_influence', 'contact_metaprograms', 'contact_personality', 'contact_rapport_strategy',
    'coop_sistemas', 'crm_objection_intelligence', 'custom_reports', 'customer_ownership_history', 'customer_rotation_state',
    'customer_sdr_history', 'data_quality_audits', 'data_retention_policies', 'deal_velocity_analysis', 'disc_templates',
    'embedding_configs', 'entity_relationships', 'feature_flags', 'incoming_webhook_dlq', 'incoming_webhooks',
    'interaction_templates', 'lux_webhook_config', 'meetings', 'password_reset_requests', 'permissions', 'portfolio_settings',
    'proposals', 'relationship_score_history', 'reminders', 'rodizio_distribuicao_staging', 'role_permissions',
    'scheduled_visits', 'sdr_alert_history', 'sdr_closer_assignments', 'sentiment_annotations', 'sla_violations',
    'smart_segments', 'suggested_life_events', 'system_config', 'territories', 'territory_assignments', 'trigger_templates',
    'user_badges', 'user_goals', 'user_roles'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_apagar_exige_segundo_fator ON public.%I', t);
    EXECUTE format('CREATE TRIGGER trg_apagar_exige_segundo_fator BEFORE DELETE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fn_apagar_exige_segundo_fator()', t);
  END LOOP;
END $gatilhos$;

RESET lock_timeout;

-- DOWN MIGRATION (manual): DROP FUNCTION IF EXISTS public.fn_apagar_exige_segundo_fator() CASCADE;  -- leva só os gatilhos acima
