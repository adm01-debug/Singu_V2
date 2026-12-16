-- Reconciliação repositório x produção, lote D2 (16/12/2026): COLUNAS e CHECKs.
-- Obrigatoriedade, valor padrão e tipo de colunas, e restrições CHECK, alinhados com a produção. Cada
-- bloco compara com o estado atual antes de agir; na produção tudo já bate e nada é alterado.
-- Ficam para o lote D3 (exigem comparar índices e views junto): restrições UNIQUE/PK/FK e colunas
-- que só o repositório cria, a chave de audit_log, a tabela de carga _stg_pac_nums e colunas calculadas.
BEGIN;
DO $d118$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='trigger_intensity_history' AND k.conname='trigger_intensity_history_result_check') THEN
    EXECUTE 'ALTER TABLE public."trigger_intensity_history" DROP CONSTRAINT "trigger_intensity_history_result_check"';
  END IF;
END $d118$;
DO $d120$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='life_events' AND k.conname='life_events_reminder_days_before_check') THEN
    EXECUTE 'ALTER TABLE public."life_events" DROP CONSTRAINT "life_events_reminder_days_before_check"';
  END IF;
END $d120$;
DO $d123$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_analysis' AND k.conname='rfm_analysis_communication_priority_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_analysis" DROP CONSTRAINT "rfm_analysis_communication_priority_check"';
  END IF;
END $d123$;
DO $d124$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='document_signatures' AND k.conname='chk_document_signatures_status') THEN
    EXECUTE 'ALTER TABLE public."document_signatures" DROP CONSTRAINT "chk_document_signatures_status"';
  END IF;
END $d124$;
DO $d127$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='crm_automation_logs' AND k.conname='chk_crm_automation_logs_status') THEN
    EXECUTE 'ALTER TABLE public."crm_automation_logs" DROP CONSTRAINT "chk_crm_automation_logs_status"';
  END IF;
END $d127$;
DO $d128$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_communication_logs' AND k.conname='disc_communication_logs_effectiveness_rating_check') THEN
    EXECUTE 'ALTER TABLE public."disc_communication_logs" DROP CONSTRAINT "disc_communication_logs_effectiveness_rating_check"';
  END IF;
END $d128$;
DO $d129$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='client_values' AND k.conname='client_values_importance_check') THEN
    EXECUTE 'ALTER TABLE public."client_values" DROP CONSTRAINT "client_values_importance_check"';
  END IF;
END $d129$;
DO $d130$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='trigger_channel_effectiveness' AND k.conname='trigger_channel_effectiveness_channel_check') THEN
    EXECUTE 'ALTER TABLE public."trigger_channel_effectiveness" DROP CONSTRAINT "trigger_channel_effectiveness_channel_check"';
  END IF;
END $d130$;
DO $d132$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_analysis' AND k.conname='rfm_analysis_monetary_trend_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_analysis" DROP CONSTRAINT "rfm_analysis_monetary_trend_check"';
  END IF;
END $d132$;
DO $d133$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_conversion_metrics' AND k.conname='disc_conversion_metrics_disc_profile_check') THEN
    EXECUTE 'ALTER TABLE public."disc_conversion_metrics" DROP CONSTRAINT "disc_conversion_metrics_disc_profile_check"';
  END IF;
END $d133$;
DO $d134$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='life_events' AND k.conname='life_events_type_check') THEN
    EXECUTE 'ALTER TABLE public."life_events" DROP CONSTRAINT "life_events_type_check"';
  END IF;
END $d134$;
DO $d136$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_analysis' AND k.conname='rfm_analysis_frequency_trend_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_analysis" DROP CONSTRAINT "rfm_analysis_frequency_trend_check"';
  END IF;
END $d136$;
DO $d137$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='insights' AND k.conname='insights_category_check') THEN
    EXECUTE 'ALTER TABLE public."insights" DROP CONSTRAINT "insights_category_check"';
  END IF;
END $d137$;
DO $d138$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_dominance_score_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_dominance_score_check"';
  END IF;
END $d138$;
DO $d139$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='emotional_anchors' AND k.conname='emotional_anchors_strength_check') THEN
    EXECUTE 'ALTER TABLE public."emotional_anchors" DROP CONSTRAINT "emotional_anchors_strength_check"';
  END IF;
END $d139$;
DO $d140$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lux_intelligence' AND k.conname='lux_intelligence_entity_type_check') THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" DROP CONSTRAINT "lux_intelligence_entity_type_check"';
  END IF;
END $d140$;
DO $d141$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_steadiness_score_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_steadiness_score_check"';
  END IF;
END $d141$;
DO $d143$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lux_intelligence' AND k.conname='lux_intelligence_status_check') THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" DROP CONSTRAINT "lux_intelligence_status_check"';
  END IF;
END $d143$;
DO $d145$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='visit_checkins' AND k.conname='visit_checkins_visit_type_check') THEN
    EXECUTE 'ALTER TABLE public."visit_checkins" DROP CONSTRAINT "visit_checkins_visit_type_check"';
  END IF;
END $d145$;
DO $d146$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='sequence_steps' AND k.conname='sequence_steps_condition_type_check') THEN
    EXECUTE 'ALTER TABLE public."sequence_steps" DROP CONSTRAINT "sequence_steps_condition_type_check"';
  END IF;
END $d146$;
DO $d147$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='eq_analysis_history' AND k.conname='eq_analysis_history_overall_score_check') THEN
    EXECUTE 'ALTER TABLE public."eq_analysis_history" DROP CONSTRAINT "eq_analysis_history_overall_score_check"';
  END IF;
END $d147$;
DO $d148$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='sequences' AND k.conname='sequences_status_check') THEN
    EXECUTE 'ALTER TABLE public."sequences" DROP CONSTRAINT "sequences_status_check"';
  END IF;
END $d148$;
DO $d149$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='life_events' AND k.conname='check_reminder_days') THEN
    EXECUTE 'ALTER TABLE public."life_events" DROP CONSTRAINT "check_reminder_days"';
  END IF;
END $d149$;
DO $d150$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lux_webhook_config' AND k.conname='lux_webhook_config_entity_type_check') THEN
    EXECUTE 'ALTER TABLE public."lux_webhook_config" DROP CONSTRAINT "lux_webhook_config_entity_type_check"';
  END IF;
END $d150$;
DO $d152$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='trigger_usage_history' AND k.conname='trigger_usage_history_effectiveness_rating_check') THEN
    EXECUTE 'ALTER TABLE public."trigger_usage_history" DROP CONSTRAINT "trigger_usage_history_effectiveness_rating_check"';
  END IF;
END $d152$;
DO $d154$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='life_events' AND k.conname='check_event_type') THEN
    EXECUTE 'ALTER TABLE public."life_events" DROP CONSTRAINT "check_event_type"';
  END IF;
END $d154$;
DO $d156$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='social_sync_queue' AND k.conname='chk_social_sync_queue_status') THEN
    EXECUTE 'ALTER TABLE public."social_sync_queue" DROP CONSTRAINT "chk_social_sync_queue_status"';
  END IF;
END $d156$;
DO $d157$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_conscientiousness_score_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_conscientiousness_score_check"';
  END IF;
