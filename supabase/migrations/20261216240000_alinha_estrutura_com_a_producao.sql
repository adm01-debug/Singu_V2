-- Reconciliação repositório x produção, lote D3 (16/12/2026): ESTRUTURA.
-- Gatilhos, views, chaves, colunas e índices alinhados com a produção, e as tabelas que a produção
-- guarda no schema _dormant movidas para lá. Cada bloco compara com o estado atual antes de agir;
-- na produção tudo já bate e nada é alterado (nenhum bloco executa DDL, nenhuma tabela é travada).
-- Restrições UNIQUE que a produção mantém como índice único de mesmo nome ficam como estão (mesmo efeito).
-- Ficam para depois: tamanho de varchar/numeric de 125 colunas, a partição de audit_log, colunas
-- calculadas, 2 índices com definição diferente e 15 tabelas/views que a produção não tem em lugar nenhum.
BEGIN;
DO $d3_1$ BEGIN
  IF to_regprocedure('public.buyer_add_comment(text,text,text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.buyer_add_comment(text,text,text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.buyer_add_comment(text,text,text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_add_comment(text,text,text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_add_comment(text,text,text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_add_comment(text,text,text) TO service_role$q0$;
  END IF;
END $d3_1$;
DO $d3_2$ BEGIN
  IF to_regprocedure('public.buyer_toggle_milestone(text,uuid,boolean,text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.buyer_toggle_milestone(text,uuid,boolean,text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.buyer_toggle_milestone(text,uuid,boolean,text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_toggle_milestone(text,uuid,boolean,text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_toggle_milestone(text,uuid,boolean,text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.buyer_toggle_milestone(text,uuid,boolean,text) TO service_role$q0$;
  END IF;
END $d3_2$;
DO $d3_3$ BEGIN
  IF to_regprocedure('public.get_buyer_document_path(text,uuid)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.get_buyer_document_path(text,uuid)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.get_buyer_document_path(text,uuid) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_buyer_document_path(text,uuid) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_buyer_document_path(text,uuid) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_buyer_document_path(text,uuid) TO service_role$q0$;
  END IF;
END $d3_3$;
DO $d3_4$ BEGIN
  IF to_regprocedure('public.get_deal_room_by_token(text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.get_deal_room_by_token(text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.get_deal_room_by_token(text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_deal_room_by_token(text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_deal_room_by_token(text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.get_deal_room_by_token(text) TO service_role$q0$;
  END IF;
END $d3_4$;
DO $d3_5$ BEGIN
  IF to_regprocedure('public.increment_form_view(text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.increment_form_view(text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.increment_form_view(text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_form_view(text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_form_view(text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_form_view(text) TO service_role$q0$;
  END IF;
END $d3_5$;
DO $d3_6$ BEGIN
  IF to_regprocedure('public.increment_magnet_view(text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.increment_magnet_view(text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.increment_magnet_view(text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_magnet_view(text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_magnet_view(text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.increment_magnet_view(text) TO service_role$q0$;
  END IF;
END $d3_6$;
DO $d3_7$ BEGIN
  IF to_regprocedure('public.record_buyer_view(text,text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.record_buyer_view(text,text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.record_buyer_view(text,text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.record_buyer_view(text,text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.record_buyer_view(text,text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.record_buyer_view(text,text) TO service_role$q0$;
  END IF;
END $d3_7$;
DO $d3_8$ BEGIN
  IF to_regprocedure('public.set_created_at()') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.set_created_at()')) IS DISTINCT FROM '{"postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.set_created_at() FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.set_created_at() TO service_role$q0$;
  END IF;
END $d3_8$;
DO $d3_9$ BEGIN
  IF to_regprocedure('public.submit_public_form(text,jsonb,jsonb,text,text)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.submit_public_form(text,jsonb,jsonb,text,text)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.submit_public_form(text,jsonb,jsonb,text,text) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.submit_public_form(text,jsonb,jsonb,text,text) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.submit_public_form(text,jsonb,jsonb,text,text) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.submit_public_form(text,jsonb,jsonb,text,text) TO service_role$q0$;
  END IF;
END $d3_9$;
DO $d3_10$ BEGIN
  IF to_regprocedure('public.track_magnet_download(text,text,text,jsonb)') IS NOT NULL AND (SELECT coalesce(array_agg(x::text ORDER BY x::text), '{}') FROM pg_proc p, unnest(p.proacl) x WHERE p.oid = to_regprocedure('public.track_magnet_download(text,text,text,jsonb)')) IS DISTINCT FROM '{"=X/postgres","authenticated=X/postgres","postgres=X/postgres","service_role=X/postgres"}'::text[] THEN
    EXECUTE $q0$REVOKE ALL ON FUNCTION public.track_magnet_download(text,text,text,jsonb) FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.track_magnet_download(text,text,text,jsonb) TO PUBLIC$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.track_magnet_download(text,text,text,jsonb) TO authenticated$q0$;
    EXECUTE $q0$GRANT EXECUTE ON FUNCTION public.track_magnet_download(text,text,text,jsonb) TO service_role$q0$;
  END IF;
END $d3_10$;
DO $d3_11$ BEGIN
  IF to_regprocedure('public.get_top_customers(integer)') IS NOT NULL THEN
    EXECUTE $q0$DROP FUNCTION public.get_top_customers(integer)$q0$;
  END IF;
END $d3_11$;
DO $d3_12$ BEGIN
  IF to_regprocedure('public.get_upsell_opportunities(numeric,integer)') IS NOT NULL THEN
    EXECUTE $q0$DROP FUNCTION public.get_upsell_opportunities(numeric,integer)$q0$;
  END IF;
END $d3_12$;
DO $d3_13$ BEGIN
  IF to_regprocedure('public.search_contacts_by_nlp(uuid,text,text,text)') IS NOT NULL THEN
    EXECUTE $q0$DROP FUNCTION public.search_contacts_by_nlp(uuid,text,text,text)$q0$;
  END IF;
END $d3_13$;
DO $d3_14$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'alerts') AND g.tgname = 'trg_alerts_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_alerts_updated_at" ON "public"."alerts"$q0$;
  END IF;
END $d3_14$;
DO $d3_15$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_rules') AND g.tgname = 'set_updated_at_automation_rules' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "set_updated_at_automation_rules" ON "public"."automation_rules"$q0$;
  END IF;
END $d3_15$;
DO $d3_16$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'canned_responses') AND g.tgname = 'trg_canned_responses_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_canned_responses_updated_at" ON "public"."canned_responses"$q0$;
  END IF;
END $d3_16$;
DO $d3_17$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values') AND g.tgname = 'update_client_values_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_client_values_updated_at" ON "public"."client_values"$q0$;
  END IF;
END $d3_17$;
DO $d3_18$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'a_singu_sync_legacy_company_name' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "a_singu_sync_legacy_company_name" ON "public"."companies"$q0$;
  END IF;
END $d3_18$;
DO $d3_19$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'trg_singu_reverse_sync_company_address' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_singu_reverse_sync_company_address" ON "public"."companies"$q0$;
  END IF;
END $d3_19$;
DO $d3_20$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'update_companies_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_companies_updated_at" ON "public"."companies"$q0$;
  END IF;
END $d3_20$;
DO $d3_21$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_settings') AND g.tgname = 'update_compatibility_settings_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_compatibility_settings_updated_at" ON "public"."compatibility_settings"$q0$;
  END IF;
END $d3_21$;
DO $d3_22$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence') AND g.tgname = 'update_contact_cadence_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_contact_cadence_updated_at" ON "public"."contact_cadence"$q0$;
  END IF;
END $d3_22$;
DO $d3_23$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences') AND g.tgname = 'update_contact_preferences_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_contact_preferences_updated_at" ON "public"."contact_preferences"$q0$;
  END IF;
END $d3_23$;
DO $d3_24$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_relatives') AND g.tgname = 'update_contact_relatives_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_contact_relatives_updated_at" ON "public"."contact_relatives"$q0$;
  END IF;
END $d3_24$;
DO $d3_25$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'tr_aggregate_nlp_on_contact_change' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "tr_aggregate_nlp_on_contact_change" ON "public"."contacts"$q0$;
  END IF;
END $d3_25$;
DO $d3_26$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'tr_contact_family_history_versioning' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "tr_contact_family_history_versioning" ON "public"."contacts"$q0$;
  END IF;
END $d3_26$;
DO $d3_27$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'update_contacts_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_contacts_updated_at" ON "public"."contacts"$q0$;
  END IF;
END $d3_27$;
DO $d3_28$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_cadence_rules') AND g.tgname = 'trg_crm_cadence_rules_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_crm_cadence_rules_updated_at" ON "public"."crm_cadence_rules"$q0$;
  END IF;
END $d3_28$;
DO $d3_29$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND g.tgname = 'update_csat_surveys_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_csat_surveys_updated_at" ON "public"."csat_surveys"$q0$;
  END IF;
END $d3_29$;
DO $d3_30$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND g.tgname = 'tr_validate_deal_stage_transition' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "tr_validate_deal_stage_transition" ON "public"."deals"$q0$;
  END IF;
END $d3_30$;
DO $d3_31$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria') AND g.tgname = 'update_decision_criteria_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_decision_criteria_updated_at" ON "public"."decision_criteria"$q0$;
  END IF;
END $d3_31$;
DO $d3_32$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND g.tgname = 'trg_follow_up_approvals_v2_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_follow_up_approvals_v2_updated_at" ON "public"."follow_up_approvals_v2"$q0$;
  END IF;
END $d3_32$;
DO $d3_33$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alert_settings') AND g.tgname = 'update_health_alert_settings_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_health_alert_settings_updated_at" ON "public"."health_alert_settings"$q0$;
  END IF;
END $d3_33$;
DO $d3_34$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'knowledge_base_articles') AND g.tgname = 'trg_knowledge_base_articles_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_knowledge_base_articles_updated_at" ON "public"."knowledge_base_articles"$q0$;
  END IF;
END $d3_34$;
DO $d3_35$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_workflows') AND g.tgname = 'trg_nurturing_workflows_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_nurturing_workflows_updated_at" ON "public"."nurturing_workflows"$q0$;
  END IF;
END $d3_35$;
DO $d3_36$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_analysis') AND g.tgname = 'update_rfm_analysis_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "update_rfm_analysis_updated_at" ON "public"."rfm_analysis"$q0$;
  END IF;
END $d3_36$;
DO $d3_37$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_steps') AND g.tgname = 'trg_sequence_steps_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_sequence_steps_updated_at" ON "public"."sequence_steps"$q0$;
  END IF;
END $d3_37$;
DO $d3_38$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequences') AND g.tgname = 'trg_sequences_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_sequences_updated_at" ON "public"."sequences"$q0$;
  END IF;
END $d3_38$;
DO $d3_39$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND g.tgname = 'trg_support_tickets_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$DROP TRIGGER "trg_support_tickets_updated_at" ON "public"."support_tickets"$q0$;
  END IF;
END $d3_39$;
DO $d3_40$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'a_singu_normalize_companies' AND NOT g.tgisinternal) AND (SELECT pg_get_triggerdef(g.oid) FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'a_singu_normalize_companies') IS DISTINCT FROM 'CREATE TRIGGER a_singu_normalize_companies BEFORE INSERT OR UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION singu_companies_compat_sync()' THEN
    EXECUTE $q0$DROP TRIGGER "a_singu_normalize_companies" ON "public"."companies"$q0$;
    EXECUTE $q0$CREATE TRIGGER a_singu_normalize_companies BEFORE INSERT OR UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION singu_companies_compat_sync()$q0$;
  END IF;
END $d3_40$;
DO $d3_41$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) AND (SELECT pg_get_triggerdef(g.oid) FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events') AND g.tgname = 'set_updated_at') IS DISTINCT FROM 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.life_events FOR EACH ROW EXECUTE FUNCTION set_updated_at()' THEN
    EXECUTE $q0$DROP TRIGGER "set_updated_at" ON "public"."life_events"$q0$;
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.life_events FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_41$;
DO $d3_42$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'alerts' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'alerts') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.alerts FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_42$;
DO $d3_43$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'alerts' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'alerts') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.alerts FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_43$;
DO $d3_44$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_rules' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_rules') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.automation_rules FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_44$;
DO $d3_45$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_rules' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_rules') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.automation_rules FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_45$;
DO $d3_46$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_homologations' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_homologations') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.carrier_homologations FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_46$;
DO $d3_47$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_qualification_config' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_qualification_config') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.carrier_qualification_config FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_47$;
DO $d3_48$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.carrier_scores FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_48$;
DO $d3_49$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carriers' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carriers') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.carriers FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_49$;
DO $d3_50$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carriers' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carriers') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.carriers FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_50$;
DO $d3_51$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.client_values FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_51$;
DO $d3_52$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.client_values FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_52$;
DO $d3_53$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.communication_preferences FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_53$;
DO $d3_54$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.communication_preferences FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_54$;
DO $d3_55$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_55$;
DO $d3_56$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND g.tgname = 'trg_companies_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_companies_updated_at BEFORE UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION update_updated_at()$q0$;
  END IF;
END $d3_56$;
DO $d3_57$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_addresses FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_57$;
DO $d3_58$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses') AND g.tgname = 'tr_company_addresses_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER tr_company_addresses_updated_at BEFORE UPDATE ON public.company_addresses FOR EACH ROW EXECUTE FUNCTION update_updated_at()$q0$;
  END IF;
END $d3_58$;
DO $d3_59$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_emails' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_emails') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_emails FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_59$;
DO $d3_60$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_phones' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_phones') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_phones FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_60$;
DO $d3_61$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_settings' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_settings') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.compatibility_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_61$;
DO $d3_62$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_settings' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_settings') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.compatibility_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_62$;
DO $d3_63$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_cadence FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_63$;
DO $d3_64$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_cadence FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_64$;
DO $d3_65$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_preferences FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_65$;
DO $d3_66$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_preferences FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_66$;
DO $d3_67$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_relatives' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_relatives') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_relatives FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_67$;
DO $d3_68$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_relatives' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_relatives') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_relatives FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_68$;
DO $d3_69$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_69$;
DO $d3_70$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'tr_sync_contact_fields_dynamic' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER tr_sync_contact_fields_dynamic BEFORE INSERT OR UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION sync_contact_fields_dynamic()$q0$;
  END IF;
END $d3_70$;
DO $d3_71$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND g.tgname = 'trg_contacts_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_contacts_updated_at BEFORE UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION update_updated_at()$q0$;
  END IF;
END $d3_71$;
DO $d3_72$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND g.tgname = 'trg_deals_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_deals_updated_at BEFORE UPDATE ON public.deals FOR EACH ROW EXECUTE FUNCTION update_updated_at()$q0$;
  END IF;
END $d3_72$;
DO $d3_73$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.decision_criteria FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_73$;
DO $d3_74$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.decision_criteria FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_74$;
DO $d3_75$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_conversion_metrics' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_conversion_metrics') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.disc_conversion_metrics FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_75$;
DO $d3_76$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_conversion_metrics' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_conversion_metrics') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.disc_conversion_metrics FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_76$;
DO $d3_77$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_profile_config' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_profile_config') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.disc_profile_config FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_77$;
DO $d3_78$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alert_settings' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alert_settings') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.health_alert_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_78$;
DO $d3_79$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alert_settings' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alert_settings') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.health_alert_settings FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_79$;
DO $d3_80$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.life_events FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_80$;
DO $d3_81$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lux_intelligence' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lux_intelligence') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.lux_intelligence FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_81$;
DO $d3_82$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lux_intelligence' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lux_intelligence') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.lux_intelligence FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_82$;
DO $d3_83$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.pipeline_stages FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_83$;
DO $d3_84$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.pipelines FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_84$;
DO $d3_85$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'profiles' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'profiles') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_85$;
DO $d3_86$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history') AND g.tgname = 'update_purchase_history_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER update_purchase_history_updated_at BEFORE UPDATE ON public.purchase_history FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()$q0$;
  END IF;
END $d3_86$;
DO $d3_87$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_segment_config' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_segment_config') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.rfm_segment_config FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_87$;
DO $d3_88$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.sales FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_88$;
DO $d3_89$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.supplier_homologations FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_89$;
DO $d3_90$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_qualification_config' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_qualification_config') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.supplier_qualification_config FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_90$;
DO $d3_91$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_scores' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_scores') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.supplier_scores FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_91$;
DO $d3_92$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suppliers' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suppliers') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.suppliers FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_92$;
DO $d3_93$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suppliers' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suppliers') AND g.tgname = 'trg_set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.suppliers FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_93$;
DO $d3_94$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_bundles' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_bundles') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.trigger_bundles FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_94$;
DO $d3_95$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'uapi_sessions' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'uapi_sessions') AND g.tgname = 'set_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.uapi_sessions FOR EACH ROW EXECUTE FUNCTION set_updated_at()$q0$;
  END IF;
END $d3_95$;
DO $d3_96$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_instances' AND c.relkind IN ('r','p')) AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_instances') AND g.tgname = 'update_whatsapp_instances_updated_at' AND NOT g.tgisinternal) THEN
    EXECUTE $q0$CREATE TRIGGER update_whatsapp_instances_updated_at BEFORE UPDATE ON public.whatsapp_instances FOR EACH ROW EXECUTE FUNCTION update_updated_at_column()$q0$;
  END IF;
END $d3_96$;
DO $d3_97$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses') AND g.tgname = 'trg_singu_sync_company_address' AND g.tgenabled <> 'D') THEN
    EXECUTE $q0$ALTER TABLE "public"."company_addresses" DISABLE TRIGGER "trg_singu_sync_company_address"$q0$;
  END IF;
END $d3_97$;
DO $d3_98$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_emails') AND g.tgname = 'trg_company_emails_normalizar' AND g.tgenabled <> 'D') THEN
    EXECUTE $q0$ALTER TABLE "public"."company_emails" DISABLE TRIGGER "trg_company_emails_normalizar"$q0$;
  END IF;
