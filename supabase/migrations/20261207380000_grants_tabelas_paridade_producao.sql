-- Recupera os GRANT de tabela que existem em producao e o replay perdia.
--
-- 69 objetos de public tem, em producao, privilegios de DML para authenticated que o banco
-- reconstruido nao tem - e 68 deles TEM policy de RLS liberando authenticated no replay.
-- Sem o grant a policy nao basta: PostgREST devolve 'permission denied for table' (42501),
-- entao as telas de auditoria, filas, webhooks, webauthn/devices e configuracoes param.
-- Os grants foram perdidos quando as tabelas foram recriadas nas migrations de paridade.
--
-- pipeline_stage_transitions fica de fora: em producao tem GRANT para authenticated, mas aqui a
-- policy publica usa qual=true e a guarda check-rls-coverage.sql (regra 3) recusa essa combinacao
-- por ser leitura inter-tenant. Paridade de grant nao pode reabrir gap de RLS.
--
-- Recupera exatamente as letras de DML de producao; MAINTAIN (m) fica de fora de proposito
-- por nao ser usado por nenhum caminho do app. Nao altera producao - ja existe la.
-- Idempotente: repetir GRANT nao tem efeito.

GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.crm_consent_audit_logs TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.badges TO authenticated;
GRANT SELECT ON TABLE public.login_attempts TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.life_events_history TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.incoming_webhooks TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.connection_test_logs TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.cnaes TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.user_known_devices TO authenticated;
GRANT INSERT, SELECT, DELETE ON TABLE public.behavioral_profile_regen_queue TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.system_health_snapshots TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.crm_automation_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.system_alerts TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.notification_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.nurturing_executions TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.sequence_send_log TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.contact_cadence_audit TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.incoming_webhook_dlq TO authenticated;
GRANT UPDATE, DELETE ON TABLE public.rfm_history TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.contact_time_analysis_audit TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.sdr_alert_history TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.estados TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.lead_score_recompute_queue TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.access_security_settings TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.connection_anomalies TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.contact_preferences_audit TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.redistribution_log TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.sequence_events TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.schema_drift_alerts TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.ai_recommendation_audit_logs TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.sla_rules TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.access_blocked_log TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.grupos_economicos TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.device_login_notifications TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.company_cnaes TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.cidades TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.social_consent_audit TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.daily_challenges TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.playbook_usage_log TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.contact_relatives_audit TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.disc_analysis_history_audit TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.lead_score_threshold_log TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.ai_recommendation_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.social_sync_queue TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.webauthn_credentials TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.crm_automation_reprocess_queue TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.lead_score_history TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.attribution_models_cache TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.attribution_touchpoints TO authenticated;
GRANT INSERT, SELECT, DELETE ON TABLE public.validation_queue TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.crm_relationship_audit_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.automation_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.error_logs TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.sync_log TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.email_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.incoming_webhook_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.system_config TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.vw_singu_data_health TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.reframing_analysis_audit TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.loss_reasons TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.secret_rotation_log TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.score_history TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.interactions_audit TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.psychographic_audit_log TO authenticated;
GRANT INSERT, UPDATE, DELETE ON TABLE public.commission_rules TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.query_telemetry TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.forecast_categories_history TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.whatsapp_ingestion_logs TO authenticated;
GRANT INSERT, SELECT, UPDATE, DELETE ON TABLE public.password_reset_requests TO authenticated;