END $d157$;
DO $d158$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='password_reset_requests' AND k.conname='password_reset_requests_status_check') THEN
    EXECUTE 'ALTER TABLE public."password_reset_requests" DROP CONSTRAINT "password_reset_requests_status_check"';
  END IF;
END $d158$;
DO $d159$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_communication_logs' AND k.conname='disc_communication_logs_contact_disc_profile_check') THEN
    EXECUTE 'ALTER TABLE public."disc_communication_logs" DROP CONSTRAINT "disc_communication_logs_contact_disc_profile_check"';
  END IF;
END $d159$;
DO $d160$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='decision_criteria' AND k.conname='decision_criteria_criteria_type_check') THEN
    EXECUTE 'ALTER TABLE public."decision_criteria" DROP CONSTRAINT "decision_criteria_criteria_type_check"';
  END IF;
END $d160$;
DO $d163$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='crm_automation_reprocess_queue' AND k.conname='chk_crm_automation_reprocess_queue_status') THEN
    EXECUTE 'ALTER TABLE public."crm_automation_reprocess_queue" DROP CONSTRAINT "chk_crm_automation_reprocess_queue_status"';
  END IF;
END $d163$;
DO $d165$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='life_events' AND k.conname='life_events_event_type_check') THEN
    EXECUTE 'ALTER TABLE public."life_events" DROP CONSTRAINT "life_events_event_type_check"';
  END IF;
END $d165$;
DO $d166$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='csat_surveys' AND k.conname='csat_surveys_status_check') THEN
    EXECUTE 'ALTER TABLE public."csat_surveys" DROP CONSTRAINT "csat_surveys_status_check"';
  END IF;
END $d166$;
DO $d167$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='trigger_usage_history' AND k.conname='trigger_usage_history_result_check') THEN
    EXECUTE 'ALTER TABLE public."trigger_usage_history" DROP CONSTRAINT "trigger_usage_history_result_check"';
  END IF;
END $d167$;
DO $d168$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='eq_analysis_history' AND k.conname='eq_analysis_history_confidence_check') THEN
    EXECUTE 'ALTER TABLE public."eq_analysis_history" DROP CONSTRAINT "eq_analysis_history_confidence_check"';
  END IF;
END $d168$;
DO $d169$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='emotional_anchors' AND k.conname='emotional_anchors_anchor_type_check') THEN
    EXECUTE 'ALTER TABLE public."emotional_anchors" DROP CONSTRAINT "emotional_anchors_anchor_type_check"';
  END IF;
END $d169$;
DO $d170$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='follow_up_approvals' AND k.conname='chk_follow_up_approvals_status') THEN
    EXECUTE 'ALTER TABLE public."follow_up_approvals" DROP CONSTRAINT "chk_follow_up_approvals_status"';
  END IF;
END $d170$;
DO $d171$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_confidence_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_confidence_check"';
  END IF;
END $d171$;
DO $d172$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_communication_logs' AND k.conname='disc_communication_logs_communication_outcome_check') THEN
    EXECUTE 'ALTER TABLE public."disc_communication_logs" DROP CONSTRAINT "disc_communication_logs_communication_outcome_check"';
  END IF;
END $d172$;
DO $d175$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='documents' AND k.conname='documents_document_type_check') THEN
    EXECUTE 'ALTER TABLE public."documents" DROP CONSTRAINT "documents_document_type_check"';
  END IF;
END $d175$;
DO $d177$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_analysis' AND k.conname='rfm_analysis_recency_trend_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_analysis" DROP CONSTRAINT "rfm_analysis_recency_trend_check"';
  END IF;
END $d177$;
DO $d178$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='documents' AND k.conname='documents_entity_type_check') THEN
    EXECUTE 'ALTER TABLE public."documents" DROP CONSTRAINT "documents_entity_type_check"';
  END IF;
END $d178$;
DO $d179$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='csat_surveys' AND k.conname='csat_surveys_channel_check') THEN
    EXECUTE 'ALTER TABLE public."csat_surveys" DROP CONSTRAINT "csat_surveys_channel_check"';
  END IF;
END $d179$;
DO $d182$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_influence_score_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_influence_score_check"';
  END IF;
END $d182$;
DO $d183$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_metrics' AND k.conname='rfm_metrics_period_type_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_metrics" DROP CONSTRAINT "rfm_metrics_period_type_check"';
  END IF;
END $d183$;
DO $d184$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='score_history' AND k.conname='score_history_score_type_check') THEN
    EXECUTE 'ALTER TABLE public."score_history" DROP CONSTRAINT "score_history_score_type_check"';
  END IF;
END $d184$;
DO $d185$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='hidden_objections' AND k.conname='hidden_objections_probability_check') THEN
    EXECUTE 'ALTER TABLE public."hidden_objections" DROP CONSTRAINT "hidden_objections_probability_check"';
  END IF;
END $d185$;
DO $d186$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_secondary_profile_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_secondary_profile_check"';
  END IF;
END $d186$;
DO $d187$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='hidden_objections' AND k.conname='hidden_objections_severity_check') THEN
    EXECUTE 'ALTER TABLE public."hidden_objections" DROP CONSTRAINT "hidden_objections_severity_check"';
  END IF;
END $d187$;
DO $d188$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_stress_secondary_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_stress_secondary_check"';
  END IF;
END $d188$;
DO $d190$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='whatsapp_messages' AND k.conname='chk_whatsapp_messages_status') THEN
    EXECUTE 'ALTER TABLE public."whatsapp_messages" DROP CONSTRAINT "chk_whatsapp_messages_status"';
  END IF;
END $d190$;
DO $d191$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_primary_profile_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_primary_profile_check"';
  END IF;
END $d191$;
DO $d194$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='whatsapp_messages' AND k.conname='whatsapp_messages_transcription_status_check') THEN
    EXECUTE 'ALTER TABLE public."whatsapp_messages" DROP CONSTRAINT "whatsapp_messages_transcription_status_check"';
  END IF;
END $d194$;
DO $d195$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='trigger_ab_tests' AND k.conname='trigger_ab_tests_winner_check') THEN
    EXECUTE 'ALTER TABLE public."trigger_ab_tests" DROP CONSTRAINT "trigger_ab_tests_winner_check"';
  END IF;
END $d195$;
DO $d196$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='rfm_analysis' AND k.conname='rfm_analysis_overall_trend_check') THEN
    EXECUTE 'ALTER TABLE public."rfm_analysis" DROP CONSTRAINT "rfm_analysis_overall_trend_check"';
  END IF;
END $d196$;
DO $d197$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='insights' AND k.conname='insights_confidence_check') THEN
    EXECUTE 'ALTER TABLE public."insights" DROP CONSTRAINT "insights_confidence_check"';
  END IF;
END $d197$;
DO $d201$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_analysis_source_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_analysis_source_check"';
  END IF;
END $d201$;
DO $d202$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='documents' AND k.conname='documents_status_check') THEN
    EXECUTE 'ALTER TABLE public."documents" DROP CONSTRAINT "documents_status_check"';
  END IF;
END $d202$;
DO $d203$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='deals' AND k.conname='deals_priority_check') THEN
    EXECUTE 'ALTER TABLE public."deals" DROP CONSTRAINT "deals_priority_check"';
  END IF;