END $d3_98$;
DO $d3_99$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys_public' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."csat_surveys_public"$q0$;
  END IF;
END $d3_99$;
DO $d3_100$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'v_contact_behavior_audit' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."v_contact_behavior_audit"$q0$;
  END IF;
END $d3_100$;
DO $d3_101$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_contacts_nlp' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."vw_contacts_nlp"$q0$;
  END IF;
END $d3_101$;
DO $d3_102$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_lalamove_plus_alerts' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."vw_lalamove_plus_alerts"$q0$;
  END IF;
END $d3_102$;
DO $d3_103$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_suppliers' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."vw_suppliers"$q0$;
  END IF;
END $d3_103$;
DO $d3_104$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_suppliers_completo' AND c.relkind IN ('v')) THEN
    EXECUTE $q0$DROP VIEW "public"."vw_suppliers_completo"$q0$;
  END IF;
END $d3_104$;
DO $d3_105$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'push_subscriptions_safe' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'push_subscriptions_safe')) IS DISTINCT FROM $q0$ SELECT id,
    user_id,
    endpoint,
    created_at
   FROM push_subscriptions;$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."push_subscriptions_safe"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."push_subscriptions_safe" WITH (security_invoker=on) AS  SELECT id,
    user_id,
    endpoint,
    created_at
   FROM push_subscriptions$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."push_subscriptions_safe" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."push_subscriptions_safe" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."push_subscriptions_safe" TO service_role$q0$;
  END IF;
END $d3_105$;
DO $d3_106$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'v_bitrix_coverage' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'v_bitrix_coverage')) IS DISTINCT FROM $q0$ SELECT count(*) AS total,
    count(*) FILTER (WHERE (bitrix_contact_id IS NOT NULL)) AS com_vinculo,
    count(*) FILTER (WHERE (bitrix_contact_id IS NULL)) AS sem_vinculo
   FROM contacts c
  WHERE (deleted_at IS NULL);$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."v_bitrix_coverage"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."v_bitrix_coverage" WITH (security_invoker=true) AS  SELECT count(*) AS total,
    count(*) FILTER (WHERE (bitrix_contact_id IS NOT NULL)) AS com_vinculo,
    count(*) FILTER (WHERE (bitrix_contact_id IS NULL)) AS sem_vinculo
   FROM contacts c
  WHERE (deleted_at IS NULL)$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."v_bitrix_coverage" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT SELECT, MAINTAIN ON "public"."v_bitrix_coverage" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."v_bitrix_coverage" TO service_role$q0$;
  END IF;
END $d3_106$;
DO $d3_107$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'v_entities' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'v_entities')) IS DISTINCT FROM $q0$ SELECT 'company'::entity_type AS entity_type,
    c.id,
    COALESCE(c.nome_crm, c.nome_fantasia, c.razao_social) AS display_name,
    (( SELECT ce.email
           FROM company_emails ce
          WHERE (ce.company_id = c.id)
         LIMIT 1))::text AS email,
    (( SELECT cp.numero
           FROM company_phones cp
          WHERE (cp.company_id = c.id)
         LIMIT 1))::text AS phone,
    c.created_at,
    c.updated_at
   FROM companies c
UNION ALL
 SELECT 'contact'::entity_type AS entity_type,
    p.id,
    TRIM(BOTH FROM concat_ws(' '::text, p.first_name, p.last_name)) AS display_name,
    p.email,
    p.phone,
    p.created_at,
    p.updated_at
   FROM contacts p;$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."v_entities"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."v_entities" WITH (security_invoker=true) AS  SELECT 'company'::entity_type AS entity_type,
    c.id,
    COALESCE(c.nome_crm, c.nome_fantasia, c.razao_social) AS display_name,
    (( SELECT ce.email
           FROM company_emails ce
          WHERE (ce.company_id = c.id)
         LIMIT 1))::text AS email,
    (( SELECT cp.numero
           FROM company_phones cp
          WHERE (cp.company_id = c.id)
         LIMIT 1))::text AS phone,
    c.created_at,
    c.updated_at
   FROM companies c
UNION ALL
 SELECT 'contact'::entity_type AS entity_type,
    p.id,
    TRIM(BOTH FROM concat_ws(' '::text, p.first_name, p.last_name)) AS display_name,
    p.email,
    p.phone,
    p.created_at,
    p.updated_at
   FROM contacts p$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."v_entities" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."v_entities" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."v_entities" TO service_role$q0$;
  END IF;
END $d3_107$;
DO $d3_108$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_active_alerts' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_active_alerts')) IS DISTINCT FROM $q0$ SELECT ia.id,
    ia.alert_type,
    ia.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ia.company_id,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ia.days_inactive,
    ia.last_interaction_date,
    ia.severity,
    ia.risk_score,
    ia.recommended_actions,
    ia.urgency_reason,
    ia.status,
    ia.detected_at,
        CASE ia.severity
            WHEN 'critical'::text THEN '🔴 CRÍTICO'::text
            WHEN 'high'::text THEN '🟠 ALTO'::text
            WHEN 'medium'::text THEN '🟡 MÉDIO'::text
            ELSE '🟢 BAIXO'::text
        END AS severity_label,
        CASE ia.alert_type
            WHEN 'contact_inactive'::text THEN '😴 Contato Inativo'::character varying
            WHEN 'company_inactive'::text THEN '🏢 Empresa Inativa'::character varying
            WHEN 'deal_stalled'::text THEN '⏸️ Negócio Parado'::character varying
            WHEN 'engagement_drop'::text THEN '📉 Queda de Engajamento'::character varying
            ELSE ia.alert_type
        END AS type_label
   FROM ((_dormant.inactivity_alerts ia
     LEFT JOIN contacts c ON (((c.id = ia.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = ia.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
  WHERE (((ia.status)::text = 'active'::text) AND ((ia.contact_id IS NOT NULL) OR (ia.company_id IS NOT NULL)) AND ((ia.contact_id IS NULL) OR (c.id IS NOT NULL)) AND ((ia.company_id IS NULL) OR (co.id IS NOT NULL)))
  ORDER BY
        CASE ia.severity
            WHEN 'critical'::text THEN 1
            WHEN 'high'::text THEN 2
            WHEN 'medium'::text THEN 3
            ELSE 4
        END, ia.risk_score DESC;$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_active_alerts"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_active_alerts" WITH (security_invoker=true) AS  SELECT ia.id,
    ia.alert_type,
    ia.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ia.company_id,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ia.days_inactive,
    ia.last_interaction_date,
    ia.severity,
    ia.risk_score,
    ia.recommended_actions,
    ia.urgency_reason,
    ia.status,
    ia.detected_at,
        CASE ia.severity
            WHEN 'critical'::text THEN '🔴 CRÍTICO'::text
            WHEN 'high'::text THEN '🟠 ALTO'::text
            WHEN 'medium'::text THEN '🟡 MÉDIO'::text
            ELSE '🟢 BAIXO'::text
        END AS severity_label,
        CASE ia.alert_type
            WHEN 'contact_inactive'::text THEN '😴 Contato Inativo'::character varying
            WHEN 'company_inactive'::text THEN '🏢 Empresa Inativa'::character varying
            WHEN 'deal_stalled'::text THEN '⏸️ Negócio Parado'::character varying
            WHEN 'engagement_drop'::text THEN '📉 Queda de Engajamento'::character varying
            ELSE ia.alert_type
        END AS type_label
   FROM ((_dormant.inactivity_alerts ia
     LEFT JOIN contacts c ON (((c.id = ia.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = ia.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
  WHERE (((ia.status)::text = 'active'::text) AND ((ia.contact_id IS NOT NULL) OR (ia.company_id IS NOT NULL)) AND ((ia.contact_id IS NULL) OR (c.id IS NOT NULL)) AND ((ia.company_id IS NULL) OR (co.id IS NOT NULL)))
  ORDER BY
        CASE ia.severity
            WHEN 'critical'::text THEN 1
            WHEN 'high'::text THEN 2
            WHEN 'medium'::text THEN 3
            ELSE 4
        END, ia.risk_score DESC$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_active_alerts" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_active_alerts" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_active_alerts" TO service_role$q0$;
  END IF;
END $d3_108$;
DO $d3_109$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_alertas_pendentes_vendedor' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_alertas_pendentes_vendedor')) IS DISTINCT FROM $q0$ SELECT a.id AS alerta_id,
    a.vendedor_id,
    a.vendedor_nome,
    a.customer_id,
    a.company_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    addr.cidade,
    addr.estado,
    a.tipo_alerta,
    a.severidade,
    a.titulo AS nivel,
    a.dias_sem_compra,
    a.dias_para_inativar,
    a.valor_em_risco,
    a.titulo,
    a.mensagem,
    a.acao_sugerida,
    a.status,
    a.data_referencia,
    a.created_at
   FROM ((alertas_inativacao a
     JOIN companies c ON ((c.id = a.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL));$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_alertas_pendentes_vendedor"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_alertas_pendentes_vendedor" WITH (security_invoker=true) AS  SELECT a.id AS alerta_id,
    a.vendedor_id,
    a.vendedor_nome,
    a.customer_id,
    a.company_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    addr.cidade,
    addr.estado,
    a.tipo_alerta,
    a.severidade,
    a.titulo AS nivel,
    a.dias_sem_compra,
    a.dias_para_inativar,
    a.valor_em_risco,
    a.titulo,
    a.mensagem,
    a.acao_sugerida,
    a.status,
    a.data_referencia,
    a.created_at
   FROM ((alertas_inativacao a
     JOIN companies c ON ((c.id = a.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL))$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_alertas_pendentes_vendedor" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_alertas_pendentes_vendedor" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_alertas_pendentes_vendedor" TO service_role$q0$;
  END IF;
END $d3_109$;
DO $d3_110$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_alertas_vendedor' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_alertas_vendedor')) IS DISTINCT FROM $q0$ SELECT a.vendedor_id,
    a.vendedor_nome,
    a.tipo_alerta,
        CASE
            WHEN (a.severidade = 1) THEN '🔴'::text
            WHEN (a.severidade = 2) THEN '🟠'::text
            WHEN (a.severidade = 3) THEN '🟡'::text
            ELSE '🔵'::text
        END AS icone,
    a.severidade,
    a.customer_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    a.dias_sem_compra,
    a.mensagem,
    a.acao_sugerida AS acao
   FROM (alertas_inativacao a
     JOIN companies c ON ((c.id = a.company_id)))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL));$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_alertas_vendedor"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_alertas_vendedor" WITH (security_invoker=true) AS  SELECT a.vendedor_id,
    a.vendedor_nome,
    a.tipo_alerta,
        CASE
            WHEN (a.severidade = 1) THEN '🔴'::text
            WHEN (a.severidade = 2) THEN '🟠'::text
            WHEN (a.severidade = 3) THEN '🟡'::text
            ELSE '🔵'::text
        END AS icone,
    a.severidade,
    a.customer_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    a.dias_sem_compra,
    a.mensagem,
    a.acao_sugerida AS acao
   FROM (alertas_inativacao a
     JOIN companies c ON ((c.id = a.company_id)))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL))$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_alertas_vendedor" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_alertas_vendedor" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_alertas_vendedor" TO service_role$q0$;
  END IF;
END $d3_110$;
DO $d3_111$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_contacts_sem_apelido' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_contacts_sem_apelido')) IS DISTINCT FROM $q0$ SELECT ct.id AS contact_id,
    ct.full_name,
    ct.first_name,
    ct.nome_tratamento,
    ct.apelido,
    ct.cargo,
    ( SELECT ce.email
           FROM contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    ( SELECT cp.numero_normalizado
           FROM contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ct.company_id,
    c.nome_crm AS empresa,
    addr.cidade,
    (( SELECT count(*) AS count
           FROM interactions i
          WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid()))))::integer AS total_interacoes,
    COALESCE(( SELECT max(i.created_at) AS max
           FROM interactions i
          WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid()))), ct.updated_at) AS ultima_interacao,
        CASE
            WHEN (ct.apelido IS NOT NULL) THEN 'OK'::text
            WHEN (EXISTS ( SELECT 1
               FROM interactions i
              WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid())))) THEN 'ALTA'::text
            WHEN (ct.company_id IS NOT NULL) THEN 'MEDIA'::text
            ELSE 'BAIXA'::text
        END AS prioridade_preenchimento
   FROM ((contacts ct
     LEFT JOIN companies c ON (((c.id = ct.company_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN LATERAL ( SELECT ca.cidade
           FROM company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((ct.user_id = auth.uid()) AND (ct.deleted_at IS NULL) AND (ct.apelido IS NULL));$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_contacts_sem_apelido"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_contacts_sem_apelido" WITH (security_invoker=true) AS  SELECT ct.id AS contact_id,
    ct.full_name,
    ct.first_name,
    ct.nome_tratamento,
    ct.apelido,
    ct.cargo,
    ( SELECT ce.email
           FROM contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    ( SELECT cp.numero_normalizado
           FROM contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ct.company_id,
    c.nome_crm AS empresa,
    addr.cidade,
    (( SELECT count(*) AS count
           FROM interactions i
          WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid()))))::integer AS total_interacoes,
    COALESCE(( SELECT max(i.created_at) AS max
           FROM interactions i
          WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid()))), ct.updated_at) AS ultima_interacao,
        CASE
            WHEN (ct.apelido IS NOT NULL) THEN 'OK'::text
            WHEN (EXISTS ( SELECT 1
               FROM interactions i
              WHERE ((i.contact_id = ct.id) AND (i.user_id = auth.uid())))) THEN 'ALTA'::text
            WHEN (ct.company_id IS NOT NULL) THEN 'MEDIA'::text
            ELSE 'BAIXA'::text
        END AS prioridade_preenchimento
   FROM ((contacts ct
     LEFT JOIN companies c ON (((c.id = ct.company_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN LATERAL ( SELECT ca.cidade
           FROM company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((ct.user_id = auth.uid()) AND (ct.deleted_at IS NULL) AND (ct.apelido IS NULL))$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_contacts_sem_apelido" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_contacts_sem_apelido" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_contacts_sem_apelido" TO service_role$q0$;
  END IF;
END $d3_111$;
DO $d3_112$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_historico_alertas' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_historico_alertas')) IS DISTINCT FROM $q0$ SELECT ai.id AS alerta_id,
    ai.vendedor_id,
    ai.vendedor_nome,
    c.nome_crm AS empresa,
    ai.tipo_alerta,
    ai.severidade,
    ai.dias_sem_compra,
    ai.valor_em_risco,
    ai.status,
    ai.data_referencia AS data_alerta,
    ai.created_at,
    ai.resolvido_em,
    ai.resolvido_por_nome,
    ai.observacao_resolucao,
        CASE
            WHEN (ai.resolvido_em IS NOT NULL) THEN (EXTRACT(epoch FROM (ai.resolvido_em - ai.created_at)) / (3600)::numeric)
            ELSE NULL::numeric
        END AS horas_para_resolver
   FROM (alertas_inativacao ai
     JOIN companies c ON ((ai.company_id = c.id)))
  ORDER BY ai.created_at DESC;$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_historico_alertas"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_historico_alertas" WITH (security_invoker=true) AS  SELECT ai.id AS alerta_id,
    ai.vendedor_id,
    ai.vendedor_nome,
    c.nome_crm AS empresa,
    ai.tipo_alerta,
    ai.severidade,
    ai.dias_sem_compra,
    ai.valor_em_risco,
    ai.status,
    ai.data_referencia AS data_alerta,
    ai.created_at,
    ai.resolvido_em,
    ai.resolvido_por_nome,
    ai.observacao_resolucao,
        CASE
            WHEN (ai.resolvido_em IS NOT NULL) THEN (EXTRACT(epoch FROM (ai.resolvido_em - ai.created_at)) / (3600)::numeric)
            ELSE NULL::numeric
        END AS horas_para_resolver
   FROM (alertas_inativacao ai
     JOIN companies c ON ((ai.company_id = c.id)))
  ORDER BY ai.created_at DESC$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_historico_alertas" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_historico_alertas" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_historico_alertas" TO service_role$q0$;
  END IF;
END $d3_112$;
DO $d3_113$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_interacoes_sem_apelido' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_interacoes_sem_apelido')) IS DISTINCT FROM $q0$ SELECT i.id AS interaction_id,
    i.contact_id,
    ((c.first_name || ' '::text) || COALESCE(c.last_name, ''::text)) AS full_name,
    NULL::text AS nome_tratamento,
    i.company_id,
    co.nome_crm AS empresa,
    i.channel AS canal,
    i.data_interacao,
    i.created_by,
    i.usuario_responsavel_id AS vendedor,
    i.user_id
   FROM ((interactions i
     JOIN contacts c ON (((c.id = i.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = i.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
  WHERE (i.user_id = auth.uid());$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_interacoes_sem_apelido"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_interacoes_sem_apelido" WITH (security_invoker=true) AS  SELECT i.id AS interaction_id,
    i.contact_id,
    ((c.first_name || ' '::text) || COALESCE(c.last_name, ''::text)) AS full_name,
    NULL::text AS nome_tratamento,
    i.company_id,
    co.nome_crm AS empresa,
    i.channel AS canal,
    i.data_interacao,
    i.created_by,
    i.usuario_responsavel_id AS vendedor,
    i.user_id
   FROM ((interactions i
     JOIN contacts c ON (((c.id = i.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = i.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
  WHERE (i.user_id = auth.uid())$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_interacoes_sem_apelido" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_interacoes_sem_apelido" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_interacoes_sem_apelido" TO service_role$q0$;
  END IF;
END $d3_113$;
DO $d3_114$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_pending_followups' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_pending_followups')) IS DISTINCT FROM $q0$ SELECT i.id AS interaction_id,
    i.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS contact_email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    i.title AS interaction_title,
    i.type AS interaction_type,
    COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) AS follow_up_date,
    i.conteudo AS follow_up_notes,
    p.full_name AS owner_name,
    p.email AS owner_email,
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 'CRÍTICO - Muito atrasado'::text
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '2 days'::interval)) THEN 'ATRASADO'::text
            WHEN ((COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))::date = CURRENT_DATE) THEN 'VENCIDO HOJE'::text
            WHEN ((COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))::date = (CURRENT_DATE + 1)) THEN 'AMANHÃ'::text
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '7 days'::interval)) THEN 'ESTA SEMANA'::text
            ELSE 'FUTURO'::text
        END AS followup_status,
    (EXTRACT(day FROM (now() - COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))))::integer AS days_overdue,
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 1
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < now()) THEN 2
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '1 day'::interval)) THEN 3
            ELSE 4
        END AS priority,
    da.primary_profile AS contact_disc,
    c.relationship_score AS closing_score
   FROM ((((interactions i
     JOIN contacts c ON (((c.id = i.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = c.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
     LEFT JOIN profiles p ON ((p.id = i.user_id)))
     LEFT JOIN LATERAL ( SELECT d.primary_profile
           FROM disc_analysis_history d
          WHERE ((d.contact_id = c.id) AND (d.user_id = auth.uid()))
          ORDER BY d.analyzed_at DESC, d.id DESC
         LIMIT 1) da ON (true))
  WHERE ((i.user_id = auth.uid()) AND ((i.follow_up_required = true) OR (i.requer_followup = true)) AND ((i.followup_concluido = false) OR (i.followup_concluido IS NULL)) AND (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) IS NOT NULL))
  ORDER BY
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 1
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < now()) THEN 2
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '1 day'::interval)) THEN 3
            ELSE 4
        END, COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup);$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_pending_followups"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_pending_followups" WITH (security_invoker=true) AS  SELECT i.id AS interaction_id,
    i.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS contact_email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    i.title AS interaction_title,
    i.type AS interaction_type,
    COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) AS follow_up_date,
    i.conteudo AS follow_up_notes,
    p.full_name AS owner_name,
    p.email AS owner_email,
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 'CRÍTICO - Muito atrasado'::text
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '2 days'::interval)) THEN 'ATRASADO'::text
            WHEN ((COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))::date = CURRENT_DATE) THEN 'VENCIDO HOJE'::text
            WHEN ((COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))::date = (CURRENT_DATE + 1)) THEN 'AMANHÃ'::text
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '7 days'::interval)) THEN 'ESTA SEMANA'::text
            ELSE 'FUTURO'::text
        END AS followup_status,
    (EXTRACT(day FROM (now() - COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup))))::integer AS days_overdue,
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 1
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < now()) THEN 2
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '1 day'::interval)) THEN 3
            ELSE 4
        END AS priority,
    da.primary_profile AS contact_disc,
    c.relationship_score AS closing_score
   FROM ((((interactions i
     JOIN contacts c ON (((c.id = i.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))
     LEFT JOIN companies co ON (((co.id = c.company_id) AND (co.user_id = auth.uid()) AND (co.deleted_at IS NULL))))
     LEFT JOIN profiles p ON ((p.id = i.user_id)))
     LEFT JOIN LATERAL ( SELECT d.primary_profile
           FROM disc_analysis_history d
          WHERE ((d.contact_id = c.id) AND (d.user_id = auth.uid()))
          ORDER BY d.analyzed_at DESC, d.id DESC
         LIMIT 1) da ON (true))
  WHERE ((i.user_id = auth.uid()) AND ((i.follow_up_required = true) OR (i.requer_followup = true)) AND ((i.followup_concluido = false) OR (i.followup_concluido IS NULL)) AND (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) IS NOT NULL))
  ORDER BY
        CASE
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() - '7 days'::interval)) THEN 1
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < now()) THEN 2
            WHEN (COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup) < (now() + '1 day'::interval)) THEN 3
            ELSE 4
        END, COALESCE((i.follow_up_date)::timestamp with time zone, i.data_followup)$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_pending_followups" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_pending_followups" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_pending_followups" TO service_role$q0$;
  END IF;
