-- Administrador apaga com o segundo fator, nas tabelas da lista.
--
-- Ã‰ um aviso, e nÃ£o uma recusa em silÃªncio, para a tela nÃ£o dizer que apagou sem ter apagado. Vale para a API.
-- As funÃ§Ãµes do banco e o servidor seguem iguais, e quem nÃ£o Ã© administrador tambÃ©m: as regras de cada tabela nÃ£o mudam.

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
    'activity_feed', 'alert_rules', 'automations', 'badges', 'cadence_enrollments', 'carrier_qualification_config', 'churn_predictions',
    'cnaes', 'commission_rules', 'commissions', 'companies', 'company_addresses', 'company_cadences', 'company_emails',
    'company_phones', 'company_rfm_scores', 'company_stakeholder_map', 'connection_anomalies', 'connection_configs',
    'connection_quotas', 'contact_behavior', 'contact_business_context', 'contact_decision_making', 'contact_influence',
    'contact_metaprograms', 'contact_personality', 'contact_rapport_strategy', 'coop_sistemas', 'crm_objection_intelligence',
    'custom_reports', 'customer_ownership_history', 'customer_rotation_state', 'customer_sdr_history', 'customers',
    'data_quality_audits', 'data_retention_policies', 'deal_competitors', 'deal_velocity_analysis', 'disc_templates', 'embedding_configs',
    'entity_relationships', 'feature_flags', 'grupos_economicos', 'incoming_webhook_dlq', 'incoming_webhooks',
    'interaction_templates', 'lead_sources', 'loss_reasons', 'lux_webhook_config', 'meetings', 'password_reset_requests',
    'permissions', 'portfolio_settings', 'products', 'proposals', 'relationship_score_history', 'reminders',
    'rodizio_distribuicao_staging', 'role_permissions', 'sales_cadences', 'scheduled_visits', 'sdr_alert_history',
    'sdr_closer_assignments', 'sentiment_annotations', 'sla_rules', 'sla_violations', 'smart_segments',
    'suggested_life_events', 'supplier_qualification_config', 'system_config', 'territories', 'territory_assignments',
    'trigger_templates', 'trigger_types', 'user_badges', 'user_goals', 'user_roles', 'users'
  ] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS trg_apagar_exige_segundo_fator ON public.%I', t);
    EXECUTE format('CREATE TRIGGER trg_apagar_exige_segundo_fator BEFORE DELETE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.fn_apagar_exige_segundo_fator()', t);
  END LOOP;
END $gatilhos$;

RESET lock_timeout;

-- DOWN MIGRATION (manual): DROP FUNCTION IF EXISTS public.fn_apagar_exige_segundo_fator() CASCADE;  -- leva sÃ³ os gatilhos acima