END $d203$;
DO $d204$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='disc_analysis_history_stress_primary_check') THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT "disc_analysis_history_stress_primary_check"';
  END IF;
END $d204$;
DO $d205$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='activities' AND k.conname='activities_entity_type_check') THEN
    EXECUTE 'ALTER TABLE public."activities" DROP CONSTRAINT "activities_entity_type_check"';
  END IF;
END $d205$;
DO $d206$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='interactions' AND k.conname='interactions_sentiment_check') THEN
    EXECUTE 'ALTER TABLE public."interactions" DROP CONSTRAINT "interactions_sentiment_check"';
  END IF;
END $d206$;
DO $d207$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='eq_analysis_history' AND k.conname='chk_eq_score'),'') <> 'CHECK (((overall_score >= 0) AND (overall_score <= 100)))' THEN
    EXECUTE 'ALTER TABLE public."eq_analysis_history" DROP CONSTRAINT IF EXISTS "chk_eq_score"';
    EXECUTE 'ALTER TABLE public."eq_analysis_history" ADD CONSTRAINT "chk_eq_score" CHECK (((overall_score >= 0) AND (overall_score <= 100)))';
  END IF;
END $d207$;
DO $d208$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='whatsapp_messages' AND k.conname='whatsapp_messages_status_check'),'') <> 'CHECK ((status = ANY (ARRAY[''pending''::text, ''sent''::text, ''delivered''::text, ''read''::text, ''played''::text, ''failed''::text])))' THEN
    EXECUTE 'ALTER TABLE public."whatsapp_messages" DROP CONSTRAINT IF EXISTS "whatsapp_messages_status_check"';
    EXECUTE 'ALTER TABLE public."whatsapp_messages" ADD CONSTRAINT "whatsapp_messages_status_check" CHECK ((status = ANY (ARRAY[''pending''::text, ''sent''::text, ''delivered''::text, ''read''::text, ''played''::text, ''failed''::text])))';
  END IF;
END $d208$;
DO $d209$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lux_intelligence' AND k.conname='chk_lux_entity_type'),'') <> 'CHECK ((entity_type = ANY (ARRAY[''contact''::text, ''company''::text])))' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" DROP CONSTRAINT IF EXISTS "chk_lux_entity_type"';
    EXECUTE 'ALTER TABLE public."lux_intelligence" ADD CONSTRAINT "chk_lux_entity_type" CHECK ((entity_type = ANY (ARRAY[''contact''::text, ''company''::text])))';
  END IF;
END $d209$;
DO $d210$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='chk_disc_primary'),'') <> 'CHECK ((primary_profile = ANY (ARRAY[''D''::text, ''I''::text, ''S''::text, ''C''::text])))' THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT IF EXISTS "chk_disc_primary"';
    EXECUTE 'ALTER TABLE public."disc_analysis_history" ADD CONSTRAINT "chk_disc_primary" CHECK ((primary_profile = ANY (ARRAY[''D''::text, ''I''::text, ''S''::text, ''C''::text])))';
  END IF;
END $d210$;
DO $d211$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lux_intelligence' AND k.conname='chk_lux_status'),'') <> 'CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''completed''::text, ''error''::text])))' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" DROP CONSTRAINT IF EXISTS "chk_lux_status"';
    EXECUTE 'ALTER TABLE public."lux_intelligence" ADD CONSTRAINT "chk_lux_status" CHECK ((status = ANY (ARRAY[''pending''::text, ''processing''::text, ''completed''::text, ''error''::text])))';
  END IF;
END $d211$;
DO $d212$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='chk_disc_confidence'),'') <> 'CHECK (((confidence >= 0) AND (confidence <= 100)))' THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT IF EXISTS "chk_disc_confidence"';
    EXECUTE 'ALTER TABLE public."disc_analysis_history" ADD CONSTRAINT "chk_disc_confidence" CHECK (((confidence >= 0) AND (confidence <= 100)))';
  END IF;
END $d212$;
DO $d213$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='lead_scores' AND k.conname='lead_scores_grade_check'),'') <> 'CHECK ((grade = ANY (ARRAY[''cold''::text, ''warm''::text, ''hot''::text, ''on_fire''::text])))' THEN
    EXECUTE 'ALTER TABLE public."lead_scores" DROP CONSTRAINT IF EXISTS "lead_scores_grade_check"';
    EXECUTE 'ALTER TABLE public."lead_scores" ADD CONSTRAINT "lead_scores_grade_check" CHECK ((grade = ANY (ARRAY[''cold''::text, ''warm''::text, ''hot''::text, ''on_fire''::text])))';
  END IF;
END $d213$;
DO $d214$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_analysis_history' AND k.conname='chk_disc_scores'),'') <> 'CHECK ((((dominance_score >= 0) AND (dominance_score <= 100)) AND ((influence_score >= 0) AND (influence_score <= 100)) AND ((steadiness_score >= 0) AND (steadiness_score <= 100)) AND ((conscientiousness_score >= 0) AND (conscientiousness_score <= 100))))' THEN
    EXECUTE 'ALTER TABLE public."disc_analysis_history" DROP CONSTRAINT IF EXISTS "chk_disc_scores"';
    EXECUTE 'ALTER TABLE public."disc_analysis_history" ADD CONSTRAINT "chk_disc_scores" CHECK ((((dominance_score >= 0) AND (dominance_score <= 100)) AND ((influence_score >= 0) AND (influence_score <= 100)) AND ((steadiness_score >= 0) AND (steadiness_score <= 100)) AND ((conscientiousness_score >= 0) AND (conscientiousness_score <= 100))))';
  END IF;
END $d214$;
DO $d215$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='contact_cadence' AND k.conname='chk_cadence_priority'),'') <> 'CHECK (((priority IS NULL) OR ((priority)::text = ANY ((ARRAY[''low''::character varying, ''medium''::character varying, ''high''::character varying, ''critical''::character varying])::text[]))))' THEN
    EXECUTE 'ALTER TABLE public."contact_cadence" DROP CONSTRAINT IF EXISTS "chk_cadence_priority"';
    EXECUTE 'ALTER TABLE public."contact_cadence" ADD CONSTRAINT "chk_cadence_priority" CHECK (((priority IS NULL) OR ((priority)::text = ANY ((ARRAY[''low''::character varying, ''medium''::character varying, ''high''::character varying, ''critical''::character varying])::text[]))))';
  END IF;
END $d215$;
DO $d216$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='sms_campaign_recipients' AND k.conname='sms_campaign_recipients_status_check'),'') <> 'CHECK ((status = ANY (ARRAY[''pending''::text, ''sent''::text, ''delivered''::text, ''failed''::text, ''opted_out''::text])))' THEN
    EXECUTE 'ALTER TABLE public."sms_campaign_recipients" DROP CONSTRAINT IF EXISTS "sms_campaign_recipients_status_check"';
    EXECUTE 'ALTER TABLE public."sms_campaign_recipients" ADD CONSTRAINT "sms_campaign_recipients_status_check" CHECK ((status = ANY (ARRAY[''pending''::text, ''sent''::text, ''delivered''::text, ''failed''::text, ''opted_out''::text])))';
  END IF;