END $d3_114$;
DO $d3_115$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_resumo_alertas_vendedor' AND c.relkind IN ('v')) AND pg_get_viewdef((SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vw_resumo_alertas_vendedor')) IS DISTINCT FROM $q0$ SELECT vendedor_id,
    vendedor_nome,
    count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text))) AS alertas_inativar,
    count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text))) AS alertas_criticos,
    count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text))) AS alertas_risco,
    count(*) FILTER (WHERE (status = 'PENDENTE'::text)) AS total_pendentes,
    count(*) FILTER (WHERE (status = 'EM_ANDAMENTO'::text)) AS total_em_andamento,
    COALESCE(sum(valor_em_risco) FILTER (WHERE (status = 'PENDENTE'::text)), (0)::numeric) AS valor_total_em_risco,
    min(dias_para_inativar) FILTER (WHERE ((status = 'PENDENTE'::text) AND (dias_para_inativar > 0))) AS dias_mais_urgente,
        CASE
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('⚠️ '::text || count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) para INATIVAR!'::text)
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('🔴 '::text || count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) em situação CRÍTICA!'::text)
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('🟠 '::text || count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) em RISCO'::text)
            ELSE '✅ Nenhum alerta pendente'::text
        END AS mensagem_resumo
   FROM alertas_inativacao ai
  WHERE (vendedor_id IS NOT NULL)
  GROUP BY vendedor_id, vendedor_nome;$q0$ THEN
    EXECUTE $q0$DROP VIEW "public"."vw_resumo_alertas_vendedor"$q0$;
    EXECUTE $q0$CREATE VIEW "public"."vw_resumo_alertas_vendedor" WITH (security_invoker=true) AS  SELECT vendedor_id,
    vendedor_nome,
    count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text))) AS alertas_inativar,
    count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text))) AS alertas_criticos,
    count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text))) AS alertas_risco,
    count(*) FILTER (WHERE (status = 'PENDENTE'::text)) AS total_pendentes,
    count(*) FILTER (WHERE (status = 'EM_ANDAMENTO'::text)) AS total_em_andamento,
    COALESCE(sum(valor_em_risco) FILTER (WHERE (status = 'PENDENTE'::text)), (0)::numeric) AS valor_total_em_risco,
    min(dias_para_inativar) FILTER (WHERE ((status = 'PENDENTE'::text) AND (dias_para_inativar > 0))) AS dias_mais_urgente,
        CASE
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('⚠️ '::text || count(*) FILTER (WHERE ((tipo_alerta = 'INATIVAR'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) para INATIVAR!'::text)
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('🔴 '::text || count(*) FILTER (WHERE ((tipo_alerta = 'CRITICO'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) em situação CRÍTICA!'::text)
            WHEN (count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text))) > 0) THEN (('🟠 '::text || count(*) FILTER (WHERE ((tipo_alerta = 'RISCO'::text) AND (status = 'PENDENTE'::text)))) || ' cliente(s) em RISCO'::text)
            ELSE '✅ Nenhum alerta pendente'::text
        END AS mensagem_resumo
   FROM alertas_inativacao ai
  WHERE (vendedor_id IS NOT NULL)
  GROUP BY vendedor_id, vendedor_nome$q0$;
    EXECUTE $q0$REVOKE ALL ON "public"."vw_resumo_alertas_vendedor" FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, MAINTAIN ON "public"."vw_resumo_alertas_vendedor" TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON "public"."vw_resumo_alertas_vendedor" TO service_role$q0$;
  END IF;
END $d3_115$;
DO $d3_116$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_account_plans') AND k.conname = 'abm_account_plans_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_account_plans" DROP CONSTRAINT "abm_account_plans_account_id_fkey"$q0$;
  END IF;
END $d3_116$;
DO $d3_117$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts') AND k.conname = 'abm_accounts_parent_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_accounts" DROP CONSTRAINT "abm_accounts_parent_account_id_fkey"$q0$;
  END IF;
END $d3_117$;
DO $d3_118$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee') AND k.conname = 'abm_buying_committee_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_buying_committee" DROP CONSTRAINT "abm_buying_committee_account_id_fkey"$q0$;
  END IF;
END $d3_118$;
DO $d3_119$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_whitespace_opportunities') AND k.conname = 'abm_whitespace_opportunities_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_whitespace_opportunities" DROP CONSTRAINT "abm_whitespace_opportunities_account_id_fkey"$q0$;
  END IF;
END $d3_119$;
DO $d3_120$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_blocked_log') AND k.conname = 'access_blocked_log_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."access_blocked_log" DROP CONSTRAINT "access_blocked_log_user_id_fkey"$q0$;
  END IF;
END $d3_120$;
DO $d3_121$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_security_settings') AND k.conname = 'access_security_settings_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."access_security_settings" DROP CONSTRAINT "access_security_settings_user_id_fkey"$q0$;
  END IF;
END $d3_121$;
DO $d3_122$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_chat_messages') AND k.conname = 'ai_chat_messages_thread_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_chat_messages" DROP CONSTRAINT "ai_chat_messages_thread_id_fkey"$q0$;
  END IF;
END $d3_122$;
DO $d3_123$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND k.conname = 'ai_recommendation_audit_logs_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_audit_logs" DROP CONSTRAINT "ai_recommendation_audit_logs_contact_id_fkey"$q0$;
  END IF;
END $d3_123$;
DO $d3_124$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND k.conname = 'ai_recommendation_audit_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_audit_logs" DROP CONSTRAINT "ai_recommendation_audit_logs_user_id_fkey"$q0$;
  END IF;
END $d3_124$;
DO $d3_125$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_logs') AND k.conname = 'ai_recommendation_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_logs" DROP CONSTRAINT "ai_recommendation_logs_user_id_fkey"$q0$;
  END IF;
END $d3_125$;
DO $d3_126$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND k.conname = 'ai_tone_preferences_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_tone_preferences" DROP CONSTRAINT "ai_tone_preferences_company_id_fkey"$q0$;
  END IF;
END $d3_126$;
DO $d3_127$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND k.conname = 'ai_tone_preferences_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_tone_preferences" DROP CONSTRAINT "ai_tone_preferences_user_id_fkey"$q0$;
  END IF;
END $d3_127$;
DO $d3_128$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'applied_objection_responses') AND k.conname = 'applied_objection_responses_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."applied_objection_responses" DROP CONSTRAINT "applied_objection_responses_user_id_fkey"$q0$;
  END IF;
END $d3_128$;
DO $d3_129$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'canned_responses') AND k.conname = 'canned_responses_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."canned_responses" DROP CONSTRAINT "canned_responses_user_id_fkey"$q0$;
  END IF;
END $d3_129$;
DO $d3_130$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores') AND k.conname = 'churn_risk_scores_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."churn_risk_scores" DROP CONSTRAINT "churn_risk_scores_contact_id_fkey"$q0$;
  END IF;
END $d3_130$;
DO $d3_131$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'city_whitelist') AND k.conname = 'city_whitelist_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."city_whitelist" DROP CONSTRAINT "city_whitelist_user_id_fkey"$q0$;
  END IF;
END $d3_131$;
DO $d3_132$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND k.conname = 'companies_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP CONSTRAINT "companies_user_id_fkey"$q0$;
  END IF;
END $d3_132$;
DO $d3_133$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND k.conname = 'competitors_user_id_name_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP CONSTRAINT "competitors_user_id_name_key"$q0$;
  END IF;
END $d3_133$;
DO $d3_134$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND k.conname = 'connection_anomalies_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_anomalies" DROP CONSTRAINT "connection_anomalies_connection_id_fkey"$q0$;
  END IF;
END $d3_134$;
DO $d3_135$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND k.conname = 'connection_anomalies_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_anomalies" DROP CONSTRAINT "connection_anomalies_webhook_id_fkey"$q0$;
  END IF;
END $d3_135$;
DO $d3_136$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_quotas') AND k.conname = 'connection_quotas_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_quotas" DROP CONSTRAINT "connection_quotas_webhook_id_fkey"$q0$;
  END IF;
END $d3_136$;
DO $d3_137$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_test_logs') AND k.conname = 'connection_test_logs_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_test_logs" DROP CONSTRAINT "connection_test_logs_connection_id_fkey"$q0$;
  END IF;
END $d3_137$;
DO $d3_138$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND k.conname = 'contact_analytical_profile_versions_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profile_versions" DROP CONSTRAINT "contact_analytical_profile_versions_contact_id_fkey"$q0$;
  END IF;
END $d3_138$;
DO $d3_139$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND k.conname = 'contact_analytical_profile_versions_profile_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profile_versions" DROP CONSTRAINT "contact_analytical_profile_versions_profile_id_fkey"$q0$;
  END IF;
END $d3_139$;
DO $d3_140$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND k.conname = 'contact_analytical_profiles_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profiles" DROP CONSTRAINT "contact_analytical_profiles_contact_id_fkey"$q0$;
  END IF;
END $d3_140$;
DO $d3_141$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND k.conname = 'contact_analytical_profiles_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profiles" DROP CONSTRAINT "contact_analytical_profiles_user_id_fkey"$q0$;
  END IF;
END $d3_141$;
DO $d3_142$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND k.conname = 'contact_automation_settings_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_automation_settings" DROP CONSTRAINT "contact_automation_settings_contact_id_fkey"$q0$;
  END IF;
END $d3_142$;
DO $d3_143$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND k.conname = 'contact_automation_settings_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_automation_settings" DROP CONSTRAINT "contact_automation_settings_user_id_fkey"$q0$;
  END IF;
END $d3_143$;
DO $d3_144$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND k.conname = 'contact_behavior_approver_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_behavior" DROP CONSTRAINT "contact_behavior_approver_id_fkey"$q0$;
  END IF;
END $d3_144$;
DO $d3_145$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND k.conname = 'contact_behavior_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_behavior" DROP CONSTRAINT "contact_behavior_contact_id_fkey"$q0$;
  END IF;
END $d3_145$;
DO $d3_146$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_business_context') AND k.conname = 'contact_business_context_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_business_context" DROP CONSTRAINT "contact_business_context_contact_id_fkey"$q0$;
  END IF;
END $d3_146$;
DO $d3_147$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_decision_making') AND k.conname = 'contact_decision_making_approver_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_decision_making" DROP CONSTRAINT "contact_decision_making_approver_id_fkey"$q0$;
  END IF;
END $d3_147$;
DO $d3_148$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_rapport_strategy') AND k.conname = 'contact_rapport_strategy_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_rapport_strategy" DROP CONSTRAINT "contact_rapport_strategy_contact_id_fkey"$q0$;
  END IF;
END $d3_148$;
DO $d3_149$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_report_overrides') AND k.conname = 'contact_report_overrides_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_report_overrides" DROP CONSTRAINT "contact_report_overrides_contact_id_fkey"$q0$;
  END IF;
END $d3_149$;
DO $d3_150$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND k.conname = 'contacts_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP CONSTRAINT "contacts_user_id_fkey"$q0$;
  END IF;
END $d3_150$;
DO $d3_151$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND k.conname = 'conversation_analyses_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."conversation_analyses" DROP CONSTRAINT "conversation_analyses_contact_id_fkey"$q0$;
  END IF;
END $d3_151$;
DO $d3_152$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND k.conname = 'conversation_analyses_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."conversation_analyses" DROP CONSTRAINT "conversation_analyses_interaction_id_fkey"$q0$;
  END IF;
END $d3_152$;
DO $d3_153$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND k.conname = 'csat_surveys_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."csat_surveys" DROP CONSTRAINT "csat_surveys_user_id_fkey"$q0$;
  END IF;
END $d3_153$;
DO $d3_154$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_field_values') AND k.conname = 'custom_field_values_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."custom_field_values" DROP CONSTRAINT "custom_field_values_user_id_fkey"$q0$;
  END IF;
END $d3_154$;
DO $d3_155$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_fields') AND k.conname = 'custom_fields_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."custom_fields" DROP CONSTRAINT "custom_fields_user_id_fkey"$q0$;
  END IF;
END $d3_155$;
DO $d3_156$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_forecasts') AND k.conname = 'deal_forecasts_period_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_forecasts" DROP CONSTRAINT "deal_forecasts_period_id_fkey"$q0$;
  END IF;
END $d3_156$;
DO $d3_157$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_activities') AND k.conname = 'deal_room_activities_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_activities" DROP CONSTRAINT "deal_room_activities_room_id_fkey"$q0$;
  END IF;
END $d3_157$;
DO $d3_158$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_comments') AND k.conname = 'deal_room_comments_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_comments" DROP CONSTRAINT "deal_room_comments_room_id_fkey"$q0$;
  END IF;
END $d3_158$;
DO $d3_159$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents') AND k.conname = 'deal_room_documents_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_documents" DROP CONSTRAINT "deal_room_documents_room_id_fkey"$q0$;
  END IF;
END $d3_159$;
DO $d3_160$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_milestones') AND k.conname = 'deal_room_milestones_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_milestones" DROP CONSTRAINT "deal_room_milestones_room_id_fkey"$q0$;
  END IF;
END $d3_160$;
DO $d3_161$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders') AND k.conname = 'deal_room_stakeholders_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_stakeholders" DROP CONSTRAINT "deal_room_stakeholders_room_id_fkey"$q0$;
  END IF;
END $d3_161$;
DO $d3_162$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND k.conname = 'deals_pipeline_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP CONSTRAINT "deals_pipeline_id_fkey"$q0$;
  END IF;
END $d3_162$;
DO $d3_163$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND k.conname = 'deals_stage_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP CONSTRAINT "deals_stage_id_fkey"$q0$;
  END IF;
END $d3_163$;
DO $d3_164$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND k.conname = 'device_login_notifications_device_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."device_login_notifications" DROP CONSTRAINT "device_login_notifications_device_id_fkey"$q0$;
  END IF;
END $d3_164$;
DO $d3_165$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND k.conname = 'device_login_notifications_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."device_login_notifications" DROP CONSTRAINT "device_login_notifications_user_id_fkey"$q0$;
  END IF;
END $d3_165$;
DO $d3_166$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_company_id_fkey"$q0$;
  END IF;
END $d3_166$;
DO $d3_167$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_contact_id_fkey"$q0$;
  END IF;
END $d3_167$;
DO $d3_168$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_template_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_template_id_fkey"$q0$;
  END IF;
END $d3_168$;
DO $d3_169$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views') AND k.conname = 'document_views_signature_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_views" DROP CONSTRAINT "document_views_signature_id_fkey"$q0$;
  END IF;
END $d3_169$;
DO $d3_170$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND k.conname = 'email_campaigns_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP CONSTRAINT "email_campaigns_user_id_fkey"$q0$;
  END IF;
END $d3_170$;
DO $d3_171$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results') AND k.conname = 'email_finder_results_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_finder_results" DROP CONSTRAINT "email_finder_results_contact_id_fkey"$q0$;
  END IF;
END $d3_171$;
DO $d3_172$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications') AND k.conname = 'email_verifications_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_verifications" DROP CONSTRAINT "email_verifications_contact_id_fkey"$q0$;
  END IF;
END $d3_172$;
DO $d3_173$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_relationships') AND k.conname = 'entity_relationships_created_by_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."entity_relationships" DROP CONSTRAINT "entity_relationships_created_by_fkey"$q0$;
  END IF;
END $d3_173$;
DO $d3_174$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'error_logs') AND k.conname = 'error_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."error_logs" DROP CONSTRAINT "error_logs_user_id_fkey"$q0$;
  END IF;
END $d3_174$;
DO $d3_175$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals') AND k.conname = 'follow_up_approvals_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."follow_up_approvals" DROP CONSTRAINT "follow_up_approvals_user_id_fkey"$q0$;
  END IF;
END $d3_175$;
DO $d3_176$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND k.conname = 'follow_up_approvals_v2_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."follow_up_approvals_v2" DROP CONSTRAINT "follow_up_approvals_v2_user_id_fkey"$q0$;
  END IF;
END $d3_176$;
DO $d3_177$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_categories_history') AND k.conname = 'forecast_categories_history_deal_forecast_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."forecast_categories_history" DROP CONSTRAINT "forecast_categories_history_deal_forecast_id_fkey"$q0$;
  END IF;
END $d3_177$;
DO $d3_178$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_snapshots') AND k.conname = 'forecast_snapshots_period_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."forecast_snapshots" DROP CONSTRAINT "forecast_snapshots_period_id_fkey"$q0$;
  END IF;
END $d3_178$;
DO $d3_179$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions') AND k.conname = 'form_submissions_form_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."form_submissions" DROP CONSTRAINT "form_submissions_form_id_fkey"$q0$;
  END IF;
END $d3_179$;
DO $d3_180$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'geo_allowed_countries') AND k.conname = 'geo_allowed_countries_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."geo_allowed_countries" DROP CONSTRAINT "geo_allowed_countries_user_id_fkey"$q0$;
  END IF;
END $d3_180$;
DO $d3_181$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND k.conname = 'handoff_requests_from_member_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."handoff_requests" DROP CONSTRAINT "handoff_requests_from_member_id_fkey"$q0$;
  END IF;
END $d3_181$;
DO $d3_182$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND k.conname = 'handoff_requests_to_member_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."handoff_requests" DROP CONSTRAINT "handoff_requests_to_member_id_fkey"$q0$;
  END IF;
END $d3_182$;
DO $d3_183$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq') AND k.conname = 'incoming_webhook_dlq_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."incoming_webhook_dlq" DROP CONSTRAINT "incoming_webhook_dlq_webhook_id_fkey"$q0$;
  END IF;
END $d3_183$;
DO $d3_184$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_logs') AND k.conname = 'incoming_webhook_logs_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."incoming_webhook_logs" DROP CONSTRAINT "incoming_webhook_logs_webhook_id_fkey"$q0$;
  END IF;
END $d3_184$;
DO $d3_185$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND k.conname = 'insights_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."insights" DROP CONSTRAINT "insights_user_id_fkey"$q0$;
  END IF;
END $d3_185$;
DO $d3_186$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND k.conname = 'intent_signals_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."intent_signals" DROP CONSTRAINT "intent_signals_company_id_fkey"$q0$;
  END IF;
END $d3_186$;
DO $d3_187$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND k.conname = 'intent_signals_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."intent_signals" DROP CONSTRAINT "intent_signals_contact_id_fkey"$q0$;
  END IF;
END $d3_187$;
DO $d3_188$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_company_id_fkey"$q0$;
  END IF;
END $d3_188$;
DO $d3_189$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_contact_id_fkey"$q0$;
  END IF;
END $d3_189$;
DO $d3_190$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_last_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_last_interaction_id_fkey"$q0$;
  END IF;
END $d3_190$;
DO $d3_191$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_user_id_fkey"$q0$;
  END IF;
END $d3_191$;
DO $d3_192$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND k.conname = 'interactions_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP CONSTRAINT "interactions_user_id_fkey"$q0$;
  END IF;
END $d3_192$;
DO $d3_193$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_added_by_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_added_by_fkey"$q0$;
  END IF;
END $d3_193$;
DO $d3_194$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_ip_address_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_ip_address_key"$q0$;
  END IF;
END $d3_194$;
DO $d3_195$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_user_id_fkey"$q0$;
  END IF;
END $d3_195$;
DO $d3_196$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'knowledge_base_articles') AND k.conname = 'knowledge_base_articles_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."knowledge_base_articles" DROP CONSTRAINT "knowledge_base_articles_user_id_fkey"$q0$;
  END IF;
END $d3_196$;
DO $d3_197$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'landing_page_submissions') AND k.conname = 'landing_page_submissions_landing_page_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."landing_page_submissions" DROP CONSTRAINT "landing_page_submissions_landing_page_id_fkey"$q0$;
  END IF;
END $d3_197$;
DO $d3_198$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND k.conname = 'lead_assignments_assigned_to_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_assignments" DROP CONSTRAINT "lead_assignments_assigned_to_fkey"$q0$;
  END IF;
END $d3_198$;
DO $d3_199$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND k.conname = 'lead_scores_sale_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP CONSTRAINT "lead_scores_sale_id_fkey"$q0$;
  END IF;
END $d3_199$;
DO $d3_200$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND k.conname = 'lead_scores_sale_id_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP CONSTRAINT "lead_scores_sale_id_key"$q0$;
  END IF;
END $d3_200$;
DO $d3_201$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_attempts') AND k.conname = 'login_attempts_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."login_attempts" DROP CONSTRAINT "login_attempts_user_id_fkey"$q0$;
  END IF;
END $d3_201$;
DO $d3_202$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_campaign_stats') AND k.conname = 'marketing_campaign_stats_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."marketing_campaign_stats" DROP CONSTRAINT "marketing_campaign_stats_user_id_fkey"$q0$;
  END IF;
END $d3_202$;
DO $d3_203$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_roi_data') AND k.conname = 'marketing_roi_data_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."marketing_roi_data" DROP CONSTRAINT "marketing_roi_data_user_id_fkey"$q0$;
  END IF;
END $d3_203$;
DO $d3_204$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mcp_tool_calls') AND k.conname = 'mcp_tool_calls_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."mcp_tool_calls" DROP CONSTRAINT "mcp_tool_calls_connection_id_fkey"$q0$;
  END IF;
END $d3_204$;
DO $d3_205$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'meeting_summaries') AND k.conname = 'meeting_summaries_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."meeting_summaries" DROP CONSTRAINT "meeting_summaries_interaction_id_fkey"$q0$;
  END IF;
END $d3_205$;
DO $d3_206$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'metaprogram_analysis') AND k.conname = 'metaprogram_analysis_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."metaprogram_analysis" DROP CONSTRAINT "metaprogram_analysis_user_id_fkey"$q0$;
  END IF;
END $d3_206$;
DO $d3_207$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mql_classifications') AND k.conname = 'mql_classifications_criteria_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."mql_classifications" DROP CONSTRAINT "mql_classifications_criteria_id_fkey"$q0$;
  END IF;
END $d3_207$;
DO $d3_208$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_preferences') AND k.conname = 'notification_preferences_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."notification_preferences" DROP CONSTRAINT "notification_preferences_user_id_fkey"$q0$;
  END IF;
END $d3_208$;
DO $d3_209$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_contact_id_fkey"$q0$;
  END IF;
END $d3_209$;
DO $d3_210$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_user_id_fkey"$q0$;
  END IF;
END $d3_210$;
DO $d3_211$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_workflow_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_workflow_id_fkey"$q0$;
  END IF;
END $d3_211$;
DO $d3_212$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_executions') AND k.conname = 'nurturing_executions_workflow_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_executions" DROP CONSTRAINT "nurturing_executions_workflow_id_fkey"$q0$;
  END IF;
END $d3_212$;
DO $d3_213$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_workflows') AND k.conname = 'nurturing_workflows_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_workflows" DROP CONSTRAINT "nurturing_workflows_user_id_fkey"$q0$;
  END IF;
END $d3_213$;
DO $d3_214$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND k.conname = 'password_reset_requests_token_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP CONSTRAINT "password_reset_requests_token_key"$q0$;
  END IF;
END $d3_214$;
DO $d3_215$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND k.conname = 'password_reset_requests_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP CONSTRAINT "password_reset_requests_user_id_fkey"$q0$;
  END IF;
END $d3_215$;
DO $d3_216$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'people_intelligence_events') AND k.conname = 'people_intelligence_events_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."people_intelligence_events" DROP CONSTRAINT "people_intelligence_events_contact_id_fkey"$q0$;
  END IF;
END $d3_216$;
DO $d3_217$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations') AND k.conname = 'phone_validations_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."phone_validations" DROP CONSTRAINT "phone_validations_contact_id_fkey"$q0$;
  END IF;
END $d3_217$;
DO $d3_218$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND k.conname = 'pipelines_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP CONSTRAINT "pipelines_user_id_fkey"$q0$;
  END IF;
END $d3_218$;
DO $d3_219$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND k.conname = 'playbook_usage_log_battle_card_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_usage_log" DROP CONSTRAINT "playbook_usage_log_battle_card_id_fkey"$q0$;
  END IF;
END $d3_219$;
DO $d3_220$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND k.conname = 'playbook_usage_log_playbook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_usage_log" DROP CONSTRAINT "playbook_usage_log_playbook_id_fkey"$q0$;
  END IF;
END $d3_220$;
DO $d3_221$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'profiles') AND k.conname = 'profiles_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."profiles" DROP CONSTRAINT "profiles_id_fkey"$q0$;
  END IF;
END $d3_221$;
DO $d3_222$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'push_subscriptions') AND k.conname = 'push_subscriptions_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."push_subscriptions" DROP CONSTRAINT "push_subscriptions_user_id_fkey"$q0$;
  END IF;
END $d3_222$;
DO $d3_223$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND k.conname = 'sales_goals_salesperson_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP CONSTRAINT "sales_goals_salesperson_id_fkey"$q0$;
  END IF;
END $d3_223$;
DO $d3_224$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND k.conname = 'sales_goals_salesperson_id_month_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP CONSTRAINT "sales_goals_salesperson_id_month_key"$q0$;
  END IF;
END $d3_224$;
DO $d3_225$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND k.conname = 'sales_team_members_manager_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_team_members" DROP CONSTRAINT "sales_team_members_manager_id_fkey"$q0$;
  END IF;
END $d3_225$;
DO $d3_226$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND k.conname = 'sales_team_members_profile_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_team_members" DROP CONSTRAINT "sales_team_members_profile_user_id_fkey"$q0$;
  END IF;
END $d3_226$;
DO $d3_227$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history') AND k.conname = 'score_history_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."score_history" DROP CONSTRAINT "score_history_contact_id_fkey"$q0$;
  END IF;
END $d3_227$;
DO $d3_228$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sentiment_annotations') AND k.conname = 'sentiment_annotations_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sentiment_annotations" DROP CONSTRAINT "sentiment_annotations_contact_id_fkey"$q0$;
  END IF;
END $d3_228$;
DO $d3_229$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND k.conname = 'sequence_enrollments_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP CONSTRAINT "sequence_enrollments_contact_id_fkey"$q0$;
  END IF;
END $d3_229$;
DO $d3_230$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND k.conname = 'sequence_enrollments_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP CONSTRAINT "sequence_enrollments_user_id_fkey"$q0$;
  END IF;
END $d3_230$;
DO $d3_231$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_behavior_analysis') AND k.conname = 'uq_social_behavior_analysis_contact_id') THEN
    EXECUTE $q0$ALTER TABLE "public"."social_behavior_analysis" DROP CONSTRAINT "uq_social_behavior_analysis_contact_id"$q0$;
  END IF;
END $d3_231$;
DO $d3_232$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND k.conname = 'visit_checkins_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."visit_checkins" DROP CONSTRAINT "visit_checkins_contact_id_fkey"$q0$;
  END IF;
END $d3_232$;
DO $d3_233$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND k.conname = 'visit_checkins_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."visit_checkins" DROP CONSTRAINT "visit_checkins_user_id_fkey"$q0$;
  END IF;
END $d3_233$;
DO $d3_234$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND k.conname = 'webauthn_credentials_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_credentials" DROP CONSTRAINT "webauthn_credentials_user_id_fkey"$q0$;
  END IF;
END $d3_234$;
DO $d3_235$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND k.conname = 'whatsapp_ingestion_logs_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_ingestion_logs" DROP CONSTRAINT "whatsapp_ingestion_logs_contact_id_fkey"$q0$;
  END IF;
END $d3_235$;
DO $d3_236$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND k.conname = 'whatsapp_ingestion_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_ingestion_logs" DROP CONSTRAINT "whatsapp_ingestion_logs_user_id_fkey"$q0$;
  END IF;
END $d3_236$;
DO $d3_237$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND k.conname = 'uq_whatsapp_messages_message_id') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_messages" DROP CONSTRAINT "uq_whatsapp_messages_message_id"$q0$;
  END IF;
END $d3_237$;
DO $d3_238$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages_index') AND k.conname = 'whatsapp_messages_index_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_messages_index" DROP CONSTRAINT "whatsapp_messages_index_contact_id_fkey"$q0$;
  END IF;
END $d3_238$;
DO $d3_239$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_transcriptions') AND k.conname = 'whatsapp_transcriptions_whatsapp_message_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_transcriptions" DROP CONSTRAINT "whatsapp_transcriptions_whatsapp_message_id_fkey"$q0$;
  END IF;
END $d3_239$;
DO $d3_240$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'criado_em' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "criado_em"$q0$;
  END IF;
END $d3_240$;
DO $d3_241$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'regiao' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "regiao"$q0$;
  END IF;
END $d3_241$;
DO $d3_242$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'uf' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "uf"$q0$;
  END IF;
END $d3_242$;
DO $d3_243$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = '_deprecated_cnae_principal' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "_deprecated_cnae_principal"$q0$;
  END IF;
END $d3_243$;
DO $d3_244$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = '_deprecated_cnae_principal_desc' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "_deprecated_cnae_principal_desc"$q0$;
  END IF;
END $d3_244$;
DO $d3_245$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'address' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "address"$q0$;
  END IF;
END $d3_245$;
DO $d3_246$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'city' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "city"$q0$;
  END IF;
END $d3_246$;
DO $d3_247$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'email' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "email"$q0$;
  END IF;
END $d3_247$;
DO $d3_248$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'external_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "external_id"$q0$;
  END IF;
END $d3_248$;
DO $d3_249$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'facebook' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "facebook"$q0$;
  END IF;
END $d3_249$;
DO $d3_250$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'instagram' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "instagram"$q0$;
  END IF;
END $d3_250$;
DO $d3_251$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'lat' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "lat"$q0$;
  END IF;
END $d3_251$;
DO $d3_252$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'linkedin' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "linkedin"$q0$;
  END IF;
END $d3_252$;
DO $d3_253$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'lng' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "lng"$q0$;
  END IF;
END $d3_253$;
DO $d3_254$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "name"$q0$;
  END IF;
END $d3_254$;
DO $d3_255$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'phone' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "phone"$q0$;
  END IF;
END $d3_255$;
DO $d3_256$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'state' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "state"$q0$;
  END IF;
END $d3_256$;
DO $d3_257$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'strategic_roadmap' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "strategic_roadmap"$q0$;
  END IF;
END $d3_257$;
DO $d3_258$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'tiktok' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "tiktok"$q0$;
  END IF;
END $d3_258$;
DO $d3_259$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'twitter' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "twitter"$q0$;
  END IF;
END $d3_259$;
DO $d3_260$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'youtube' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "youtube"$q0$;
  END IF;
END $d3_260$;
DO $d3_261$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'active' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "active"$q0$;
  END IF;
END $d3_261$;
DO $d3_262$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'notes' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "notes"$q0$;
  END IF;
END $d3_262$;
DO $d3_263$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'typical_price_range' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "typical_price_range"$q0$;
  END IF;
END $d3_263$;
DO $d3_264$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'user_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "user_id"$q0$;
  END IF;
END $d3_264$;
DO $d3_265$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'win_rate_against' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "win_rate_against"$q0$;
  END IF;
END $d3_265$;
DO $d3_266$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'external_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "external_id"$q0$;
  END IF;
END $d3_266$;
DO $d3_267$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'future_needs_forecast' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "future_needs_forecast"$q0$;
  END IF;
END $d3_267$;
DO $d3_268$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'interactions_count' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "interactions_count"$q0$;
  END IF;
END $d3_268$;
DO $d3_269$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'predictive_roadmap' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "predictive_roadmap"$q0$;
  END IF;
END $d3_269$;
DO $d3_270$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'rapport_metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "rapport_metadata"$q0$;
  END IF;
END $d3_270$;
DO $d3_271$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'expected_closing_date' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "expected_closing_date"$q0$;
  END IF;
END $d3_271$;
DO $d3_272$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'loss_reason' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "loss_reason"$q0$;
  END IF;
END $d3_272$;
DO $d3_273$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'notes' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "notes"$q0$;
  END IF;
END $d3_273$;
DO $d3_274$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'pipeline_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "pipeline_id"$q0$;
  END IF;