END $d216$;
DO $d217$ BEGIN
  IF coalesce((SELECT pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class r ON r.oid=k.conrelid WHERE r.relnamespace='public'::regnamespace AND r.relname='disc_profile_config' AND k.conname='disc_profile_config_profile_type_check'),'') <> 'CHECK ((profile_type = ANY (ARRAY[''D''::text, ''I''::text, ''S''::text, ''C''::text, ''DI''::text, ''DC''::text, ''ID''::text, ''IS''::text, ''SI''::text, ''SC''::text, ''CD''::text, ''CS''::text])))' THEN
    EXECUTE 'ALTER TABLE public."disc_profile_config" DROP CONSTRAINT IF EXISTS "disc_profile_config_profile_type_check"';
    EXECUTE 'ALTER TABLE public."disc_profile_config" ADD CONSTRAINT "disc_profile_config_profile_type_check" CHECK ((profile_type = ANY (ARRAY[''D''::text, ''I''::text, ''S''::text, ''C''::text, ''DI''::text, ''DC''::text, ''ID''::text, ''IS''::text, ''SI''::text, ''SC''::text, ''CD''::text, ''CS''::text])))';
  END IF;
END $d217$;
DO $d218$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='document_signatures' AND column_name='document_id') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."document_signatures" ALTER COLUMN "document_id" SET NOT NULL';
  END IF;
END $d218$;
DO $d219$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='procedures_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "procedures_words" DROP DEFAULT';
  END IF;
END $d219$;
DO $d220$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='channel') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "channel" SET NOT NULL';
  END IF;
END $d220$;
DO $d221$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contact_emails' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."contact_emails" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d221$;
DO $d222$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='follow_up_approvals_v2' AND column_name='channel'),'') <> '''whatsapp''::text' THEN
    EXECUTE 'ALTER TABLE public."follow_up_approvals_v2" ALTER COLUMN "channel" SET DEFAULT ''whatsapp''::text';
  END IF;
END $d222$;
DO $d223$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='churn_predictions' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."churn_predictions" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d223$;
DO $d224$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='connector_log' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."connector_log" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d224$;
DO $d225$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='vak_analysis_history' AND column_name='auditory_score') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."vak_analysis_history" ALTER COLUMN "auditory_score" SET NOT NULL';
  END IF;
END $d225$;
DO $d226$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='company_emails' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."company_emails" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d226$;
DO $d227$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='companies' AND column_name='lead_status'),'') <> '''novo''::text' THEN
    EXECUTE 'ALTER TABLE public."companies" ALTER COLUMN "lead_status" SET DEFAULT ''novo''::text';
  END IF;
END $d227$;
DO $d228$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='monetary_min'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "monetary_min" DROP DEFAULT';
  END IF;
END $d228$;
DO $d229$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='companies' AND column_name='lead_score'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."companies" ALTER COLUMN "lead_score" SET DEFAULT 0';
  END IF;
END $d229$;
DO $d230$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='options_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "options_words" DROP DEFAULT';
  END IF;
END $d230$;
DO $d231$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='offer_suggestions' AND column_name='updated_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."offer_suggestions" ALTER COLUMN "updated_at" SET NOT NULL';
  END IF;
END $d231$;
DO $d232$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contact_cadence' AND column_name='priority'),'') <> '''medium''::character varying' THEN
    EXECUTE 'ALTER TABLE public."contact_cadence" ALTER COLUMN "priority" SET DEFAULT ''medium''::character varying';
  END IF;
END $d232$;
DO $d233$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='social_profiles'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "social_profiles" DROP DEFAULT';
  END IF;
END $d233$;
DO $d234$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='csat_surveys' AND column_name='channel'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."csat_surveys" ALTER COLUMN "channel" DROP DEFAULT';
  END IF;
END $d234$;
DO $d235$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='churn_risk_scores' AND column_name='risk_level'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."churn_risk_scores" ALTER COLUMN "risk_level" DROP DEFAULT';
  END IF;
END $d235$;
DO $d236$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='disc_profile_config' AND column_name='description') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."disc_profile_config" ALTER COLUMN "description" SET NOT NULL';
  END IF;
END $d236$;
DO $d237$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='city_whitelist' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."city_whitelist" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d237$;
DO $d238$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d238$;
DO $d239$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='canned_responses' AND column_name='category'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."canned_responses" ALTER COLUMN "category" DROP DEFAULT';
  END IF;
END $d239$;
DO $d240$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_scores' AND column_name='grade'),'') <> '''cold''::text' THEN
    EXECUTE 'ALTER TABLE public."lead_scores" ALTER COLUMN "grade" SET DEFAULT ''cold''::text';
  END IF;
END $d240$;
DO $d241$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='purchase_history' AND column_name='amount') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."purchase_history" ALTER COLUMN "amount" SET NOT NULL';
  END IF;
END $d241$;
DO $d242$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='ip_whitelist' AND column_name='updated_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."ip_whitelist" ALTER COLUMN "updated_at" SET NOT NULL';
  END IF;
END $d242$;
DO $d243$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='away_from_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "away_from_words" DROP DEFAULT';
  END IF;
END $d243$;
DO $d244$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='pipeline_stages' AND column_name='nome') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."pipeline_stages" ALTER COLUMN "nome" SET NOT NULL';
  END IF;
END $d244$;
DO $d245$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='message_templates' AND column_name='variables'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."message_templates" ALTER COLUMN "variables" SET DEFAULT ''{}''::text[]';
  END IF;
END $d245$;
DO $d246$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='frequency_min'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "frequency_min" DROP DEFAULT';
  END IF;
END $d246$;
DO $d247$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='notifications' AND column_name='type'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."notifications" ALTER COLUMN "type" DROP DEFAULT';
  END IF;
END $d247$;
DO $d248$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='deal_velocity_analysis' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."deal_velocity_analysis" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d248$;
DO $d249$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='metadata'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "metadata" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d249$;
DO $d250$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_ab_tests' AND column_name='test_name') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_ab_tests" ALTER COLUMN "test_name" SET NOT NULL';
  END IF;
END $d250$;
DO $d251$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_routing_rules' AND column_name='rule_type'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lead_routing_rules" ALTER COLUMN "rule_type" DROP DEFAULT';
  END IF;
END $d251$;
DO $d252$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='category'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "category" DROP DEFAULT';
  END IF;
END $d252$;
DO $d253$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='cost_price'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "cost_price" SET DEFAULT 0';
  END IF;
END $d253$;
DO $d254$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='metadata'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "metadata" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d254$;
DO $d255$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='audit_log' AND column_name='record_id') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."audit_log" ALTER COLUMN "record_id" SET NOT NULL';
  END IF;