END $d3_274$;
DO $d3_275$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'priority' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "priority"$q0$;
  END IF;
END $d3_275$;
DO $d3_276$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'probability' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "probability"$q0$;
  END IF;
END $d3_276$;
DO $d3_277$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'stage_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "stage_id"$q0$;
  END IF;
END $d3_277$;
DO $d3_278$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'tags' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "tags"$q0$;
  END IF;
END $d3_278$;
DO $d3_279$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'title' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "title"$q0$;
  END IF;
END $d3_279$;
DO $d3_280$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'value' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "value"$q0$;
  END IF;
END $d3_280$;
DO $d3_281$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND a.attname = 'investment' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP COLUMN "investment"$q0$;
  END IF;
END $d3_281$;
DO $d3_282$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND a.attname = 'revenue' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP COLUMN "revenue"$q0$;
  END IF;
END $d3_282$;
DO $d3_283$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND a.attname = 'nlp_analysis' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP COLUMN "nlp_analysis"$q0$;
  END IF;
END $d3_283$;
DO $d3_284$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND a.attname = 'transcription_metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP COLUMN "transcription_metadata"$q0$;
  END IF;
END $d3_284$;
DO $d3_285$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND a.attname = 'added_by' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP COLUMN "added_by"$q0$;
  END IF;
END $d3_285$;
DO $d3_286$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND a.attname = 'description' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP COLUMN "description"$q0$;
  END IF;
END $d3_286$;
DO $d3_287$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_history') AND a.attname = 'breakdown' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_score_history" DROP COLUMN "breakdown"$q0$;
  END IF;
END $d3_287$;
DO $d3_288$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'computed_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "computed_at"$q0$;
  END IF;
END $d3_288$;
DO $d3_289$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'decay_applied_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "decay_applied_at"$q0$;
  END IF;
END $d3_289$;
DO $d3_290$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'sale_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "sale_id"$q0$;
  END IF;
END $d3_290$;
DO $d3_291$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'score' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "score"$q0$;
  END IF;
END $d3_291$;
DO $d3_292$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND a.attname = 'metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."notifications" DROP COLUMN "metadata"$q0$;
  END IF;
END $d3_292$;
DO $d3_293$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND a.attname = 'read' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."notifications" DROP COLUMN "read"$q0$;
  END IF;
END $d3_293$;
DO $d3_294$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND a.attname = 'completed_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP COLUMN "completed_at"$q0$;
  END IF;
END $d3_294$;
DO $d3_295$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND a.attname = 'token' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP COLUMN "token"$q0$;
  END IF;
END $d3_295$;
DO $d3_296$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "name"$q0$;
  END IF;
END $d3_296$;
DO $d3_297$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'order_index' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "order_index"$q0$;
  END IF;
END $d3_297$;
DO $d3_298$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'probability' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "probability"$q0$;
  END IF;
END $d3_298$;
DO $d3_299$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'description' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "description"$q0$;
  END IF;
END $d3_299$;
DO $d3_300$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "name"$q0$;
  END IF;
END $d3_300$;
DO $d3_301$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'user_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "user_id"$q0$;
  END IF;
END $d3_301$;
DO $d3_302$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'price' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "price"$q0$;
  END IF;
END $d3_302$;
DO $d3_303$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'rating' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "rating"$q0$;
  END IF;
END $d3_303$;
DO $d3_304$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'sales_count' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "sales_count"$q0$;
  END IF;
END $d3_304$;
DO $d3_305$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'status' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "status"$q0$;
  END IF;
END $d3_305$;
DO $d3_306$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'goal_amount' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "goal_amount"$q0$;
  END IF;
END $d3_306$;
DO $d3_307$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'month' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "month"$q0$;
  END IF;
END $d3_307$;
DO $d3_308$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'salesperson_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "salesperson_id"$q0$;
  END IF;
END $d3_308$;
DO $d3_309$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND a.attname = 'last_event_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP COLUMN "last_event_at"$q0$;
  END IF;
END $d3_309$;
DO $d3_310$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND a.attname = 'last_step_sent_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP COLUMN "last_step_sent_at"$q0$;
  END IF;
END $d3_310$;
DO $d3_311$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_roles') AND a.attname = 'updated_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."user_roles" DROP COLUMN "updated_at"$q0$;
  END IF;
END $d3_311$;
DO $d3_312$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND a.attname = 'device_name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_credentials" DROP COLUMN "device_name"$q0$;
  END IF;
END $d3_312$;
DO $d3_313$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums' AND c.relkind IN ('r')) AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND k.contype = 'p') THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" ADD CONSTRAINT "_stg_pac_nums_pkey" PRIMARY KEY (id)$q0$;
  END IF;
END $d3_313$;
DO $d3_314$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_denied_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."access_denied_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."access_denied_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_314$;
DO $d3_315$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'active_power_ups' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."active_power_ups"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."active_power_ups" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_315$;
DO $d3_316$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'active_sessions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."active_sessions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."active_sessions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_316$;
DO $d3_317$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'available_spins' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."available_spins"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."available_spins" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_317$;
DO $d3_318$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'battle_participants' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."battle_participants"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."battle_participants" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_318$;
DO $d3_319$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'bitrix24_sync_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."bitrix24_sync_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."bitrix24_sync_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_319$;
DO $d3_320$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'blocked_ips' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."blocked_ips"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."blocked_ips" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_320$;
DO $d3_321$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadence_steps' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadence_steps"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadence_steps" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_321$;
DO $d3_322$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadence_tasks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadence_tasks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadence_tasks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_322$;
DO $d3_323$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadences' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadences"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadences" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_323$;
DO $d3_324$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'challenge_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."challenge_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."challenge_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_324$;
DO $d3_325$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'chat_conversations' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."chat_conversations"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."chat_conversations" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_325$;
DO $d3_326$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'chat_messages' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."chat_messages"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."chat_messages" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_326$;
DO $d3_327$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'circuit_breaker_events' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."circuit_breaker_events"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."circuit_breaker_events" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_327$;
DO $d3_328$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_portfolio' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."client_portfolio"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."client_portfolio" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_328$;
DO $d3_329$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'collectible_badges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."collectible_badges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."collectible_badges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_329$;
DO $d3_330$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitive_chat_messages' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."competitive_chat_messages"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."competitive_chat_messages" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_330$;
DO $d3_331$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitive_seasons' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."competitive_seasons"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."competitive_seasons" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_331$;
DO $d3_332$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_challenge_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_challenge_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_challenge_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_332$;
DO $d3_333$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_metrics' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_metrics"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_metrics" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_333$;
DO $d3_334$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_streak_achievements' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_streak_achievements"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_streak_achievements" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_334$;
DO $d3_335$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'demand_forecasts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."demand_forecasts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."demand_forecasts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_335$;
DO $d3_336$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'digital_signatures' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."digital_signatures"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."digital_signatures" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_336$;
DO $d3_337$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signers' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."document_signers"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signers" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_337$;
DO $d3_338$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_tracking_events' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."email_tracking_events"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."email_tracking_events" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_338$;
DO $d3_339$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_versions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."entity_versions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."entity_versions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_339$;
DO $d3_340$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'feed_comments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."feed_comments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."feed_comments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_340$;
DO $d3_341$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'feed_reactions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."feed_reactions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."feed_reactions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_341$;
DO $d3_342$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'icp_data' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."icp_data"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."icp_data" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_342$;
DO $d3_343$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'inventory_levels' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."inventory_levels"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."inventory_levels" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_343$;
DO $d3_344$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'known_devices' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."known_devices"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."known_devices" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_344$;
DO $d3_345$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'kudos' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."kudos"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."kudos" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_345$;
DO $d3_346$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_routing_log' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."lead_routing_log"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_routing_log" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_346$;
DO $d3_347$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_alerts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."login_alerts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."login_alerts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_347$;
DO $d3_348$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mfa_verification_attempts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."mfa_verification_attempts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."mfa_verification_attempts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_348$;
DO $d3_349$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'objections_library' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."objections_library"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."objections_library" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_349$;
DO $d3_350$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'performance_bets' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."performance_bets"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."performance_bets" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_350$;
DO $d3_351$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_items' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbook_items"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_items" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_351$;
DO $d3_352$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbook_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_352$;
DO $d3_353$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbooks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbooks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbooks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_353$;
DO $d3_354$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'price_alerts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."price_alerts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."price_alerts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_354$;
DO $d3_355$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'price_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."price_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."price_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_355$;
DO $d3_356$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'prize_wheel_spins' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."prize_wheel_spins"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."prize_wheel_spins" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_356$;
DO $d3_357$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'progressive_goals' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."progressive_goals"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."progressive_goals" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_357$;
DO $d3_358$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'prospect_cadences' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."prospect_cadences"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."prospect_cadences" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_358$;
DO $d3_359$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'quote_sync_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."quote_sync_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."quote_sync_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_359$;
DO $d3_360$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'quotes' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."quotes"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."quotes" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_360$;
DO $d3_361$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rank_change_notifications' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rank_change_notifications"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rank_change_notifications" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_361$;
DO $d3_362$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rate_limit_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rate_limit_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rate_limit_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_362$;
DO $d3_363$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rate_limit_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rate_limit_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rate_limit_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_363$;
DO $d3_364$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'reauthentication_requests' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."reauthentication_requests"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."reauthentication_requests" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_364$;
DO $d3_365$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_battles' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_battles"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_battles" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_365$;
DO $d3_366$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_streaks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_streaks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_streaks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_366$;
DO $d3_367$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_territories' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_territories"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_territories" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_367$;
DO $d3_368$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'salesperson_badges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."salesperson_badges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."salesperson_badges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_368$;
DO $d3_369$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'salesperson_leagues' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."salesperson_leagues"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."salesperson_leagues" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_369$;
DO $d3_370$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'saved_filters' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."saved_filters"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."saved_filters" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_370$;
DO $d3_371$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'security_alert_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."security_alert_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."security_alert_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_371$;
DO $d3_372$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'security_alert_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."security_alert_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."security_alert_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_372$;
DO $d3_373$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_verification_codes' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sms_verification_codes"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sms_verification_codes" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_373$;
DO $d3_374$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stock_movements' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."stock_movements"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."stock_movements" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_374$;
DO $d3_375$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_order_items' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_order_items"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_order_items" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_375$;
DO $d3_376$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_orders' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_orders"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_orders" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_376$;
DO $d3_377$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_products' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_products"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_products" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_377$;
DO $d3_378$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_risk_assessments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_risk_assessments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_risk_assessments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_378$;
DO $d3_379$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'team_closers' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."team_closers"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."team_closers" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_379$;
DO $d3_380$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'teams' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."teams"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."teams" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_380$;
DO $d3_381$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'territory_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."territory_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."territory_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_381$;
DO $d3_382$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournament_matches' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournament_matches"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournament_matches" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_382$;
DO $d3_383$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournament_participants' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournament_participants"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournament_participants" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_383$;
DO $d3_384$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournaments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournaments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournaments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_384$;
DO $d3_385$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_mfa_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."user_mfa_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."user_mfa_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_385$;
DO $d3_386$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'victory_feed' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."victory_feed"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."victory_feed" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_386$;
DO $d3_387$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_challenges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."webauthn_challenges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_challenges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_387$;
DO $d3_388$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'weekly_matchups' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."weekly_matchups"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."weekly_matchups" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_388$;
DO $d3_389$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'workflow_rules' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."workflow_rules"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."workflow_rules" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_389$;
DO $d3_390$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_account_plans_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_account_plans') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_account_plans_account_id"$q0$;
  END IF;
END $d3_390$;
DO $d3_391$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_accounts_parent_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_accounts_parent_account_id"$q0$;
  END IF;
END $d3_391$;
DO $d3_392$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_buying_committee_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_buying_committee_account_id"$q0$;
  END IF;
END $d3_392$;
DO $d3_393$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_whitespace_opportunities_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_whitespace_opportunities') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_whitespace_opportunities_account_id"$q0$;
  END IF;
END $d3_393$;
DO $d3_394$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_access_blocked_log_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_blocked_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_access_blocked_log_user_id"$q0$;
  END IF;
END $d3_394$;
DO $d3_395$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_achievements_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'achievements') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_achievements_salesperson_id"$q0$;
  END IF;
END $d3_395$;
DO $d3_396$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_chat_messages_thread_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_chat_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_chat_messages_thread_id"$q0$;
  END IF;
END $d3_396$;
DO $d3_397$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_audit_logs_contact_id"$q0$;
  END IF;
END $d3_397$;
DO $d3_398$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_audit_logs_user_id"$q0$;
  END IF;
END $d3_398$;
DO $d3_399$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_logs_user_id"$q0$;
  END IF;
END $d3_399$;
DO $d3_400$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_tone_preferences_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_tone_preferences_company_id"$q0$;
  END IF;
END $d3_400$;
DO $d3_401$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_applied_objection_responses_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'applied_objection_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_applied_objection_responses_user_id"$q0$;
  END IF;
END $d3_401$;
DO $d3_402$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_automation_logs_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_automation_logs_rule_id"$q0$;
  END IF;
END $d3_402$;
DO $d3_403$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_brain_dominance_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'brain_dominance_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_brain_dominance_analysis_contact_id"$q0$;
  END IF;
END $d3_403$;
DO $d3_404$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_company_id"$q0$;
  END IF;
END $d3_404$;
DO $d3_405$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_contact_id"$q0$;
  END IF;
END $d3_405$;
DO $d3_406$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_user_id"$q0$;
  END IF;
END $d3_406$;
DO $d3_407$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_campaign_recipients_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'campaign_recipients') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_campaign_recipients_contact_id"$q0$;
  END IF;
END $d3_407$;
DO $d3_408$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_canned_responses_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'canned_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_canned_responses_user_id"$q0$;
  END IF;
END $d3_408$;
DO $d3_409$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_evaluations_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_evaluations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_evaluations_carrier_id"$q0$;
  END IF;
END $d3_409$;
DO $d3_410$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_homologations_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_homologations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_homologations_carrier_id"$q0$;
  END IF;
END $d3_410$;
DO $d3_411$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_score_history_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_score_history_carrier_id"$q0$;
  END IF;
END $d3_411$;
DO $d3_412$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_scores_segment_code' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_scores_segment_code"$q0$;
  END IF;
END $d3_412$;
DO $d3_413$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_churn_risk_scores_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_churn_risk_scores_contact_id"$q0$;
  END IF;
END $d3_413$;
DO $d3_414$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_city_whitelist_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'city_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_city_whitelist_user_id"$q0$;
  END IF;
END $d3_414$;
DO $d3_415$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_client_values_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_client_values_contact_id"$q0$;
  END IF;
END $d3_415$;
DO $d3_416$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cognitive_bias_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cognitive_bias_history_contact_id"$q0$;
  END IF;
END $d3_416$;
DO $d3_417$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cognitive_bias_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cognitive_bias_history_interaction_id"$q0$;
  END IF;
END $d3_417$;
DO $d3_418$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_communication_preferences_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_communication_preferences_contact_id"$q0$;
  END IF;
END $d3_418$;
DO $d3_419$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_companies_name_trgm' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_companies_name_trgm"$q0$;
  END IF;
END $d3_419$;
DO $d3_420$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_companies_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_companies_user_id"$q0$;
  END IF;
END $d3_420$;
DO $d3_421$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_company_addresses_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_company_addresses_company_id"$q0$;
  END IF;
END $d3_421$;
DO $d3_422$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_company_cnaes_cnae_codigo' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_cnaes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_company_cnaes_cnae_codigo"$q0$;
  END IF;
END $d3_422$;
DO $d3_423$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_compatibility_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_compatibility_alerts_contact_id"$q0$;
  END IF;
END $d3_423$;
DO $d3_424$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'competitors_user_id_name_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."competitors_user_id_name_key"$q0$;
  END IF;
END $d3_424$;
DO $d3_425$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_anomalies_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_anomalies_connection_id"$q0$;
  END IF;
END $d3_425$;
DO $d3_426$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_anomalies_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_anomalies_webhook_id"$q0$;
  END IF;
END $d3_426$;
DO $d3_427$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_test_logs_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_test_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_test_logs_connection_id"$q0$;
  END IF;
END $d3_427$;
DO $d3_428$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profile_versions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profile_versions_contact_id"$q0$;
  END IF;
END $d3_428$;
DO $d3_429$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profile_versions_profile_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profile_versions_profile_id"$q0$;
  END IF;
END $d3_429$;
DO $d3_430$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profiles_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profiles_user_id"$q0$;
  END IF;
END $d3_430$;
DO $d3_431$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_automation_settings_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_automation_settings_user_id"$q0$;
  END IF;
END $d3_431$;
DO $d3_432$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_behavior_approver_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_behavior_approver_id"$q0$;
  END IF;
END $d3_432$;
DO $d3_433$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_cadence_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_cadence_contact_id"$q0$;
  END IF;
END $d3_433$;
DO $d3_434$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_decision_making_approver_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_decision_making') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_decision_making_approver_id"$q0$;
  END IF;
END $d3_434$;
DO $d3_435$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_family_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_family_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_family_history_contact_id"$q0$;
  END IF;
END $d3_435$;
DO $d3_436$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_next_actions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_next_actions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_next_actions_contact_id"$q0$;
  END IF;
END $d3_436$;
DO $d3_437$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_objection_scripts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_objection_scripts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_objection_scripts_contact_id"$q0$;
  END IF;
END $d3_437$;
DO $d3_438$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_preferences_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_preferences_contact_id"$q0$;
  END IF;
END $d3_438$;
DO $d3_439$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_time_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_time_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_time_analysis_contact_id"$q0$;
  END IF;
END $d3_439$;
DO $d3_440$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contacts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contacts_company_id"$q0$;
  END IF;
END $d3_440$;
DO $d3_441$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contacts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contacts_user_id"$q0$;
  END IF;
END $d3_441$;
DO $d3_442$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_conversation_analyses_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_conversation_analyses_contact_id"$q0$;
  END IF;