END $d255$;
DO $d256$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='deals' AND column_name='status'),'') <> '''aberto''::text' THEN
    EXECUTE 'ALTER TABLE public."deals" ALTER COLUMN "status" SET DEFAULT ''aberto''::text';
  END IF;
END $d256$;
DO $d257$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='filters'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "filters" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d257$;
DO $d258$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='offer_suggestions' AND column_name='confidence_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."offer_suggestions" ALTER COLUMN "confidence_score" DROP DEFAULT';
  END IF;
END $d258$;
DO $d259$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='pipeline_stages' AND column_name='ordem') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."pipeline_stages" ALTER COLUMN "ordem" SET NOT NULL';
  END IF;
END $d259$;
DO $d260$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_score_config' AND column_name='threshold_on_fire') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."lead_score_config" ALTER COLUMN "threshold_on_fire" SET NOT NULL';
  END IF;
END $d260$;
DO $d261$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='notifications' AND column_name='message'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."notifications" ALTER COLUMN "message" DROP DEFAULT';
  END IF;
END $d261$;
DO $d262$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d262$;
DO $d263$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='stakeholders'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "stakeholders" DROP DEFAULT';
  END IF;
END $d263$;
DO $d264$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='onboarding_step'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "onboarding_step" SET DEFAULT 0';
  END IF;
END $d264$;
DO $d265$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='audience_analysis'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "audience_analysis" DROP DEFAULT';
  END IF;
END $d265$;
DO $d266$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='is_active'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "is_active" SET DEFAULT true';
  END IF;
END $d266$;
DO $d267$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='monthly_analysis'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "monthly_analysis" SET DEFAULT 0';
  END IF;
END $d267$;
DO $d268$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='stock_qty'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "stock_qty" SET DEFAULT 0';
  END IF;
END $d268$;
DO $d269$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='deals' AND column_name='valor'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."deals" ALTER COLUMN "valor" SET DEFAULT 0';
  END IF;
END $d269$;
DO $d270$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='city_whitelist' AND column_name='country_code') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."city_whitelist" ALTER COLUMN "country_code" SET NOT NULL';
  END IF;
END $d270$;
DO $d271$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_webhook_config' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."lux_webhook_config" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d271$;
DO $d272$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='social_analysis'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "social_analysis" DROP DEFAULT';
  END IF;
END $d272$;
DO $d273$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d273$;
DO $d274$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='segment_code') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "segment_code" SET NOT NULL';
  END IF;
END $d274$;
DO $d275$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='documents' AND column_name='file_name') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."documents" ALTER COLUMN "file_name" SET NOT NULL';
  END IF;
END $d275$;
DO $d276$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='external_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "external_words" DROP DEFAULT';
  END IF;
END $d276$;
DO $d277$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='support_tickets' AND column_name='category'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."support_tickets" ALTER COLUMN "category" DROP DEFAULT';
  END IF;
END $d277$;
DO $d278$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='status'),'') <> '''identified''::text' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "status" SET DEFAULT ''identified''::text';
  END IF;
END $d278$;
DO $d279$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='automation_executions' AND column_name='status'),'') <> '''pending''::text' THEN
    EXECUTE 'ALTER TABLE public."automation_executions" ALTER COLUMN "status" SET DEFAULT ''pending''::text';
  END IF;
END $d279$;
DO $d280$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='relationship_score'),'') <> '50' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "relationship_score" SET DEFAULT 50';
  END IF;
END $d280$;
DO $d281$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contact_phones' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."contact_phones" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d281$;
DO $d282$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='cached_count'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "cached_count" SET DEFAULT 0';
  END IF;
END $d282$;
DO $d283$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='credentials'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "credentials" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d283$;
DO $d284$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='semantic_search_cache' AND column_name='expires_at'),'') <> '(now() + ''24:00:00''::interval)' THEN
    EXECUTE 'ALTER TABLE public."semantic_search_cache" ALTER COLUMN "expires_at" SET DEFAULT (now() + ''24:00:00''::interval)';
  END IF;
END $d284$;
DO $d285$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='company_phones' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."company_phones" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d285$;
DO $d286$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='message_templates' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."message_templates" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d286$;
DO $d287$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='canned_responses' AND column_name='shortcut') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."canned_responses" ALTER COLUMN "shortcut" SET NOT NULL';
  END IF;
END $d287$;
DO $d288$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_channel_effectiveness' AND column_name='period_end') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_channel_effectiveness" ALTER COLUMN "period_end" SET NOT NULL';
  END IF;
END $d288$;
DO $d289$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='internal_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "internal_score" DROP DEFAULT';
  END IF;
END $d289$;
DO $d290$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_channel_effectiveness' AND column_name='period_start') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_channel_effectiveness" ALTER COLUMN "period_start" SET NOT NULL';
  END IF;
END $d290$;
DO $d291$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='ai_chat_threads' AND column_name='title'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."ai_chat_threads" ALTER COLUMN "title" DROP DEFAULT';
  END IF;
END $d291$;
DO $d292$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='webauthn_credentials' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."webauthn_credentials" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d292$;
DO $d293$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='audit_log' AND column_name='table_name') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."audit_log" ALTER COLUMN "table_name" SET NOT NULL';
  END IF;
END $d293$;
DO $d294$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='ip_whitelist' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."ip_whitelist" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d294$;
DO $d295$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='uapi_sessions' AND column_name='auth_type') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."uapi_sessions" ALTER COLUMN "auth_type" SET NOT NULL';
  END IF;
END $d295$;
DO $d296$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='disc_templates' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."disc_templates" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d296$;
DO $d297$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_usage_history' AND column_name='sent_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_usage_history" ALTER COLUMN "sent_at" SET NOT NULL';
  END IF;
END $d297$;
DO $d298$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_usage_history' AND column_name='channel') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_usage_history" ALTER COLUMN "channel" SET NOT NULL';
  END IF;
END $d298$;
DO $d299$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='settings'),'') <> '''{"theme": "light", "language": "pt-BR", "timezone": "America/Sao_Paulo", "dashboard": {"showTips": true, "defaultView": "contacts"}, "notifications": {"sms": false, "push": true, "email": true}}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "settings" SET DEFAULT ''{"theme": "light", "language": "pt-BR", "timezone": "America/Sao_Paulo", "dashboard": {"showTips": true, "defaultView": "contacts"}, "notifications": {"sms": false, "push": true, "email": true}}''::jsonb';
  END IF;
END $d299$;
DO $d300$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='predicted_value'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "predicted_value" SET DEFAULT 0';
  END IF;
END $d300$;
DO $d301$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='behavior'),'') <> '''{"vakProfile": {"scores": {"visual": 0, "digital": 0, "auditory": 0, "kinesthetic": 0}, "primary": null}, "discProfile": null, "supportLevel": 5, "decisionPower": 5, "influencesIds": [], "needsApproval": false, "discConfidence": 0, "formalityLevel": 3, "competitorsUsed": [], "influencedByIds": [], "decisionCriteria": [], "preferredChannel": "whatsapp", "currentChallenges": [], "temperamentProfile": {"primary": null}}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "behavior" SET DEFAULT ''{"vakProfile": {"scores": {"visual": 0, "digital": 0, "auditory": 0, "kinesthetic": 0}, "primary": null}, "discProfile": null, "supportLevel": 5, "decisionPower": 5, "influencesIds": [], "needsApproval": false, "discConfidence": 0, "formalityLevel": 3, "competitorsUsed": [], "influencedByIds": [], "decisionCriteria": [], "preferredChannel": "whatsapp", "currentChallenges": [], "temperamentProfile": {"primary": null}}''::jsonb';
  END IF;
END $d301$;
DO $d302$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d302$;
DO $d303$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='user_known_devices' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."user_known_devices" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d303$;
DO $d304$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_goals' AND column_name='period_start') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."sales_goals" ALTER COLUMN "period_start" SET NOT NULL';
  END IF;
END $d304$;
DO $d305$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='document_views' AND column_name='document_id') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."document_views" ALTER COLUMN "document_id" SET NOT NULL';
  END IF;
END $d305$;
DO $d306$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_ab_tests' AND column_name='metric_to_optimize') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_ab_tests" ALTER COLUMN "metric_to_optimize" SET NOT NULL';
  END IF;
END $d306$;
DO $d307$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_goals' AND column_name='period_end') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."sales_goals" ALTER COLUMN "period_end" SET NOT NULL';
  END IF;
END $d307$;
DO $d308$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_goals' AND column_name='goal_type') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."sales_goals" ALTER COLUMN "goal_type" SET NOT NULL';
  END IF;
END $d308$;
DO $d309$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='is_dynamic'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "is_dynamic" SET DEFAULT true';
  END IF;
END $d309$;
DO $d310$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_webhook_config' AND column_name='updated_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."lux_webhook_config" ALTER COLUMN "updated_at" SET NOT NULL';
  END IF;
END $d310$;
DO $d311$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='status'),'') <> '''active''::text' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "status" SET DEFAULT ''active''::text';
  END IF;
END $d311$;
DO $d312$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='company_social_media' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."company_social_media" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d312$;
DO $d313$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='companies' AND column_name='nome_crm') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."companies" ALTER COLUMN "nome_crm" SET NOT NULL';
  END IF;
END $d313$;
DO $d314$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='tags_array'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "tags_array" SET DEFAULT ''{}''::text[]';
  END IF;
END $d314$;
DO $d315$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d315$;
DO $d316$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='access_blocked_log' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."access_blocked_log" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d316$;
DO $d317$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='requer_followup'),'') <> 'false' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "requer_followup" SET DEFAULT false';
  END IF;
END $d317$;
DO $d318$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='toward_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "toward_words" DROP DEFAULT';
  END IF;
END $d318$;
DO $d319$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d319$;
DO $d320$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='nurturing_workflows' AND column_name='trigger_type'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."nurturing_workflows" ALTER COLUMN "trigger_type" DROP DEFAULT';
  END IF;
END $d320$;
DO $d321$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='nurturing_workflows' AND column_name='trigger_type') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."nurturing_workflows" ALTER COLUMN "trigger_type" SET NOT NULL';
  END IF;
END $d321$;
DO $d322$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='access_security_settings' AND column_name='updated_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."access_security_settings" ALTER COLUMN "updated_at" SET NOT NULL';
  END IF;
END $d322$;
DO $d324$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='meeting_summaries' AND column_name='next_steps'),'') <> '''[]''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."meeting_summaries" ALTER COLUMN "next_steps" SET DEFAULT ''[]''::jsonb';
  END IF;
END $d324$;
DO $d325$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='redistribution_log' AND column_name='reason'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."redistribution_log" ALTER COLUMN "reason" DROP DEFAULT';
  END IF;
END $d325$;
DO $d326$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='message_templates' AND column_name='is_active'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."message_templates" ALTER COLUMN "is_active" SET DEFAULT true';
  END IF;
END $d326$;
DO $d327$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='disc_profile_config' AND column_name='closing_techniques'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."disc_profile_config" ALTER COLUMN "closing_techniques" SET DEFAULT ''{}''::text[]';
  END IF;
END $d327$;
DO $d328$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='nurturing_workflows' AND column_name='is_active'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."nurturing_workflows" ALTER COLUMN "is_active" SET DEFAULT true';
  END IF;
END $d328$;
DO $d329$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='recommended_actions'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "recommended_actions" SET DEFAULT ''{}''::text[]';
  END IF;
END $d329$;
DO $d330$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='fields_updated'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "fields_updated" DROP DEFAULT';
  END IF;
END $d330$;
DO $d331$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='ai_preferences'),'') <> '''{"autoAnalyze": true, "discEnabled": true, "emotionEnabled": true, "suggestionsEnabled": true}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "ai_preferences" SET DEFAULT ''{"autoAnalyze": true, "discEnabled": true, "emotionEnabled": true, "suggestionsEnabled": true}''::jsonb';
  END IF;
END $d331$;
DO $d332$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='toward_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "toward_score" DROP DEFAULT';
  END IF;
END $d332$;
DO $d333$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='message_templates' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."message_templates" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d333$;
DO $d334$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contact_preferences' AND column_name='preferred_channel'),'') <> '''whatsapp''::character varying' THEN
    EXECUTE 'ALTER TABLE public."contact_preferences" ALTER COLUMN "preferred_channel" SET DEFAULT ''whatsapp''::character varying';
  END IF;
END $d334$;
DO $d335$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='fiscal_data'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "fiscal_data" DROP DEFAULT';
  END IF;
END $d335$;
DO $d336$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='recommended_actions'),'') <> '''[]''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "recommended_actions" SET DEFAULT ''[]''::jsonb';
  END IF;
END $d336$;
DO $d338$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='settings'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "settings" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d338$;
DO $d339$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='risk_score'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "risk_score" SET DEFAULT 0';
  END IF;
END $d339$;
DO $d340$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_bundles' AND column_name='trigger_codes') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_bundles" ALTER COLUMN "trigger_codes" SET NOT NULL';
  END IF;
END $d340$;
DO $d341$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d341$;
DO $d342$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d342$;
DO $d343$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='ai_recommendation_audit_logs_v2' AND column_name='data_used'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."ai_recommendation_audit_logs_v2" ALTER COLUMN "data_used" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d343$;
DO $d344$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='procedures_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "procedures_score" DROP DEFAULT';
  END IF;
END $d344$;
DO $d345$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='offer_suggestions' AND column_name='metadata'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."offer_suggestions" ALTER COLUMN "metadata" DROP DEFAULT';
  END IF;
END $d345$;
DO $d346$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='source'),'') <> '''system''::text' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "source" SET DEFAULT ''system''::text';
  END IF;
END $d346$;
DO $d347$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='smart_segments' AND column_name='entity_type'),'') <> '''company''::text' THEN
    EXECUTE 'ALTER TABLE public."smart_segments" ALTER COLUMN "entity_type" SET DEFAULT ''company''::text';
  END IF;
END $d347$;
DO $d348$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='tags_array'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "tags_array" SET DEFAULT ''{}''::text[]';
  END IF;
END $d348$;
DO $d350$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='knowledge_base_articles' AND column_name='category'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."knowledge_base_articles" ALTER COLUMN "category" DROP DEFAULT';
  END IF;
END $d350$;
DO $d351$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='min_stock'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "min_stock" SET DEFAULT 0';
  END IF;
END $d351$;
DO $d352$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='onboarding_completed'),'') <> 'false' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "onboarding_completed" SET DEFAULT false';
  END IF;
END $d352$;
DO $d353$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='detected_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "detected_at" SET DEFAULT now()';
  END IF;
END $d353$;
DO $d354$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='login_attempts' AND column_name='success'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."login_attempts" ALTER COLUMN "success" DROP DEFAULT';
  END IF;
END $d354$;
DO $d355$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='login_attempts' AND column_name='success') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."login_attempts" ALTER COLUMN "success" SET NOT NULL';
  END IF;
END $d355$;
DO $d356$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='nlp_profile'),'') <> '''{"vakProfile": null, "discProfile": null, "metaprograms": {"chunkSize": null, "actionFilter": null, "workingStyle": null, "referenceFrame": null, "comparisonStyle": null, "motivationDirection": null}}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "nlp_profile" SET DEFAULT ''{"vakProfile": null, "discProfile": null, "metaprograms": {"chunkSize": null, "actionFilter": null, "workingStyle": null, "referenceFrame": null, "comparisonStyle": null, "motivationDirection": null}}''::jsonb';
  END IF;