END $d3_442$;
DO $d3_443$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_conversation_analyses_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_conversation_analyses_interaction_id"$q0$;
  END IF;
END $d3_443$;
DO $d3_444$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_alerts_contact_id"$q0$;
  END IF;
END $d3_444$;
DO $d3_445$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_alerts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_alerts_user_id"$q0$;
  END IF;
END $d3_445$;
DO $d3_446$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_logs_contact_id"$q0$;
  END IF;
END $d3_446$;
DO $d3_447$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_logs_user_id"$q0$;
  END IF;
END $d3_447$;
DO $d3_448$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_reprocess_queue_log_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_reprocess_queue') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_reprocess_queue_log_id"$q0$;
  END IF;
END $d3_448$;
DO $d3_449$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_consent_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_consent_audit_logs_contact_id"$q0$;
  END IF;
END $d3_449$;
DO $d3_450$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_consent_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_consent_audit_logs_user_id"$q0$;
  END IF;
END $d3_450$;
DO $d3_451$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_metric_overrides_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_metric_overrides') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_metric_overrides_contact_id"$q0$;
  END IF;
END $d3_451$;
DO $d3_452$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_metric_overrides_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_metric_overrides') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_metric_overrides_user_id"$q0$;
  END IF;
END $d3_452$;
DO $d3_453$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_objection_intelligence_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_objection_intelligence') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_objection_intelligence_contact_id"$q0$;
  END IF;
END $d3_453$;
DO $d3_454$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_relationship_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_relationship_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_relationship_audit_logs_contact_id"$q0$;
  END IF;
END $d3_454$;
DO $d3_455$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_relationship_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_relationship_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_relationship_audit_logs_user_id"$q0$;
  END IF;
END $d3_455$;
DO $d3_456$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_accounts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_accounts_company_id"$q0$;
  END IF;
END $d3_456$;
DO $d3_457$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_accounts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_accounts_contact_id"$q0$;
  END IF;
END $d3_457$;
DO $d3_458$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_health_signals_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_health_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_health_signals_account_id"$q0$;
  END IF;
END $d3_458$;
DO $d3_459$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_nps_responses_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_nps_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_nps_responses_account_id"$q0$;
  END IF;
END $d3_459$;
DO $d3_460$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_nps_responses_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_nps_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_nps_responses_contact_id"$q0$;
  END IF;
END $d3_460$;
DO $d3_461$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_qbrs_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_qbrs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_qbrs_account_id"$q0$;
  END IF;
END $d3_461$;
DO $d3_462$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_renewals_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_renewals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_renewals_account_id"$q0$;
  END IF;
END $d3_462$;
DO $d3_463$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_contact_id"$q0$;
  END IF;
END $d3_463$;
DO $d3_464$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_interaction_id"$q0$;
  END IF;
END $d3_464$;
DO $d3_465$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_ticket_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_ticket_id"$q0$;
  END IF;
END $d3_465$;
DO $d3_466$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_user_id"$q0$;
  END IF;
END $d3_466$;
DO $d3_467$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_custom_field_values_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_field_values') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_custom_field_values_user_id"$q0$;
  END IF;
END $d3_467$;
DO $d3_468$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_customers_sdr_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_customers_sdr_id"$q0$;
  END IF;
END $d3_468$;
DO $d3_469$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_customers_vendedor_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_customers_vendedor_id"$q0$;
  END IF;
END $d3_469$;
DO $d3_470$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_chat_history_deal_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_chat_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_chat_history_deal_id"$q0$;
  END IF;
END $d3_470$;
DO $d3_471$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_chat_history_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_chat_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_chat_history_salesperson_id"$q0$;
  END IF;
END $d3_471$;
DO $d3_472$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_forecasts_period_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_forecasts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_forecasts_period_id"$q0$;
  END IF;
END $d3_472$;
DO $d3_473$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_outcomes_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_outcomes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_outcomes_sale_id"$q0$;
  END IF;
END $d3_473$;
DO $d3_474$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_outcomes_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_outcomes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_outcomes_salesperson_id"$q0$;
  END IF;
END $d3_474$;
DO $d3_475$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_activities_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_activities') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_activities_room_id"$q0$;
  END IF;
END $d3_475$;
DO $d3_476$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_comments_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_comments_room_id"$q0$;
  END IF;
END $d3_476$;
DO $d3_477$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_documents_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_documents_room_id"$q0$;
  END IF;
END $d3_477$;
DO $d3_478$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_milestones_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_milestones') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_milestones_room_id"$q0$;
  END IF;
END $d3_478$;
DO $d3_479$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_stakeholders_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_stakeholders_room_id"$q0$;
  END IF;
END $d3_479$;
DO $d3_480$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_stage_history_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_stage_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_stage_history_sale_id"$q0$;
  END IF;
END $d3_480$;
DO $d3_481$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_company_id"$q0$;
  END IF;
END $d3_481$;
DO $d3_482$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_pipeline_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_pipeline_id"$q0$;
  END IF;
END $d3_482$;
DO $d3_483$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_stage_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_stage_id"$q0$;
  END IF;
END $d3_483$;
DO $d3_484$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_user_id"$q0$;
  END IF;
END $d3_484$;
DO $d3_485$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_decision_criteria_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_decision_criteria_contact_id"$q0$;
  END IF;
END $d3_485$;
DO $d3_486$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_device_login_notifications_device_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_device_login_notifications_device_id"$q0$;
  END IF;
END $d3_486$;
DO $d3_487$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_device_login_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_device_login_notifications_user_id"$q0$;
  END IF;
END $d3_487$;
DO $d3_488$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_analysis_history_contact_id"$q0$;
  END IF;
END $d3_488$;
DO $d3_489$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_489$;
DO $d3_490$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_communication_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_communication_logs_contact_id"$q0$;
  END IF;
END $d3_490$;
DO $d3_491$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_communication_logs_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_communication_logs_interaction_id"$q0$;
  END IF;
END $d3_491$;
DO $d3_492$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_company_id"$q0$;
  END IF;
END $d3_492$;
DO $d3_493$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_contact_id"$q0$;
  END IF;
END $d3_493$;
DO $d3_494$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_template_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_template_id"$q0$;
  END IF;
END $d3_494$;
DO $d3_495$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_views_signature_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_views_signature_id"$q0$;
  END IF;
END $d3_495$;
DO $d3_496$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_campaigns_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_campaigns_user_id"$q0$;
  END IF;
END $d3_496$;
DO $d3_497$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_finder_results_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_finder_results_contact_id"$q0$;
  END IF;
END $d3_497$;
DO $d3_498$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_verifications_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_verifications_contact_id"$q0$;
  END IF;
END $d3_498$;
DO $d3_499$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_anchors_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_anchors') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_anchors_contact_id"$q0$;
  END IF;
END $d3_499$;
DO $d3_500$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_states_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_states_history_contact_id"$q0$;
  END IF;
END $d3_500$;
DO $d3_501$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_states_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_states_history_interaction_id"$q0$;
  END IF;
END $d3_501$;
DO $d3_502$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_entity_relationships_created_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_relationships') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_entity_relationships_created_by"$q0$;
  END IF;
END $d3_502$;
DO $d3_503$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_eq_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_eq_analysis_history_contact_id"$q0$;
  END IF;
END $d3_503$;
DO $d3_504$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_eq_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_eq_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_504$;
DO $d3_505$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_error_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'error_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_error_logs_user_id"$q0$;
  END IF;
END $d3_505$;
DO $d3_506$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_user_id"$q0$;
  END IF;
END $d3_506$;
DO $d3_507$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_v2_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_v2_contact_id"$q0$;
  END IF;
END $d3_507$;
DO $d3_508$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_v2_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_v2_user_id"$q0$;
  END IF;
END $d3_508$;
DO $d3_509$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_forecast_categories_history_deal_forecast_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_categories_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_forecast_categories_history_deal_forecast_id"$q0$;
  END IF;
END $d3_509$;
DO $d3_510$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_form_submissions_form_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_form_submissions_form_id"$q0$;
  END IF;
END $d3_510$;
DO $d3_511$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_geo_allowed_countries_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'geo_allowed_countries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_geo_allowed_countries_user_id"$q0$;
  END IF;
END $d3_511$;
DO $d3_512$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_handoff_requests_from_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_handoff_requests_from_member_id"$q0$;
  END IF;
END $d3_512$;
DO $d3_513$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_handoff_requests_to_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_handoff_requests_to_member_id"$q0$;
  END IF;
END $d3_513$;
DO $d3_514$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_health_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_health_alerts_contact_id"$q0$;
  END IF;
END $d3_514$;
DO $d3_515$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_hidden_objections_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_hidden_objections_contact_id"$q0$;
  END IF;
END $d3_515$;
DO $d3_516$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_hidden_objections_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_hidden_objections_interaction_id"$q0$;
  END IF;
END $d3_516$;
DO $d3_517$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_incoming_webhook_dlq_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_incoming_webhook_dlq_webhook_id"$q0$;
  END IF;
END $d3_517$;
DO $d3_518$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_incoming_webhook_logs_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_incoming_webhook_logs_webhook_id"$q0$;
  END IF;
END $d3_518$;
DO $d3_519$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_insights_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_insights_contact_id"$q0$;
  END IF;
END $d3_519$;
DO $d3_520$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_insights_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_insights_user_id"$q0$;
  END IF;
END $d3_520$;
DO $d3_521$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_intent_signals_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_intent_signals_company_id"$q0$;
  END IF;
END $d3_521$;
DO $d3_522$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_intent_signals_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_intent_signals_contact_id"$q0$;
  END IF;
END $d3_522$;
DO $d3_523$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_company_id"$q0$;
  END IF;
END $d3_523$;
DO $d3_524$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_contact_id"$q0$;
  END IF;
END $d3_524$;
DO $d3_525$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_last_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_last_interaction_id"$q0$;
  END IF;
END $d3_525$;
DO $d3_526$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_user_id"$q0$;
  END IF;
END $d3_526$;
DO $d3_527$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_company_id"$q0$;
  END IF;
END $d3_527$;
DO $d3_528$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_contact_id"$q0$;
  END IF;
END $d3_528$;
DO $d3_529$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_user_id"$q0$;
  END IF;
END $d3_529$;
DO $d3_530$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ip_whitelist_added_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ip_whitelist_added_by"$q0$;
  END IF;
END $d3_530$;
DO $d3_531$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ip_whitelist_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ip_whitelist_user_id"$q0$;
  END IF;
END $d3_531$;
DO $d3_532$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'ip_whitelist_ip_address_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."ip_whitelist_ip_address_key"$q0$;
  END IF;
END $d3_532$;
DO $d3_533$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_knowledge_base_articles_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'knowledge_base_articles') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_knowledge_base_articles_user_id"$q0$;
  END IF;
END $d3_533$;
DO $d3_534$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_landing_page_submissions_landing_page_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'landing_page_submissions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_landing_page_submissions_landing_page_id"$q0$;
  END IF;
END $d3_534$;
DO $d3_535$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_assigned_to' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_assigned_to"$q0$;
  END IF;
END $d3_535$;
DO $d3_536$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_previous_owner' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_previous_owner"$q0$;
  END IF;
END $d3_536$;
DO $d3_537$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_routing_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_routing_rule_id"$q0$;
  END IF;
END $d3_537$;
DO $d3_538$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_magnet_downloads_magnet_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_magnet_downloads') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_magnet_downloads_magnet_id"$q0$;
  END IF;
END $d3_538$;
DO $d3_539$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_magnets_form_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_magnets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_magnets_form_id"$q0$;
  END IF;
END $d3_539$;
DO $d3_540$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_routing_rules_fallback_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_routing_rules') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_routing_rules_fallback_rule_id"$q0$;
  END IF;
END $d3_540$;
DO $d3_541$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_score_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_score_history_contact_id"$q0$;
  END IF;
END $d3_541$;
DO $d3_542$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_score_threshold_log_automation_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_threshold_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_score_threshold_log_automation_id"$q0$;
  END IF;
END $d3_542$;
DO $d3_543$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'lead_scores_sale_id_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."lead_scores_sale_id_key"$q0$;
  END IF;
END $d3_543$;
DO $d3_544$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_life_events_contact_id"$q0$;
  END IF;
END $d3_544$;
DO $d3_545$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_login_attempts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_attempts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_login_attempts_user_id"$q0$;
  END IF;
END $d3_545$;
DO $d3_546$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_marketing_campaign_stats_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_campaign_stats') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_marketing_campaign_stats_user_id"$q0$;
  END IF;
END $d3_546$;
DO $d3_547$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_marketing_roi_data_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_roi_data') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_marketing_roi_data_user_id"$q0$;
  END IF;
END $d3_547$;
DO $d3_548$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_mcp_tool_calls_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mcp_tool_calls') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_mcp_tool_calls_connection_id"$q0$;
  END IF;
END $d3_548$;
DO $d3_549$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_metaprogram_analysis_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'metaprogram_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_metaprogram_analysis_user_id"$q0$;
  END IF;
END $d3_549$;
DO $d3_550$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_mql_classifications_criteria_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mql_classifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_mql_classifications_criteria_id"$q0$;
  END IF;
END $d3_550$;
DO $d3_551$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_behavioral_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_behavioral_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_behavioral_history_contact_id"$q0$;
  END IF;
END $d3_551$;
DO $d3_552$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_pnl_sessions_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_pnl_sessions_company_id"$q0$;
  END IF;
END $d3_552$;
DO $d3_553$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_pnl_sessions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_pnl_sessions_contact_id"$q0$;
  END IF;
END $d3_553$;
DO $d3_554$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_contact_id"$q0$;
  END IF;
END $d3_554$;
DO $d3_555$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_interaction_id"$q0$;
  END IF;
END $d3_555$;
DO $d3_556$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_user_id"$q0$;
  END IF;
END $d3_556$;
DO $d3_557$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notification_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notification_logs_contact_id"$q0$;
  END IF;
END $d3_557$;
DO $d3_558$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notification_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notification_logs_user_id"$q0$;
  END IF;
END $d3_558$;
DO $d3_559$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notifications_user_id"$q0$;
  END IF;
END $d3_559$;
DO $d3_560$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_enrollments_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_enrollments_contact_id"$q0$;
  END IF;
END $d3_560$;
DO $d3_561$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_enrollments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_enrollments_user_id"$q0$;
  END IF;
END $d3_561$;
DO $d3_562$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_workflows_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_workflows') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_workflows_user_id"$q0$;
  END IF;
END $d3_562$;
DO $d3_563$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_offer_suggestions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'offer_suggestions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_offer_suggestions_contact_id"$q0$;
  END IF;
END $d3_563$;
DO $d3_564$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_password_reset_requests_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_password_reset_requests_user_id"$q0$;
  END IF;
END $d3_564$;
DO $d3_565$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'password_reset_requests_token_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."password_reset_requests_token_key"$q0$;
  END IF;
END $d3_565$;
DO $d3_566$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_people_intelligence_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'people_intelligence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_people_intelligence_events_contact_id"$q0$;
  END IF;
END $d3_566$;
DO $d3_567$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_phone_validations_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_phone_validations_contact_id"$q0$;
  END IF;
END $d3_567$;
DO $d3_568$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_pipeline_stages_pipeline_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_pipeline_stages_pipeline_id"$q0$;
  END IF;
END $d3_568$;
DO $d3_569$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_pipelines_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_pipelines_user_id"$q0$;
  END IF;
END $d3_569$;
DO $d3_570$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_playbook_usage_log_battle_card_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_playbook_usage_log_battle_card_id"$q0$;
  END IF;
END $d3_570$;
DO $d3_571$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_playbook_usage_log_playbook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_playbook_usage_log_playbook_id"$q0$;
  END IF;
END $d3_571$;
DO $d3_572$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_proximo_passo_feedback_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'proximo_passo_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_proximo_passo_feedback_user_id"$q0$;
  END IF;
END $d3_572$;
DO $d3_573$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_psychographic_audit_log_changed_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'psychographic_audit_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_psychographic_audit_log_changed_by"$q0$;
  END IF;
END $d3_573$;
DO $d3_574$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_psychographic_audit_log_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'psychographic_audit_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_psychographic_audit_log_contact_id"$q0$;
  END IF;
END $d3_574$;
DO $d3_575$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_purchase_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_purchase_history_contact_id"$q0$;
  END IF;
END $d3_575$;
DO $d3_576$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_redistribution_log_from_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'redistribution_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_redistribution_log_from_member_id"$q0$;
  END IF;
END $d3_576$;
DO $d3_577$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_redistribution_log_to_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'redistribution_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_redistribution_log_to_member_id"$q0$;
  END IF;
END $d3_577$;
DO $d3_578$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_rfm_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_rfm_analysis_contact_id"$q0$;
  END IF;
END $d3_578$;
DO $d3_579$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_rfm_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_rfm_history_contact_id"$q0$;
  END IF;
END $d3_579$;
DO $d3_580$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'sales_goals_salesperson_id_month_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."sales_goals_salesperson_id_month_key"$q0$;
  END IF;
END $d3_580$;
DO $d3_581$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_tasks_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_tasks_sale_id"$q0$;
  END IF;
END $d3_581$;
DO $d3_582$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_tasks_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_tasks_salesperson_id"$q0$;
  END IF;
END $d3_582$;
DO $d3_583$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_team_members_manager_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_team_members_manager_id"$q0$;
  END IF;
END $d3_583$;
DO $d3_584$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_team_members_profile_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_team_members_profile_user_id"$q0$;
  END IF;
END $d3_584$;
DO $d3_585$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_score_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_score_history_contact_id"$q0$;
  END IF;
END $d3_585$;
DO $d3_586$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sdr_closer_assignments_closer_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sdr_closer_assignments_closer_id"$q0$;
  END IF;
END $d3_586$;
DO $d3_587$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sdr_closer_assignments_sdr_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sdr_closer_assignments_sdr_id"$q0$;
  END IF;
END $d3_587$;
DO $d3_588$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sentiment_annotations_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sentiment_annotations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sentiment_annotations_contact_id"$q0$;
  END IF;
END $d3_588$;
DO $d3_589$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_contact_id"$q0$;
  END IF;
END $d3_589$;
DO $d3_590$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_sequence_id"$q0$;
  END IF;
END $d3_590$;
DO $d3_591$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_user_id"$q0$;
  END IF;
END $d3_591$;
DO $d3_592$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_events_enrollment_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_events_enrollment_id"$q0$;
  END IF;
END $d3_592$;
DO $d3_593$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_events_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_events_sequence_id"$q0$;
  END IF;
END $d3_593$;
DO $d3_594$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_enrollment_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_enrollment_id"$q0$;
  END IF;
END $d3_594$;
DO $d3_595$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_sequence_id"$q0$;
  END IF;
END $d3_595$;
DO $d3_596$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_step_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_step_id"$q0$;
  END IF;
END $d3_596$;
DO $d3_597$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequences_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequences_user_id"$q0$;
  END IF;
END $d3_597$;
DO $d3_598$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_smart_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'smart_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_smart_notifications_user_id"$q0$;
  END IF;
END $d3_598$;
DO $d3_599$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sms_campaign_recipients_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_campaign_recipients') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sms_campaign_recipients_contact_id"$q0$;
  END IF;
END $d3_599$;
DO $d3_600$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sms_opt_outs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_opt_outs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sms_opt_outs_contact_id"$q0$;
  END IF;
END $d3_600$;
DO $d3_601$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'uq_social_behavior_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_behavior_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."uq_social_behavior_analysis_contact_id"$q0$;
  END IF;
END $d3_601$;
DO $d3_602$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_consent_audit_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_consent_audit_contact_id"$q0$;
  END IF;
END $d3_602$;
DO $d3_603$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_consent_audit_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_consent_audit_user_id"$q0$;
  END IF;
END $d3_603$;
DO $d3_604$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_insights_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_insights_contact_id"$q0$;
  END IF;
END $d3_604$;
DO $d3_605$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_insights_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_insights_user_id"$q0$;
  END IF;
END $d3_605$;
DO $d3_606$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_life_events_contact_id"$q0$;
  END IF;
END $d3_606$;
DO $d3_607$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_sync_queue_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_sync_queue') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_sync_queue_contact_id"$q0$;
  END IF;
END $d3_607$;
DO $d3_608$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_stakeholder_alerts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stakeholder_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_stakeholder_alerts_company_id"$q0$;
  END IF;
END $d3_608$;
DO $d3_609$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_stakeholder_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stakeholder_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_stakeholder_alerts_contact_id"$q0$;
  END IF;
END $d3_609$;
DO $d3_610$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_life_events_contact_id"$q0$;
  END IF;
END $d3_610$;
DO $d3_611$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_life_events_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_life_events_user_id"$q0$;
  END IF;
END $d3_611$;
DO $d3_612$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_rapport_intel_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_rapport_intel') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_rapport_intel_contact_id"$q0$;
  END IF;
END $d3_612$;
DO $d3_613$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_evaluations_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_evaluations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_evaluations_supplier_id"$q0$;
  END IF;
END $d3_613$;
DO $d3_614$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_homologations_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_homologations_supplier_id"$q0$;
  END IF;
END $d3_614$;
DO $d3_615$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_score_history_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_score_history_supplier_id"$q0$;
  END IF;
END $d3_615$;
DO $d3_616$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_assigned_to' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_assigned_to"$q0$;
  END IF;
END $d3_616$;
DO $d3_617$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_company_id"$q0$;
  END IF;
END $d3_617$;
DO $d3_618$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_contact_id"$q0$;
  END IF;
END $d3_618$;
DO $d3_619$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_user_id"$q0$;
  END IF;
END $d3_619$;
DO $d3_620$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_system_alerts_acknowledged_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'system_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_system_alerts_acknowledged_by"$q0$;
  END IF;
END $d3_620$;
DO $d3_621$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_tasks_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_tasks_contact_id"$q0$;
  END IF;
END $d3_621$;
DO $d3_622$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_tasks_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_tasks_user_id"$q0$;
  END IF;
END $d3_622$;
DO $d3_623$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ticket_comments_ticket_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ticket_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ticket_comments_ticket_id"$q0$;
  END IF;
END $d3_623$;
DO $d3_624$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ticket_comments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ticket_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ticket_comments_user_id"$q0$;
  END IF;
END $d3_624$;
DO $d3_625$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_ab_tests_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_ab_tests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_ab_tests_contact_id"$q0$;
  END IF;
END $d3_625$;
DO $d3_626$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_channel_effectiveness_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_channel_effectiveness') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_channel_effectiveness_contact_id"$q0$;
  END IF;
END $d3_626$;
DO $d3_627$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_intensity_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_intensity_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_intensity_history_contact_id"$q0$;
  END IF;
END $d3_627$;
DO $d3_628$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_intensity_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_intensity_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_intensity_history_interaction_id"$q0$;
  END IF;
END $d3_628$;
DO $d3_629$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_user_known_devices_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_known_devices') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_user_known_devices_user_id"$q0$;
  END IF;
END $d3_629$;
DO $d3_630$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_vak_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_vak_analysis_history_contact_id"$q0$;
  END IF;
END $d3_630$;
DO $d3_631$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_vak_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_vak_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_631$;
DO $d3_632$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_company_id"$q0$;
  END IF;
END $d3_632$;
DO $d3_633$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_contact_id"$q0$;
  END IF;
END $d3_633$;
DO $d3_634$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_user_id"$q0$;
  END IF;
END $d3_634$;
DO $d3_635$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_webauthn_credentials_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_webauthn_credentials_user_id"$q0$;
  END IF;
END $d3_635$;
DO $d3_636$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_ingestion_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_ingestion_logs_contact_id"$q0$;
  END IF;
END $d3_636$;
DO $d3_637$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_ingestion_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_ingestion_logs_user_id"$q0$;
  END IF;
END $d3_637$;
DO $d3_638$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_messages_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_messages_contact_id"$q0$;
  END IF;
END $d3_638$;
DO $d3_639$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'uq_whatsapp_messages_message_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."uq_whatsapp_messages_message_id"$q0$;
  END IF;
END $d3_639$;
DO $d3_640$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_messages_index_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages_index') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_messages_index_contact_id"$q0$;
  END IF;
END $d3_640$;
DO $d3_641$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_transcriptions_whatsapp_message_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_transcriptions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_transcriptions_whatsapp_message_id"$q0$;
  END IF;
END $d3_641$;
DO $d3_642$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_win_loss_records_competitor_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_win_loss_records_competitor_id"$q0$;
  END IF;
END $d3_642$;
DO $d3_643$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_win_loss_records_primary_reason_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_win_loss_records_primary_reason_id"$q0$;
  END IF;
END $d3_643$;
DO $d3_644$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_xp_history_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'xp_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_xp_history_salesperson_id"$q0$;
  END IF;
END $d3_644$;
DO $d3_645$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums' AND c.relkind IN ('r','p')) AND to_regclass('"public"."_stg_pac_nums_pkey"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "_stg_pac_nums_pkey" ON public._stg_pac_nums USING btree (id)$q0$;
  END IF;
END $d3_645$;
DO $d3_646$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_abm_accounts_parent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_abm_accounts_parent" ON public.abm_accounts USING btree (parent_account_id)$q0$;
  END IF;
END $d3_646$;
DO $d3_647$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_abm_committee_account"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_abm_committee_account" ON public.abm_buying_committee USING btree (account_id)$q0$;
  END IF;
END $d3_647$;
DO $d3_648$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'achievements' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_achievements_salesperson_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_achievements_salesperson_id" ON public.achievements USING btree (salesperson_id)$q0$;
  END IF;
END $d3_648$;
DO $d3_649$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_logs' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_auto_logs_rule"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_auto_logs_rule" ON public.automation_logs USING btree (rule_id)$q0$;
  END IF;
END $d3_649$;
DO $d3_650$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'brain_dominance_analysis' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_brain_dominance_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_brain_dominance_contact_id" ON public.brain_dominance_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_650$;
DO $d3_651$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_carrier_scores_segment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_carrier_scores_segment" ON public.carrier_scores USING btree (segment_code)$q0$;
  END IF;
END $d3_651$;
DO $d3_652$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_churn_risk_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_churn_risk_contact" ON public.churn_risk_scores USING btree (contact_id)$q0$;
  END IF;
END $d3_652$;
DO $d3_653$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_client_values_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_client_values_contact" ON public.client_values USING btree (contact_id)$q0$;
  END IF;
END $d3_653$;
DO $d3_654$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_cog_bias_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cog_bias_contact" ON public.cognitive_bias_history USING btree (contact_id)$q0$;
  END IF;
END $d3_654$;
DO $d3_655$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_cognitive_bias_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cognitive_bias_history_interaction_id" ON public.cognitive_bias_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_655$;
DO $d3_656$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_comm_pref_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_comm_pref_contact" ON public.communication_preferences USING btree (contact_id)$q0$;
  END IF;
END $d3_656$;
DO $d3_657$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_companies_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_companies_user_id" ON public.companies USING btree (user_id)$q0$;
  END IF;
END $d3_657$;
DO $d3_658$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_company_addresses_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_company_addresses_company" ON public.company_addresses USING btree (company_id)$q0$;
  END IF;
END $d3_658$;
DO $d3_659$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_cnaes' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_company_cnaes_cnae"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_company_cnaes_cnae" ON public.company_cnaes USING btree (cnae_codigo)$q0$;
  END IF;
END $d3_659$;
DO $d3_660$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_alerts' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_compatibility_alerts_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_compatibility_alerts_contact_id" ON public.compatibility_alerts USING btree (contact_id)$q0$;
  END IF;
END $d3_660$;
DO $d3_661$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_contact_behavior_approver_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contact_behavior_approver_id" ON public.contact_behavior USING btree (approver_id)$q0$;
  END IF;
END $d3_661$;
DO $d3_662$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_cadence_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cadence_contact" ON public.contact_cadence USING btree (contact_id)$q0$;
  END IF;
END $d3_662$;
DO $d3_663$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_next_actions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_cna_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cna_contact_id" ON public.contact_next_actions USING btree (contact_id)$q0$;
  END IF;
END $d3_663$;
DO $d3_664$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_cont_pref_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cont_pref_contact" ON public.contact_preferences USING btree (contact_id)$q0$;
  END IF;
END $d3_664$;
DO $d3_665$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_time_analysis' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_time_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_time_analysis_contact" ON public.contact_time_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_665$;
DO $d3_666$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_contacts_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contacts_company" ON public.contacts USING btree (company_id)$q0$;
  END IF;
END $d3_666$;
DO $d3_667$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_contacts_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contacts_user_id" ON public.contacts USING btree (user_id)$q0$;
  END IF;
END $d3_667$;
DO $d3_668$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_crm_consent_audit_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_crm_consent_audit_contact_id" ON public.crm_consent_audit_logs USING btree (contact_id)$q0$;
  END IF;
END $d3_668$;
DO $d3_669$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_crm_consent_audit_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_crm_consent_audit_user_id" ON public.crm_consent_audit_logs USING btree (user_id)$q0$;
  END IF;
END $d3_669$;
DO $d3_670$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_objection_intelligence' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_objection_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_objection_contact_id" ON public.crm_objection_intelligence USING btree (contact_id)$q0$;
  END IF;
END $d3_670$;
DO $d3_671$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_customers_sdr_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_customers_sdr_id" ON public.customers USING btree (sdr_id)$q0$;
  END IF;
END $d3_671$;
DO $d3_672$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_customers_vendedor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_customers_vendedor" ON public.customers USING btree (vendedor_id)$q0$;
  END IF;
END $d3_672$;
DO $d3_673$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_dr_docs_room"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dr_docs_room" ON public.deal_room_documents USING btree (room_id)$q0$;
  END IF;
END $d3_673$;
DO $d3_674$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_dr_stakeholders_room"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dr_stakeholders_room" ON public.deal_room_stakeholders USING btree (room_id)$q0$;
  END IF;
END $d3_674$;
DO $d3_675$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_deals_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_deals_company" ON public.deals USING btree (company_id)$q0$;
  END IF;
END $d3_675$;
DO $d3_676$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_deals_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_deals_user" ON public.deals USING btree (user_id)$q0$;
  END IF;
END $d3_676$;
DO $d3_677$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_decision_criteria_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_decision_criteria_contact" ON public.decision_criteria USING btree (contact_id)$q0$;
  END IF;
END $d3_677$;
DO $d3_678$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_disc_analysis_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_analysis_history_contact" ON public.disc_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_678$;
DO $d3_679$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_disc_analysis_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_analysis_history_interaction_id" ON public.disc_analysis_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_679$;
DO $d3_680$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_disc_communication_logs_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_communication_logs_contact" ON public.disc_communication_logs USING btree (contact_id)$q0$;
  END IF;
END $d3_680$;
DO $d3_681$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_disc_communication_logs_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_communication_logs_interaction_id" ON public.disc_communication_logs USING btree (interaction_id)$q0$;
  END IF;
END $d3_681$;
DO $d3_682$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_templates' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_document_templates_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_document_templates_user" ON public.document_templates USING btree (user_id)$q0$;
  END IF;
END $d3_682$;
DO $d3_683$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_document_views_signature"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_document_views_signature" ON public.document_views USING btree (signature_id)$q0$;
  END IF;
END $d3_683$;
DO $d3_684$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_efr_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_efr_contact" ON public.email_finder_results USING btree (contact_id)$q0$;
  END IF;
END $d3_684$;
DO $d3_685$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_email_verif_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_email_verif_contact" ON public.email_verifications USING btree (contact_id)$q0$;
  END IF;
END $d3_685$;
DO $d3_686$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_anchors' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_emotional_anchors_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_anchors_contact" ON public.emotional_anchors USING btree (contact_id)$q0$;
  END IF;
END $d3_686$;
DO $d3_687$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_emotional_states_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_states_contact" ON public.emotional_states_history USING btree (contact_id)$q0$;
  END IF;
END $d3_687$;
DO $d3_688$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_emotional_states_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_states_history_interaction_id" ON public.emotional_states_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_688$;
DO $d3_689$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_eq_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_eq_analysis_contact" ON public.eq_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_689$;
DO $d3_690$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_eq_analysis_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_eq_analysis_history_interaction_id" ON public.eq_analysis_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_690$;
DO $d3_691$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_fs_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_fs_contact" ON public.form_submissions USING btree (contact_id)$q0$;
  END IF;
END $d3_691$;
DO $d3_692$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_fs_form"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_fs_form" ON public.form_submissions USING btree (form_id)$q0$;
  END IF;
END $d3_692$;
DO $d3_693$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_handoff_from"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_handoff_from" ON public.handoff_requests USING btree (from_member_id)$q0$;
  END IF;
END $d3_693$;
DO $d3_694$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_handoff_to"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_handoff_to" ON public.handoff_requests USING btree (to_member_id)$q0$;
  END IF;
END $d3_694$;
DO $d3_695$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alerts' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_health_alerts_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_health_alerts_contact" ON public.health_alerts USING btree (contact_id)$q0$;
  END IF;
END $d3_695$;
DO $d3_696$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_hidden_objections_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_hidden_objections_contact" ON public.hidden_objections USING btree (contact_id)$q0$;
  END IF;
END $d3_696$;
DO $d3_697$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_hidden_objections_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_hidden_objections_interaction_id" ON public.hidden_objections USING btree (interaction_id)$q0$;
  END IF;
END $d3_697$;
DO $d3_698$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_dlq_webhook_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dlq_webhook_id" ON public.incoming_webhook_dlq USING btree (webhook_id)$q0$;
  END IF;
END $d3_698$;
DO $d3_699$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_insights_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_insights_contact" ON public.insights USING btree (contact_id)$q0$;
  END IF;
END $d3_699$;
DO $d3_700$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_interactions_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_company" ON public.interactions USING btree (company_id)$q0$;
  END IF;
END $d3_700$;
DO $d3_701$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_interactions_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_contact" ON public.interactions USING btree (contact_id)$q0$;
  END IF;
END $d3_701$;
DO $d3_702$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_interactions_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_user_id" ON public.interactions USING btree (user_id)$q0$;
  END IF;
END $d3_702$;
DO $d3_703$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_life_events_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_life_events_contact" ON public.life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_703$;
DO $d3_704$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_behavioral_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_neuro_history_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_neuro_history_contact_id" ON public.neuro_behavioral_history USING btree (contact_id)$q0$;
  END IF;
END $d3_704$;
DO $d3_705$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_neuro_pnl_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_neuro_pnl_contact_id" ON public.neuro_pnl_sessions USING btree (contact_id)$q0$;
  END IF;
END $d3_705$;
DO $d3_706$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'offer_suggestions' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_offer_suggestions_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_offer_suggestions_contact" ON public.offer_suggestions USING btree (contact_id)$q0$;
  END IF;
END $d3_706$;
DO $d3_707$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_phone_val_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_phone_val_contact" ON public.phone_validations USING btree (contact_id)$q0$;
  END IF;
END $d3_707$;
DO $d3_708$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_purchase_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_purchase_history_contact" ON public.purchase_history USING btree (contact_id)$q0$;
  END IF;
END $d3_708$;
DO $d3_709$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_purchase_history_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_purchase_history_user" ON public.purchase_history USING btree (user_id)$q0$;
  END IF;