END $d356$;
DO $d357$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='internal_words'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "internal_words" DROP DEFAULT';
  END IF;
END $d357$;
DO $d358$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='meeting_summaries' AND column_name='participants'),'') <> '''[]''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."meeting_summaries" ALTER COLUMN "participants" SET DEFAULT ''[]''::jsonb';
  END IF;
END $d358$;
DO $d359$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='automation_executions' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."automation_executions" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d359$;
DO $d360$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='monthly_interactions'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "monthly_interactions" SET DEFAULT 0';
  END IF;
END $d360$;
DO $d361$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_score_config' AND column_name='threshold_hot') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."lead_score_config" ALTER COLUMN "threshold_hot" SET NOT NULL';
  END IF;
END $d361$;
DO $d362$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='handoff_requests' AND column_name='contact_id') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."handoff_requests" ALTER COLUMN "contact_id" SET NOT NULL';
  END IF;
END $d362$;
DO $d363$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='external_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "external_score" DROP DEFAULT';
  END IF;
END $d363$;
DO $d364$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='assumptions'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "assumptions" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d364$;
DO $d365$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='geo_allowed_countries' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."geo_allowed_countries" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d365$;
DO $d366$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='device_login_notifications' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."device_login_notifications" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d366$;
DO $d367$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='social_life_events' AND column_name='confidence'),'') <> '0.8' THEN
    EXECUTE 'ALTER TABLE public."social_life_events" ALTER COLUMN "confidence" SET DEFAULT 0.8';
  END IF;
END $d367$;
DO $d368$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_score_config' AND column_name='threshold_warm') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."lead_score_config" ALTER COLUMN "threshold_warm" SET NOT NULL';
  END IF;
END $d368$;
DO $d369$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='profiles' AND column_name='plan'),'') <> '''free''::text' THEN
    EXECUTE 'ALTER TABLE public."profiles" ALTER COLUMN "plan" SET DEFAULT ''free''::text';
  END IF;
END $d369$;
DO $d370$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='nurturing_enrollments' AND column_name='status') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."nurturing_enrollments" ALTER COLUMN "status" SET NOT NULL';
  END IF;
END $d370$;
DO $d371$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lux_intelligence' AND column_name='personal_profile'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."lux_intelligence" ALTER COLUMN "personal_profile" DROP DEFAULT';
  END IF;
END $d371$;
DO $d372$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='activities' AND column_name='data'),'') <> '''{}''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."activities" ALTER COLUMN "data" SET DEFAULT ''{}''::jsonb';
  END IF;
END $d372$;
DO $d373$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='estimated_value'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "estimated_value" SET DEFAULT 0';
  END IF;
END $d373$;
DO $d374$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='message_templates' AND column_name='use_count'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."message_templates" ALTER COLUMN "use_count" SET DEFAULT 0';
  END IF;
END $d374$;
DO $d375$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='companies' AND column_name='is_matriz'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."companies" ALTER COLUMN "is_matriz" SET DEFAULT true';
  END IF;
END $d375$;
DO $d376$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='confidence_level'),'') <> '0.5' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "confidence_level" SET DEFAULT 0.5';
  END IF;
END $d376$;
DO $d377$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='forecast_type'),'') <> '''pipeline''::text' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "forecast_type" SET DEFAULT ''pipeline''::text';
  END IF;
END $d377$;
DO $d378$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_forecasts' AND column_name='updated_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."sales_forecasts" ALTER COLUMN "updated_at" SET DEFAULT now()';
  END IF;
END $d378$;
DO $d379$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='name') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "name" SET NOT NULL';
  END IF;
END $d379$;
DO $d380$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='followup_concluido'),'') <> 'false' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "followup_concluido" SET DEFAULT false';
  END IF;
END $d380$;
DO $d381$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_goals' AND column_name='target_value') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."sales_goals" ALTER COLUMN "target_value" SET NOT NULL';
  END IF;
END $d381$;
DO $d382$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='alerts' AND column_name='message') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."alerts" ALTER COLUMN "message" SET NOT NULL';
  END IF;
END $d382$;
DO $d383$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='anexos'),'') <> '''[]''::jsonb' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "anexos" SET DEFAULT ''[]''::jsonb';
  END IF;
END $d383$;
DO $d384$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='semantic_search_cache' AND column_name='results'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."semantic_search_cache" ALTER COLUMN "results" DROP DEFAULT';
  END IF;
END $d384$;
DO $d385$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='frequency_max'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "frequency_max" DROP DEFAULT';
  END IF;
END $d385$;
DO $d386$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_ab_tests' AND column_name='variant_a_config') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_ab_tests" ALTER COLUMN "variant_a_config" SET NOT NULL';
  END IF;
END $d386$;
DO $d387$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sync_log' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."sync_log" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d387$;
DO $d388$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='social_behavior_analysis' AND column_name='confidence'),'') <> '0.7' THEN
    EXECUTE 'ALTER TABLE public."social_behavior_analysis" ALTER COLUMN "confidence" SET DEFAULT 0.7';
  END IF;
END $d388$;
DO $d389$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_score_config' AND column_name='recalculate_interval_hours'),'') <> '6' THEN
    EXECUTE 'ALTER TABLE public."lead_score_config" ALTER COLUMN "recalculate_interval_hours" SET DEFAULT 6';
  END IF;
END $d389$;
DO $d390$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_assignments' AND column_name='assignment_type'),'') <> '''automatic''::text' THEN
    EXECUTE 'ALTER TABLE public."lead_assignments" ALTER COLUMN "assignment_type" SET DEFAULT ''automatic''::text';
  END IF;
END $d390$;
DO $d391$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='competitors' AND column_name='weaknesses'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."competitors" ALTER COLUMN "weaknesses" DROP DEFAULT';
  END IF;
END $d391$;
DO $d392$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='vak_analysis_history' AND column_name='kinesthetic_score') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."vak_analysis_history" ALTER COLUMN "kinesthetic_score" SET NOT NULL';
  END IF;
END $d392$;
DO $d393$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='away_from_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "away_from_score" DROP DEFAULT';
  END IF;
END $d393$;
DO $d394$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='deals' AND column_name='pipeline_stage'),'') <> '''lead''::text' THEN
    EXECUTE 'ALTER TABLE public."deals" ALTER COLUMN "pipeline_stage" SET DEFAULT ''lead''::text';
  END IF;
END $d394$;
DO $d395$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='direction') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "direction" SET NOT NULL';
  END IF;
END $d395$;
DO $d396$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_bundles' AND column_name='code') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_bundles" ALTER COLUMN "code" SET NOT NULL';
  END IF;
END $d396$;
DO $d397$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contact_social_media' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."contact_social_media" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d397$;
DO $d398$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='unit_price'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "unit_price" SET DEFAULT 0';
  END IF;
END $d398$;
DO $d399$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='recency_min'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "recency_min" DROP DEFAULT';
  END IF;
END $d399$;
DO $d400$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='whatsapp_messages' AND column_name='transcription_status'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."whatsapp_messages" ALTER COLUMN "transcription_status" DROP DEFAULT';
  END IF;
END $d400$;
DO $d401$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='version') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "version" SET NOT NULL';
  END IF;
END $d401$;
DO $d402$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='metaprogram_analysis' AND column_name='options_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."metaprogram_analysis" ALTER COLUMN "options_score" DROP DEFAULT';
  END IF;
END $d402$;
DO $d403$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='deals' AND column_name='titulo') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."deals" ALTER COLUMN "titulo" SET NOT NULL';
  END IF;
END $d403$;
DO $d404$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='competitors' AND column_name='strengths'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."competitors" ALTER COLUMN "strengths" DROP DEFAULT';
  END IF;
END $d404$;
DO $d405$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='vak_analysis_history' AND column_name='visual_score') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."vak_analysis_history" ALTER COLUMN "visual_score" SET NOT NULL';
  END IF;
END $d405$;
DO $d406$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='companies' AND column_name='version') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."companies" ALTER COLUMN "version" SET NOT NULL';
  END IF;
END $d406$;
DO $d407$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='inactivity_alerts' AND column_name='severity'),'') <> '''medium''::text' THEN
    EXECUTE 'ALTER TABLE public."inactivity_alerts" ALTER COLUMN "severity" SET DEFAULT ''medium''::text';
  END IF;
END $d407$;
DO $d408$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_opportunities' AND column_name='priority'),'') <> '''medium''::text' THEN
    EXECUTE 'ALTER TABLE public."sales_opportunities" ALTER COLUMN "priority" SET DEFAULT ''medium''::text';
  END IF;
END $d408$;
DO $d409$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='life_events' AND column_name='reminder_days_before'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."life_events" ALTER COLUMN "reminder_days_before" DROP DEFAULT';
  END IF;
END $d409$;
DO $d410$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='recency_max'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "recency_max" DROP DEFAULT';
  END IF;
END $d410$;
DO $d411$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='access_security_settings' AND column_name='created_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."access_security_settings" ALTER COLUMN "created_at" SET NOT NULL';
  END IF;
END $d411$;
DO $d412$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='rfm_segment_config' AND column_name='monetary_max'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."rfm_segment_config" ALTER COLUMN "monetary_max" DROP DEFAULT';
  END IF;
END $d412$;
DO $d413$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='ai_chat_threads' AND column_name='last_message_at'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."ai_chat_threads" ALTER COLUMN "last_message_at" DROP DEFAULT';
  END IF;
END $d413$;
DO $d414$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='password_reset_requests' AND column_name='expires_at') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."password_reset_requests" ALTER COLUMN "expires_at" SET NOT NULL';
  END IF;
END $d414$;
DO $d415$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='created_at'),'') <> 'now()' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "created_at" SET DEFAULT now()';
  END IF;
END $d415$;
DO $d416$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='role'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "role" DROP DEFAULT';
  END IF;
END $d416$;
DO $d417$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='password_reset_requests' AND column_name='status') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."password_reset_requests" ALTER COLUMN "status" SET NOT NULL';
  END IF;
END $d417$;
DO $d418$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='pipelines' AND column_name='nome') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."pipelines" ALTER COLUMN "nome" SET NOT NULL';
  END IF;
END $d418$;
DO $d419$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='user_roles' AND column_name='role'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."user_roles" ALTER COLUMN "role" DROP DEFAULT';
  END IF;
END $d419$;
DO $d420$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_bundles' AND column_name='success_rate'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."trigger_bundles" ALTER COLUMN "success_rate" DROP DEFAULT';
  END IF;
END $d420$;
DO $d421$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='contacts' AND column_name='interests_array'),'') <> '''{}''::text[]' THEN
    EXECUTE 'ALTER TABLE public."contacts" ALTER COLUMN "interests_array" SET DEFAULT ''{}''::text[]';
  END IF;
END $d421$;
DO $d422$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='sync_status'),'') <> '''idle''::text' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "sync_status" SET DEFAULT ''idle''::text';
  END IF;
END $d422$;
DO $d423$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='products' AND column_name='is_active'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."products" ALTER COLUMN "is_active" SET DEFAULT true';
  END IF;
END $d423$;
DO $d424$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='lead_routing_rules' AND column_name='priority'),'') <> '100' THEN
    EXECUTE 'ALTER TABLE public."lead_routing_rules" ALTER COLUMN "priority" SET DEFAULT 100';
  END IF;
END $d424$;
DO $d425$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='initiated_by'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "initiated_by" DROP DEFAULT';
  END IF;
END $d425$;
DO $d426$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='trigger_ab_tests' AND column_name='variant_b_config') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."trigger_ab_tests" ALTER COLUMN "variant_b_config" SET NOT NULL';
  END IF;
END $d426$;
DO $d427$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sequence_steps' AND column_name='delay_days'),'') <> '0' THEN
    EXECUTE 'ALTER TABLE public."sequence_steps" ALTER COLUMN "delay_days" SET DEFAULT 0';
  END IF;
END $d427$;
DO $d428$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='interactions' AND column_name='status'),'') <> '''concluido''::text' THEN
    EXECUTE 'ALTER TABLE public."interactions" ALTER COLUMN "status" SET DEFAULT ''concluido''::text';
  END IF;
END $d428$;
DO $d429$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='integrations' AND column_name='is_active'),'') <> 'true' THEN
    EXECUTE 'ALTER TABLE public."integrations" ALTER COLUMN "is_active" SET DEFAULT true';
  END IF;
END $d429$;
DO $d430$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='sales_team_members' AND column_name='role'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."sales_team_members" ALTER COLUMN "role" DROP DEFAULT';
  END IF;
END $d430$;
DO $d431$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='churn_risk_scores' AND column_name='risk_score'),'') <> '' THEN
    EXECUTE 'ALTER TABLE public."churn_risk_scores" ALTER COLUMN "risk_score" DROP DEFAULT';
  END IF;
END $d431$;
DO $d432$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='ip_whitelist' AND column_name='user_id') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."ip_whitelist" ALTER COLUMN "user_id" SET NOT NULL';
  END IF;
END $d432$;
DO $d433$ BEGIN
  IF coalesce((SELECT column_default FROM information_schema.columns WHERE table_schema='public' AND table_name='company_addresses' AND column_name='id'),'') <> 'uuid_generate_v4()' THEN
    EXECUTE 'ALTER TABLE public."company_addresses" ALTER COLUMN "id" SET DEFAULT uuid_generate_v4()';
  END IF;
END $d433$;
DO $d434$ BEGIN
  IF (SELECT is_nullable FROM information_schema.columns WHERE table_schema='public' AND table_name='whatsapp_messages' AND column_name='direction') <> 'NO' THEN
    EXECUTE 'ALTER TABLE public."whatsapp_messages" ALTER COLUMN "direction" SET NOT NULL';
  END IF;
END $d434$;
COMMIT;

-- DOWN MIGRATION (Rollback): na produção nada é alterado.