END $d3_709$;
DO $d3_710$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'reporting'::regnamespace AND c.relname = 'mv_daily_kpis' AND c.relkind IN ('r','p')) AND to_regclass('"reporting"."idx_mv_daily_kpis_date"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "idx_mv_daily_kpis_date" ON reporting.mv_daily_kpis USING btree (snapshot_date)$q0$;
  END IF;
END $d3_710$;
DO $d3_711$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'reporting'::regnamespace AND c.relname = 'mv_daily_stats' AND c.relkind IN ('r','p')) AND to_regclass('"reporting"."idx_mv_daily_stats_date"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "idx_mv_daily_stats_date" ON reporting.mv_daily_stats USING btree (stats_date)$q0$;
  END IF;
END $d3_711$;
DO $d3_712$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_analysis' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_rfm_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_rfm_analysis_contact" ON public.rfm_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_712$;
DO $d3_713$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_rfm_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_rfm_history_contact" ON public.rfm_history USING btree (contact_id)$q0$;
  END IF;
END $d3_713$;
DO $d3_714$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_sales_tasks_sale_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sales_tasks_sale_id" ON public.sales_tasks USING btree (sale_id)$q0$;
  END IF;
END $d3_714$;
DO $d3_715$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_sales_tasks_sp"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sales_tasks_sp" ON public.sales_tasks USING btree (salesperson_id)$q0$;
  END IF;
END $d3_715$;
DO $d3_716$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_score_history_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_score_history_contact_id" ON public.score_history USING btree (contact_id)$q0$;
  END IF;
END $d3_716$;
DO $d3_717$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_sdr_closer_closer"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sdr_closer_closer" ON public.sdr_closer_assignments USING btree (closer_id)$q0$;
  END IF;
END $d3_717$;
DO $d3_718$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_sdr_closer_sdr"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sdr_closer_sdr" ON public.sdr_closer_assignments USING btree (sdr_id)$q0$;
  END IF;
END $d3_718$;
DO $d3_719$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'search_products_cache' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_search_products_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_search_products_user" ON public.search_products_cache USING btree (user_id)$q0$;
  END IF;
END $d3_719$;
DO $d3_720$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_seq_send_log_enrollment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_seq_send_log_enrollment" ON public.sequence_send_log USING btree (enrollment_id)$q0$;
  END IF;
END $d3_720$;
DO $d3_721$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_consent_audit_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_consent_audit_contact" ON public.social_consent_audit USING btree (contact_id)$q0$;
  END IF;
END $d3_721$;
DO $d3_722$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_life_events' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_social_life_events_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_social_life_events_contact" ON public.social_life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_722$;
DO $d3_723$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_suggested_life_events_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_suggested_life_events_contact_id" ON public.suggested_life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_723$;
DO $d3_724$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_supplier_homologations_supplier"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_supplier_homologations_supplier" ON public.supplier_homologations USING btree (supplier_id)$q0$;
  END IF;
END $d3_724$;
DO $d3_725$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_tasks_contact_id_fk"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_tasks_contact_id_fk" ON public.tasks USING btree (contact_id)$q0$;
  END IF;
END $d3_725$;
DO $d3_726$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_vak_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_vak_analysis_contact" ON public.vak_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_726$;
DO $d3_727$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_vak_analysis_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_vak_analysis_user" ON public.vak_analysis_history USING btree (user_id)$q0$;
  END IF;
END $d3_727$;
DO $d3_728$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_whatsapp_messages_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_whatsapp_messages_contact_id" ON public.whatsapp_messages USING btree (contact_id)$q0$;
  END IF;
END $d3_728$;
DO $d3_729$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_win_loss_records_competitor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_win_loss_records_competitor" ON public.win_loss_records USING btree (competitor_id)$q0$;
  END IF;
END $d3_729$;
DO $d3_730$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records' AND c.relkind IN ('r','p')) AND to_regclass('"public"."idx_win_loss_records_primary_reason"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_win_loss_records_primary_reason" ON public.win_loss_records USING btree (primary_reason_id)$q0$;
  END IF;
END $d3_730$;
DO $d3_731$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_cost_log' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_acl_occurred"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_acl_occurred" ON zapp_history.ai_cost_log USING btree (occurred_at DESC)$q0$;
  END IF;
END $d3_731$;
DO $d3_732$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_cost_log' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ai_cost_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_cost_contact" ON zapp_history.ai_cost_log USING btree (contact_id)$q0$;
  END IF;
END $d3_732$;
DO $d3_733$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_training_dataset' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ai_training_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_training_contact" ON zapp_history.ai_training_dataset USING btree (contact_id)$q0$;
  END IF;
END $d3_733$;
DO $d3_734$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_training_dataset' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ai_training_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_training_conv" ON zapp_history.ai_training_dataset USING btree (conversation_id)$q0$;
  END IF;
END $d3_734$;
DO $d3_735$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'async_request_log' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_arl_entity"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_arl_entity" ON zapp_history.async_request_log USING btree (entity_type, entity_id)$q0$;
  END IF;
END $d3_735$;
DO $d3_736$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'async_request_log' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_arl_kind_time"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_arl_kind_time" ON zapp_history.async_request_log USING btree (request_kind, triggered_at DESC)$q0$;
  END IF;
END $d3_736$;
DO $d3_737$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_cds_contact_date"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_contact_date" ON zapp_history.conversation_daily_summaries USING btree (contact_id, summary_date DESC)$q0$;
  END IF;
END $d3_737$;
DO $d3_738$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_cds_date"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_date" ON zapp_history.conversation_daily_summaries USING btree (summary_date DESC)$q0$;
  END IF;
END $d3_738$;
DO $d3_739$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_cds_pending_sync"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_pending_sync" ON zapp_history.conversation_daily_summaries USING btree (created_at) WHERE (synced_to_interactions = false)$q0$;
  END IF;
END $d3_739$;
DO $d3_740$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_daily_summaries_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_company" ON zapp_history.conversation_daily_summaries USING btree (company_id)$q0$;
  END IF;
END $d3_740$;
DO $d3_741$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_daily_summaries_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_conv" ON zapp_history.conversation_daily_summaries USING btree (conversation_id)$q0$;
  END IF;
END $d3_741$;
DO $d3_742$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_daily_summaries_interaction"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_interaction" ON zapp_history.conversation_daily_summaries USING btree (interaction_id)$q0$;
  END IF;
END $d3_742$;
DO $d3_743$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_conv_wpp_conn"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conv_wpp_conn" ON zapp_history.conversations USING btree (whatsapp_connection_id)$q0$;
  END IF;
END $d3_743$;
DO $d3_744$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_conversations_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_company" ON zapp_history.conversations USING btree (company_id, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_744$;
DO $d3_745$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_conversations_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_contact" ON zapp_history.conversations USING btree (contact_id, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_745$;
DO $d3_746$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_conversations_remote_jid"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_remote_jid" ON zapp_history.conversations USING btree (remote_jid)$q0$;
  END IF;
END $d3_746$;
DO $d3_747$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_conversations_status"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_status" ON zapp_history.conversations USING btree (status, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_747$;
DO $d3_748$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_audio_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_audio_conv" ON zapp_history.message_audio USING btree (conversation_id)$q0$;
  END IF;
END $d3_748$;
DO $d3_749$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ma_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ma_contact_created" ON zapp_history.message_audio USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_749$;
DO $d3_750$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ma_pending_transcription"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ma_pending_transcription" ON zapp_history.message_audio USING btree (created_at) WHERE ((transcription_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (transcription_attempts < 5))$q0$;
  END IF;
END $d3_750$;
DO $d3_751$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_embeddings' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_me_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_me_contact" ON zapp_history.message_embeddings USING btree (contact_id)$q0$;
  END IF;
END $d3_751$;
DO $d3_752$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ml_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_contact" ON zapp_history.message_links USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_752$;
DO $d3_753$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ml_conversation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_conversation" ON zapp_history.message_links USING btree (conversation_id)$q0$;
  END IF;
END $d3_753$;
DO $d3_754$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ml_domain"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_domain" ON zapp_history.message_links USING btree (domain)$q0$;
  END IF;
END $d3_754$;
DO $d3_755$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ml_message"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_message" ON zapp_history.message_links USING btree (message_id)$q0$;
  END IF;
END $d3_755$;
DO $d3_756$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ml_pending"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_pending" ON zapp_history.message_links USING btree (created_at) WHERE ((fetch_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (fetch_attempts < 3))$q0$;
  END IF;
END $d3_756$;
DO $d3_757$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_media_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_media_conv" ON zapp_history.message_media USING btree (conversation_id)$q0$;
  END IF;
END $d3_757$;
DO $d3_758$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_mm_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_contact_created" ON zapp_history.message_media USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_758$;
DO $d3_759$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_mm_message"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_message" ON zapp_history.message_media USING btree (message_id)$q0$;
  END IF;
END $d3_759$;
DO $d3_760$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_mm_pending_download"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_pending_download" ON zapp_history.message_media USING btree (created_at) WHERE ((download_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (download_attempts < 5))$q0$;
  END IF;
END $d3_760$;
DO $d3_761$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_mm_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_type" ON zapp_history.message_media USING btree (media_type, created_at DESC)$q0$;
  END IF;
END $d3_761$;
DO $d3_762$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_auth"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_auth" ON zapp_history.messages USING btree (((decision_authority ->> 'level'::text))) WHERE (decision_authority IS NOT NULL)$q0$;
  END IF;
END $d3_762$;
DO $d3_763$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_bant"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_bant" ON zapp_history.messages USING btree (((bant_score ->> 'classification'::text))) WHERE (bant_score IS NOT NULL)$q0$;
  END IF;
END $d3_763$;
DO $d3_764$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_budget"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_budget" ON zapp_history.messages USING btree (budget_detected DESC NULLS LAST) WHERE (budget_detected IS NOT NULL)$q0$;
  END IF;
END $d3_764$;
DO $d3_765$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_budget_sens"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_budget_sens" ON zapp_history.messages USING btree (((budget_sensitivity ->> 'sensitivity'::text))) WHERE (budget_sensitivity IS NOT NULL)$q0$;
  END IF;
END $d3_765$;
DO $d3_766$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_business_hours"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_business_hours" ON zapp_history.messages USING btree (in_business_hours)$q0$;
  END IF;
END $d3_766$;
DO $d3_767$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_buying_triggers"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_buying_triggers" ON zapp_history.messages USING gin (buying_triggers) WHERE ((buying_triggers IS NOT NULL) AND (array_length(buying_triggers, 1) > 0))$q0$;
  END IF;
END $d3_767$;
DO $d3_768$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_churn_risk"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_churn_risk" ON zapp_history.messages USING btree (((churn_risk ->> 'risk'::text))) WHERE ((churn_risk IS NOT NULL) AND ((churn_risk ->> 'risk'::text) <> 'none'::text))$q0$;
  END IF;
END $d3_768$;
DO $d3_769$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_company_size"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_company_size" ON zapp_history.messages USING btree (((company_size ->> 'size'::text))) WHERE (company_size IS NOT NULL)$q0$;
  END IF;
END $d3_769$;
DO $d3_770$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_competitor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_competitor" ON zapp_history.messages USING btree (((competitor_mention ->> 'context'::text))) WHERE (competitor_mention IS NOT NULL)$q0$;
  END IF;
END $d3_770$;
DO $d3_771$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_complexity"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_complexity" ON zapp_history.messages USING btree (((order_complexity ->> 'level'::text))) WHERE (order_complexity IS NOT NULL)$q0$;
  END IF;
END $d3_771$;
DO $d3_772$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_contact_created" ON zapp_history.messages USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_772$;
DO $d3_773$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_content_fts"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_content_fts" ON zapp_history.messages USING gin (to_tsvector('portuguese'::regconfig, COALESCE(content, ''::text)))$q0$;
  END IF;
END $d3_773$;
DO $d3_774$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_conversation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_conversation" ON zapp_history.messages USING btree (conversation_id, created_at DESC)$q0$;
  END IF;
END $d3_774$;
DO $d3_775$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_credibility"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_credibility" ON zapp_history.messages USING btree (((credibility ->> 'level'::text))) WHERE (credibility IS NOT NULL)$q0$;
  END IF;
END $d3_775$;
DO $d3_776$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_customization"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_customization" ON zapp_history.messages USING gin (customization_extracted) WHERE (customization_extracted IS NOT NULL)$q0$;
  END IF;
END $d3_776$;
DO $d3_777$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_delivery"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_delivery" ON zapp_history.messages USING btree (((delivery_preference ->> 'method'::text))) WHERE (delivery_preference IS NOT NULL)$q0$;
  END IF;
END $d3_777$;
DO $d3_778$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_direction"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_direction" ON zapp_history.messages USING btree (direction, created_at DESC)$q0$;
  END IF;
END $d3_778$;
DO $d3_779$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_disc"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_disc" ON zapp_history.messages USING btree (((disc_profile ->> 'dominant'::text))) WHERE (disc_profile IS NOT NULL)$q0$;
  END IF;
END $d3_779$;
DO $d3_780$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_emotion"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_emotion" ON zapp_history.messages USING btree (((emotional_state ->> 'dominant'::text))) WHERE (emotional_state IS NOT NULL)$q0$;
  END IF;
END $d3_780$;
DO $d3_781$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_event_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_event_type" ON zapp_history.messages USING btree (event_type) WHERE (event_type IS NOT NULL)$q0$;
  END IF;
END $d3_781$;
DO $d3_782$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_funnel_stage"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_funnel_stage" ON zapp_history.messages USING btree (funnel_stage) WHERE (funnel_stage IS NOT NULL)$q0$;
  END IF;
END $d3_782$;
DO $d3_783$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_hesitation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_hesitation" ON zapp_history.messages USING btree (((hesitation ->> 'level'::text))) WHERE (hesitation IS NOT NULL)$q0$;
  END IF;
END $d3_783$;
DO $d3_784$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_intent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_intent" ON zapp_history.messages USING btree (primary_intent) WHERE (primary_intent IS NOT NULL)$q0$;
  END IF;
END $d3_784$;
DO $d3_785$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_journey"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_journey" ON zapp_history.messages USING btree (journey_stage) WHERE (journey_stage IS NOT NULL)$q0$;
  END IF;
END $d3_785$;
DO $d3_786$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_lang"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_lang" ON zapp_history.messages USING btree (((language_info ->> 'lang'::text))) WHERE (language_info IS NOT NULL)$q0$;
  END IF;
END $d3_786$;
DO $d3_787$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_lead_score"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_lead_score" ON zapp_history.messages USING btree (lead_score DESC NULLS LAST) WHERE (lead_score IS NOT NULL)$q0$;
  END IF;
END $d3_787$;
DO $d3_788$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_nlp_order"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_nlp_order" ON zapp_history.messages USING gin (nlp_structured_order) WHERE (nlp_structured_order IS NOT NULL)$q0$;
  END IF;
END $d3_788$;
DO $d3_789$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_nlp_sentiment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_nlp_sentiment" ON zapp_history.messages USING btree (nlp_sentiment) WHERE (nlp_sentiment IS NOT NULL)$q0$;
  END IF;
END $d3_789$;
DO $d3_790$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_objections"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_objections" ON zapp_history.messages USING gin (objections) WHERE ((objections IS NOT NULL) AND (array_length(objections, 1) > 0))$q0$;
  END IF;
END $d3_790$;
DO $d3_791$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_priority_quad"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_priority_quad" ON zapp_history.messages USING btree (priority_quadrant) WHERE (priority_quadrant IS NOT NULL)$q0$;
  END IF;
END $d3_791$;
DO $d3_792$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_question_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_question_type" ON zapp_history.messages USING btree (((question_analysis ->> 'type'::text))) WHERE (question_analysis IS NOT NULL)$q0$;
  END IF;
END $d3_792$;
DO $d3_793$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_quoted_msg"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_quoted_msg" ON zapp_history.messages USING btree (quoted_message_id) WHERE (quoted_message_id IS NOT NULL)$q0$;
  END IF;
END $d3_793$;
DO $d3_794$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_referral"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_referral" ON zapp_history.messages USING btree (((referral_source ->> 'source'::text))) WHERE (referral_source IS NOT NULL)$q0$;
  END IF;
END $d3_794$;
DO $d3_795$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_rel_status"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_rel_status" ON zapp_history.messages USING btree (((relationship_status ->> 'status'::text))) WHERE (relationship_status IS NOT NULL)$q0$;
  END IF;
END $d3_795$;
DO $d3_796$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_speaker_role"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_speaker_role" ON zapp_history.messages USING btree (speaker_role) WHERE (speaker_role IS NOT NULL)$q0$;
  END IF;
END $d3_796$;
DO $d3_797$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_suggested_response"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_suggested_response" ON zapp_history.messages USING btree (suggested_response_at) WHERE (suggested_response_at IS NOT NULL)$q0$;
  END IF;
END $d3_797$;
DO $d3_798$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_tone"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_tone" ON zapp_history.messages USING btree (((communication_tone ->> 'tone'::text))) WHERE (communication_tone IS NOT NULL)$q0$;
  END IF;
END $d3_798$;
DO $d3_799$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_topics"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_topics" ON zapp_history.messages USING gin (topics) WHERE ((topics IS NOT NULL) AND (array_length(topics, 1) > 0))$q0$;
  END IF;
END $d3_799$;
DO $d3_800$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_messages_unit"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_unit" ON zapp_history.messages USING btree (unit_of_measure) WHERE (unit_of_measure IS NOT NULL)$q0$;
  END IF;
END $d3_800$;
DO $d3_801$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_msg_bant_classification"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_bant_classification" ON zapp_history.messages USING btree (((bant_score ->> 'classification'::text)))$q0$;
  END IF;
END $d3_801$;
DO $d3_802$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_msg_primary_intent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_primary_intent" ON zapp_history.messages USING btree (primary_intent) WHERE (nlp_processed_at IS NOT NULL)$q0$;
  END IF;
END $d3_802$;
DO $d3_803$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_msg_quarantined"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_quarantined" ON zapp_history.messages USING btree (created_at DESC) WHERE (quarantined = true)$q0$;
  END IF;
END $d3_803$;
DO $d3_804$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_msg_sql_qualified_recent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_sql_qualified_recent" ON zapp_history.messages USING btree (created_at DESC) WHERE ((lead_score >= 80) AND (quarantined = false))$q0$;
  END IF;
END $d3_804$;
DO $d3_805$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'phone_to_contact' AND c.relkind IN ('r','p')) AND to_regclass('"zapp_history"."idx_ptc_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ptc_contact" ON zapp_history.phone_to_contact USING btree (contact_id)$q0$;
  END IF;
END $d3_805$;
COMMIT;

-- DOWN MIGRATION (Rollback): na produção nada é alterado.
