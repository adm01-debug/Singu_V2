-- Reconciliação repositório x produção, lote D3 (16/12/2026): ESTRUTURA.
-- Gatilhos, views, chaves, colunas e índices alinhados com a produção, e as tabelas que a produção
-- guarda no schema _dormant movidas para lá. Cada bloco compara com o estado atual antes de agir;
-- na produção tudo já bate e nada é alterado (nenhum bloco executa DDL, nenhuma tabela é travada).
-- Restrições UNIQUE que a produção mantém como índice único de mesmo nome ficam como estão (mesmo efeito).
-- Também: colunas calculadas, audit_log como tabela simples (as partições confundiam a mesclagem de
-- registros, que procura vínculos em toda tabela com entity_id) e as policies das tabelas em _dormant.
-- Ficam para depois: tamanho de varchar/numeric de 125 colunas, full_name calculado de contacts e
-- profiles (dezenas de views dependem), a chave de _stg_pac_nums, 2 índices com definição diferente e
-- 15 tabelas/views que a produção não tem em lugar nenhum.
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
DO $d3_105$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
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
  PERFORM set_config('search_path', sp, true);
END $d3_105$;
DO $d3_106$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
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
  PERFORM set_config('search_path', sp, true);
END $d3_106$;
DO $d3_107$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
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
  PERFORM set_config('search_path', sp, true);
END $d3_107$;
DO $d3_108$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_account_plans') AND k.conname = 'abm_account_plans_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_account_plans" DROP CONSTRAINT "abm_account_plans_account_id_fkey"$q0$;
  END IF;
END $d3_108$;
DO $d3_109$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts') AND k.conname = 'abm_accounts_parent_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_accounts" DROP CONSTRAINT "abm_accounts_parent_account_id_fkey"$q0$;
  END IF;
END $d3_109$;
DO $d3_110$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee') AND k.conname = 'abm_buying_committee_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_buying_committee" DROP CONSTRAINT "abm_buying_committee_account_id_fkey"$q0$;
  END IF;
END $d3_110$;
DO $d3_111$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_whitespace_opportunities') AND k.conname = 'abm_whitespace_opportunities_account_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."abm_whitespace_opportunities" DROP CONSTRAINT "abm_whitespace_opportunities_account_id_fkey"$q0$;
  END IF;
END $d3_111$;
DO $d3_112$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_blocked_log') AND k.conname = 'access_blocked_log_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."access_blocked_log" DROP CONSTRAINT "access_blocked_log_user_id_fkey"$q0$;
  END IF;
END $d3_112$;
DO $d3_113$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_security_settings') AND k.conname = 'access_security_settings_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."access_security_settings" DROP CONSTRAINT "access_security_settings_user_id_fkey"$q0$;
  END IF;
END $d3_113$;
DO $d3_114$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_chat_messages') AND k.conname = 'ai_chat_messages_thread_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_chat_messages" DROP CONSTRAINT "ai_chat_messages_thread_id_fkey"$q0$;
  END IF;
END $d3_114$;
DO $d3_115$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND k.conname = 'ai_recommendation_audit_logs_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_audit_logs" DROP CONSTRAINT "ai_recommendation_audit_logs_contact_id_fkey"$q0$;
  END IF;
END $d3_115$;
DO $d3_116$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND k.conname = 'ai_recommendation_audit_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_audit_logs" DROP CONSTRAINT "ai_recommendation_audit_logs_user_id_fkey"$q0$;
  END IF;
END $d3_116$;
DO $d3_117$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_logs') AND k.conname = 'ai_recommendation_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_recommendation_logs" DROP CONSTRAINT "ai_recommendation_logs_user_id_fkey"$q0$;
  END IF;
END $d3_117$;
DO $d3_118$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND k.conname = 'ai_tone_preferences_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_tone_preferences" DROP CONSTRAINT "ai_tone_preferences_company_id_fkey"$q0$;
  END IF;
END $d3_118$;
DO $d3_119$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND k.conname = 'ai_tone_preferences_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ai_tone_preferences" DROP CONSTRAINT "ai_tone_preferences_user_id_fkey"$q0$;
  END IF;
END $d3_119$;
DO $d3_120$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'applied_objection_responses') AND k.conname = 'applied_objection_responses_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."applied_objection_responses" DROP CONSTRAINT "applied_objection_responses_user_id_fkey"$q0$;
  END IF;
END $d3_120$;
DO $d3_121$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'canned_responses') AND k.conname = 'canned_responses_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."canned_responses" DROP CONSTRAINT "canned_responses_user_id_fkey"$q0$;
  END IF;
END $d3_121$;
DO $d3_122$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores') AND k.conname = 'churn_risk_scores_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."churn_risk_scores" DROP CONSTRAINT "churn_risk_scores_contact_id_fkey"$q0$;
  END IF;
END $d3_122$;
DO $d3_123$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'city_whitelist') AND k.conname = 'city_whitelist_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."city_whitelist" DROP CONSTRAINT "city_whitelist_user_id_fkey"$q0$;
  END IF;
END $d3_123$;
DO $d3_124$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND k.conname = 'companies_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP CONSTRAINT "companies_user_id_fkey"$q0$;
  END IF;
END $d3_124$;
DO $d3_125$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND k.conname = 'competitors_user_id_name_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP CONSTRAINT "competitors_user_id_name_key"$q0$;
  END IF;
END $d3_125$;
DO $d3_126$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND k.conname = 'connection_anomalies_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_anomalies" DROP CONSTRAINT "connection_anomalies_connection_id_fkey"$q0$;
  END IF;
END $d3_126$;
DO $d3_127$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND k.conname = 'connection_anomalies_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_anomalies" DROP CONSTRAINT "connection_anomalies_webhook_id_fkey"$q0$;
  END IF;
END $d3_127$;
DO $d3_128$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_quotas') AND k.conname = 'connection_quotas_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_quotas" DROP CONSTRAINT "connection_quotas_webhook_id_fkey"$q0$;
  END IF;
END $d3_128$;
DO $d3_129$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_test_logs') AND k.conname = 'connection_test_logs_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."connection_test_logs" DROP CONSTRAINT "connection_test_logs_connection_id_fkey"$q0$;
  END IF;
END $d3_129$;
DO $d3_130$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND k.conname = 'contact_analytical_profile_versions_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profile_versions" DROP CONSTRAINT "contact_analytical_profile_versions_contact_id_fkey"$q0$;
  END IF;
END $d3_130$;
DO $d3_131$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND k.conname = 'contact_analytical_profile_versions_profile_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profile_versions" DROP CONSTRAINT "contact_analytical_profile_versions_profile_id_fkey"$q0$;
  END IF;
END $d3_131$;
DO $d3_132$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND k.conname = 'contact_analytical_profiles_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profiles" DROP CONSTRAINT "contact_analytical_profiles_contact_id_fkey"$q0$;
  END IF;
END $d3_132$;
DO $d3_133$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND k.conname = 'contact_analytical_profiles_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_analytical_profiles" DROP CONSTRAINT "contact_analytical_profiles_user_id_fkey"$q0$;
  END IF;
END $d3_133$;
DO $d3_134$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND k.conname = 'contact_automation_settings_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_automation_settings" DROP CONSTRAINT "contact_automation_settings_contact_id_fkey"$q0$;
  END IF;
END $d3_134$;
DO $d3_135$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND k.conname = 'contact_automation_settings_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_automation_settings" DROP CONSTRAINT "contact_automation_settings_user_id_fkey"$q0$;
  END IF;
END $d3_135$;
DO $d3_136$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND k.conname = 'contact_behavior_approver_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_behavior" DROP CONSTRAINT "contact_behavior_approver_id_fkey"$q0$;
  END IF;
END $d3_136$;
DO $d3_137$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND k.conname = 'contact_behavior_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_behavior" DROP CONSTRAINT "contact_behavior_contact_id_fkey"$q0$;
  END IF;
END $d3_137$;
DO $d3_138$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_business_context') AND k.conname = 'contact_business_context_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_business_context" DROP CONSTRAINT "contact_business_context_contact_id_fkey"$q0$;
  END IF;
END $d3_138$;
DO $d3_139$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_decision_making') AND k.conname = 'contact_decision_making_approver_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_decision_making" DROP CONSTRAINT "contact_decision_making_approver_id_fkey"$q0$;
  END IF;
END $d3_139$;
DO $d3_140$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_rapport_strategy') AND k.conname = 'contact_rapport_strategy_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_rapport_strategy" DROP CONSTRAINT "contact_rapport_strategy_contact_id_fkey"$q0$;
  END IF;
END $d3_140$;
DO $d3_141$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_report_overrides') AND k.conname = 'contact_report_overrides_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contact_report_overrides" DROP CONSTRAINT "contact_report_overrides_contact_id_fkey"$q0$;
  END IF;
END $d3_141$;
DO $d3_142$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND k.conname = 'contacts_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP CONSTRAINT "contacts_user_id_fkey"$q0$;
  END IF;
END $d3_142$;
DO $d3_143$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND k.conname = 'conversation_analyses_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."conversation_analyses" DROP CONSTRAINT "conversation_analyses_contact_id_fkey"$q0$;
  END IF;
END $d3_143$;
DO $d3_144$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND k.conname = 'conversation_analyses_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."conversation_analyses" DROP CONSTRAINT "conversation_analyses_interaction_id_fkey"$q0$;
  END IF;
END $d3_144$;
DO $d3_145$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND k.conname = 'csat_surveys_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."csat_surveys" DROP CONSTRAINT "csat_surveys_user_id_fkey"$q0$;
  END IF;
END $d3_145$;
DO $d3_146$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_field_values') AND k.conname = 'custom_field_values_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."custom_field_values" DROP CONSTRAINT "custom_field_values_user_id_fkey"$q0$;
  END IF;
END $d3_146$;
DO $d3_147$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_fields') AND k.conname = 'custom_fields_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."custom_fields" DROP CONSTRAINT "custom_fields_user_id_fkey"$q0$;
  END IF;
END $d3_147$;
DO $d3_148$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_forecasts') AND k.conname = 'deal_forecasts_period_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_forecasts" DROP CONSTRAINT "deal_forecasts_period_id_fkey"$q0$;
  END IF;
END $d3_148$;
DO $d3_149$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_activities') AND k.conname = 'deal_room_activities_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_activities" DROP CONSTRAINT "deal_room_activities_room_id_fkey"$q0$;
  END IF;
END $d3_149$;
DO $d3_150$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_comments') AND k.conname = 'deal_room_comments_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_comments" DROP CONSTRAINT "deal_room_comments_room_id_fkey"$q0$;
  END IF;
END $d3_150$;
DO $d3_151$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents') AND k.conname = 'deal_room_documents_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_documents" DROP CONSTRAINT "deal_room_documents_room_id_fkey"$q0$;
  END IF;
END $d3_151$;
DO $d3_152$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_milestones') AND k.conname = 'deal_room_milestones_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_milestones" DROP CONSTRAINT "deal_room_milestones_room_id_fkey"$q0$;
  END IF;
END $d3_152$;
DO $d3_153$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders') AND k.conname = 'deal_room_stakeholders_room_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deal_room_stakeholders" DROP CONSTRAINT "deal_room_stakeholders_room_id_fkey"$q0$;
  END IF;
END $d3_153$;
DO $d3_154$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND k.conname = 'deals_pipeline_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP CONSTRAINT "deals_pipeline_id_fkey"$q0$;
  END IF;
END $d3_154$;
DO $d3_155$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND k.conname = 'deals_stage_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP CONSTRAINT "deals_stage_id_fkey"$q0$;
  END IF;
END $d3_155$;
DO $d3_156$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND k.conname = 'device_login_notifications_device_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."device_login_notifications" DROP CONSTRAINT "device_login_notifications_device_id_fkey"$q0$;
  END IF;
END $d3_156$;
DO $d3_157$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND k.conname = 'device_login_notifications_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."device_login_notifications" DROP CONSTRAINT "device_login_notifications_user_id_fkey"$q0$;
  END IF;
END $d3_157$;
DO $d3_158$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_company_id_fkey"$q0$;
  END IF;
END $d3_158$;
DO $d3_159$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_contact_id_fkey"$q0$;
  END IF;
END $d3_159$;
DO $d3_160$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND k.conname = 'document_signatures_template_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signatures" DROP CONSTRAINT "document_signatures_template_id_fkey"$q0$;
  END IF;
END $d3_160$;
DO $d3_161$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views') AND k.conname = 'document_views_signature_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."document_views" DROP CONSTRAINT "document_views_signature_id_fkey"$q0$;
  END IF;
END $d3_161$;
DO $d3_162$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND k.conname = 'email_campaigns_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP CONSTRAINT "email_campaigns_user_id_fkey"$q0$;
  END IF;
END $d3_162$;
DO $d3_163$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results') AND k.conname = 'email_finder_results_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_finder_results" DROP CONSTRAINT "email_finder_results_contact_id_fkey"$q0$;
  END IF;
END $d3_163$;
DO $d3_164$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications') AND k.conname = 'email_verifications_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."email_verifications" DROP CONSTRAINT "email_verifications_contact_id_fkey"$q0$;
  END IF;
END $d3_164$;
DO $d3_165$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_relationships') AND k.conname = 'entity_relationships_created_by_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."entity_relationships" DROP CONSTRAINT "entity_relationships_created_by_fkey"$q0$;
  END IF;
END $d3_165$;
DO $d3_166$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'error_logs') AND k.conname = 'error_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."error_logs" DROP CONSTRAINT "error_logs_user_id_fkey"$q0$;
  END IF;
END $d3_166$;
DO $d3_167$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals') AND k.conname = 'follow_up_approvals_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."follow_up_approvals" DROP CONSTRAINT "follow_up_approvals_user_id_fkey"$q0$;
  END IF;
END $d3_167$;
DO $d3_168$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND k.conname = 'follow_up_approvals_v2_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."follow_up_approvals_v2" DROP CONSTRAINT "follow_up_approvals_v2_user_id_fkey"$q0$;
  END IF;
END $d3_168$;
DO $d3_169$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_categories_history') AND k.conname = 'forecast_categories_history_deal_forecast_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."forecast_categories_history" DROP CONSTRAINT "forecast_categories_history_deal_forecast_id_fkey"$q0$;
  END IF;
END $d3_169$;
DO $d3_170$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_snapshots') AND k.conname = 'forecast_snapshots_period_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."forecast_snapshots" DROP CONSTRAINT "forecast_snapshots_period_id_fkey"$q0$;
  END IF;
END $d3_170$;
DO $d3_171$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions') AND k.conname = 'form_submissions_form_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."form_submissions" DROP CONSTRAINT "form_submissions_form_id_fkey"$q0$;
  END IF;
END $d3_171$;
DO $d3_172$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'geo_allowed_countries') AND k.conname = 'geo_allowed_countries_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."geo_allowed_countries" DROP CONSTRAINT "geo_allowed_countries_user_id_fkey"$q0$;
  END IF;
END $d3_172$;
DO $d3_173$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND k.conname = 'handoff_requests_from_member_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."handoff_requests" DROP CONSTRAINT "handoff_requests_from_member_id_fkey"$q0$;
  END IF;
END $d3_173$;
DO $d3_174$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND k.conname = 'handoff_requests_to_member_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."handoff_requests" DROP CONSTRAINT "handoff_requests_to_member_id_fkey"$q0$;
  END IF;
END $d3_174$;
DO $d3_175$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq') AND k.conname = 'incoming_webhook_dlq_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."incoming_webhook_dlq" DROP CONSTRAINT "incoming_webhook_dlq_webhook_id_fkey"$q0$;
  END IF;
END $d3_175$;
DO $d3_176$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_logs') AND k.conname = 'incoming_webhook_logs_webhook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."incoming_webhook_logs" DROP CONSTRAINT "incoming_webhook_logs_webhook_id_fkey"$q0$;
  END IF;
END $d3_176$;
DO $d3_177$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND k.conname = 'insights_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."insights" DROP CONSTRAINT "insights_user_id_fkey"$q0$;
  END IF;
END $d3_177$;
DO $d3_178$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND k.conname = 'intent_signals_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."intent_signals" DROP CONSTRAINT "intent_signals_company_id_fkey"$q0$;
  END IF;
END $d3_178$;
DO $d3_179$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND k.conname = 'intent_signals_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."intent_signals" DROP CONSTRAINT "intent_signals_contact_id_fkey"$q0$;
  END IF;
END $d3_179$;
DO $d3_180$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_company_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_company_id_fkey"$q0$;
  END IF;
END $d3_180$;
DO $d3_181$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_contact_id_fkey"$q0$;
  END IF;
END $d3_181$;
DO $d3_182$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_last_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_last_interaction_id_fkey"$q0$;
  END IF;
END $d3_182$;
DO $d3_183$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND k.conname = 'interaction_summaries_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interaction_summaries" DROP CONSTRAINT "interaction_summaries_user_id_fkey"$q0$;
  END IF;
END $d3_183$;
DO $d3_184$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND k.conname = 'interactions_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP CONSTRAINT "interactions_user_id_fkey"$q0$;
  END IF;
END $d3_184$;
DO $d3_185$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_added_by_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_added_by_fkey"$q0$;
  END IF;
END $d3_185$;
DO $d3_186$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_ip_address_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_ip_address_key"$q0$;
  END IF;
END $d3_186$;
DO $d3_187$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND k.conname = 'ip_whitelist_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP CONSTRAINT "ip_whitelist_user_id_fkey"$q0$;
  END IF;
END $d3_187$;
DO $d3_188$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'knowledge_base_articles') AND k.conname = 'knowledge_base_articles_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."knowledge_base_articles" DROP CONSTRAINT "knowledge_base_articles_user_id_fkey"$q0$;
  END IF;
END $d3_188$;
DO $d3_189$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'landing_page_submissions') AND k.conname = 'landing_page_submissions_landing_page_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."landing_page_submissions" DROP CONSTRAINT "landing_page_submissions_landing_page_id_fkey"$q0$;
  END IF;
END $d3_189$;
DO $d3_190$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND k.conname = 'lead_assignments_assigned_to_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_assignments" DROP CONSTRAINT "lead_assignments_assigned_to_fkey"$q0$;
  END IF;
END $d3_190$;
DO $d3_191$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND k.conname = 'lead_scores_sale_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP CONSTRAINT "lead_scores_sale_id_fkey"$q0$;
  END IF;
END $d3_191$;
DO $d3_192$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND k.conname = 'lead_scores_sale_id_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP CONSTRAINT "lead_scores_sale_id_key"$q0$;
  END IF;
END $d3_192$;
DO $d3_193$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_attempts') AND k.conname = 'login_attempts_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."login_attempts" DROP CONSTRAINT "login_attempts_user_id_fkey"$q0$;
  END IF;
END $d3_193$;
DO $d3_194$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_campaign_stats') AND k.conname = 'marketing_campaign_stats_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."marketing_campaign_stats" DROP CONSTRAINT "marketing_campaign_stats_user_id_fkey"$q0$;
  END IF;
END $d3_194$;
DO $d3_195$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_roi_data') AND k.conname = 'marketing_roi_data_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."marketing_roi_data" DROP CONSTRAINT "marketing_roi_data_user_id_fkey"$q0$;
  END IF;
END $d3_195$;
DO $d3_196$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mcp_tool_calls') AND k.conname = 'mcp_tool_calls_connection_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."mcp_tool_calls" DROP CONSTRAINT "mcp_tool_calls_connection_id_fkey"$q0$;
  END IF;
END $d3_196$;
DO $d3_197$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'meeting_summaries') AND k.conname = 'meeting_summaries_interaction_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."meeting_summaries" DROP CONSTRAINT "meeting_summaries_interaction_id_fkey"$q0$;
  END IF;
END $d3_197$;
DO $d3_198$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'metaprogram_analysis') AND k.conname = 'metaprogram_analysis_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."metaprogram_analysis" DROP CONSTRAINT "metaprogram_analysis_user_id_fkey"$q0$;
  END IF;
END $d3_198$;
DO $d3_199$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mql_classifications') AND k.conname = 'mql_classifications_criteria_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."mql_classifications" DROP CONSTRAINT "mql_classifications_criteria_id_fkey"$q0$;
  END IF;
END $d3_199$;
DO $d3_200$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_preferences') AND k.conname = 'notification_preferences_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."notification_preferences" DROP CONSTRAINT "notification_preferences_user_id_fkey"$q0$;
  END IF;
END $d3_200$;
DO $d3_201$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_contact_id_fkey"$q0$;
  END IF;
END $d3_201$;
DO $d3_202$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_user_id_fkey"$q0$;
  END IF;
END $d3_202$;
DO $d3_203$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND k.conname = 'nurturing_enrollments_workflow_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_enrollments" DROP CONSTRAINT "nurturing_enrollments_workflow_id_fkey"$q0$;
  END IF;
END $d3_203$;
DO $d3_204$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_executions') AND k.conname = 'nurturing_executions_workflow_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_executions" DROP CONSTRAINT "nurturing_executions_workflow_id_fkey"$q0$;
  END IF;
END $d3_204$;
DO $d3_205$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_workflows') AND k.conname = 'nurturing_workflows_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."nurturing_workflows" DROP CONSTRAINT "nurturing_workflows_user_id_fkey"$q0$;
  END IF;
END $d3_205$;
DO $d3_206$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND k.conname = 'password_reset_requests_token_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP CONSTRAINT "password_reset_requests_token_key"$q0$;
  END IF;
END $d3_206$;
DO $d3_207$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND k.conname = 'password_reset_requests_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP CONSTRAINT "password_reset_requests_user_id_fkey"$q0$;
  END IF;
END $d3_207$;
DO $d3_208$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'people_intelligence_events') AND k.conname = 'people_intelligence_events_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."people_intelligence_events" DROP CONSTRAINT "people_intelligence_events_contact_id_fkey"$q0$;
  END IF;
END $d3_208$;
DO $d3_209$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations') AND k.conname = 'phone_validations_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."phone_validations" DROP CONSTRAINT "phone_validations_contact_id_fkey"$q0$;
  END IF;
END $d3_209$;
DO $d3_210$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND k.conname = 'pipelines_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP CONSTRAINT "pipelines_user_id_fkey"$q0$;
  END IF;
END $d3_210$;
DO $d3_211$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND k.conname = 'playbook_usage_log_battle_card_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_usage_log" DROP CONSTRAINT "playbook_usage_log_battle_card_id_fkey"$q0$;
  END IF;
END $d3_211$;
DO $d3_212$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND k.conname = 'playbook_usage_log_playbook_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_usage_log" DROP CONSTRAINT "playbook_usage_log_playbook_id_fkey"$q0$;
  END IF;
END $d3_212$;
DO $d3_213$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'profiles') AND k.conname = 'profiles_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."profiles" DROP CONSTRAINT "profiles_id_fkey"$q0$;
  END IF;
END $d3_213$;
DO $d3_214$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'push_subscriptions') AND k.conname = 'push_subscriptions_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."push_subscriptions" DROP CONSTRAINT "push_subscriptions_user_id_fkey"$q0$;
  END IF;
END $d3_214$;
DO $d3_215$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND k.conname = 'sales_goals_salesperson_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP CONSTRAINT "sales_goals_salesperson_id_fkey"$q0$;
  END IF;
END $d3_215$;
DO $d3_216$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND k.conname = 'sales_goals_salesperson_id_month_key') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP CONSTRAINT "sales_goals_salesperson_id_month_key"$q0$;
  END IF;
END $d3_216$;
DO $d3_217$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND k.conname = 'sales_team_members_manager_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_team_members" DROP CONSTRAINT "sales_team_members_manager_id_fkey"$q0$;
  END IF;
END $d3_217$;
DO $d3_218$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND k.conname = 'sales_team_members_profile_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_team_members" DROP CONSTRAINT "sales_team_members_profile_user_id_fkey"$q0$;
  END IF;
END $d3_218$;
DO $d3_219$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history') AND k.conname = 'score_history_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."score_history" DROP CONSTRAINT "score_history_contact_id_fkey"$q0$;
  END IF;
END $d3_219$;
DO $d3_220$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sentiment_annotations') AND k.conname = 'sentiment_annotations_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sentiment_annotations" DROP CONSTRAINT "sentiment_annotations_contact_id_fkey"$q0$;
  END IF;
END $d3_220$;
DO $d3_221$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND k.conname = 'sequence_enrollments_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP CONSTRAINT "sequence_enrollments_contact_id_fkey"$q0$;
  END IF;
END $d3_221$;
DO $d3_222$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND k.conname = 'sequence_enrollments_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP CONSTRAINT "sequence_enrollments_user_id_fkey"$q0$;
  END IF;
END $d3_222$;
DO $d3_223$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_behavior_analysis') AND k.conname = 'uq_social_behavior_analysis_contact_id') THEN
    EXECUTE $q0$ALTER TABLE "public"."social_behavior_analysis" DROP CONSTRAINT "uq_social_behavior_analysis_contact_id"$q0$;
  END IF;
END $d3_223$;
DO $d3_224$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND k.conname = 'visit_checkins_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."visit_checkins" DROP CONSTRAINT "visit_checkins_contact_id_fkey"$q0$;
  END IF;
END $d3_224$;
DO $d3_225$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND k.conname = 'visit_checkins_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."visit_checkins" DROP CONSTRAINT "visit_checkins_user_id_fkey"$q0$;
  END IF;
END $d3_225$;
DO $d3_226$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND k.conname = 'webauthn_credentials_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_credentials" DROP CONSTRAINT "webauthn_credentials_user_id_fkey"$q0$;
  END IF;
END $d3_226$;
DO $d3_227$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND k.conname = 'whatsapp_ingestion_logs_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_ingestion_logs" DROP CONSTRAINT "whatsapp_ingestion_logs_contact_id_fkey"$q0$;
  END IF;
END $d3_227$;
DO $d3_228$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND k.conname = 'whatsapp_ingestion_logs_user_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_ingestion_logs" DROP CONSTRAINT "whatsapp_ingestion_logs_user_id_fkey"$q0$;
  END IF;
END $d3_228$;
DO $d3_229$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND k.conname = 'uq_whatsapp_messages_message_id') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_messages" DROP CONSTRAINT "uq_whatsapp_messages_message_id"$q0$;
  END IF;
END $d3_229$;
DO $d3_230$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages_index') AND k.conname = 'whatsapp_messages_index_contact_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_messages_index" DROP CONSTRAINT "whatsapp_messages_index_contact_id_fkey"$q0$;
  END IF;
END $d3_230$;
DO $d3_231$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_transcriptions') AND k.conname = 'whatsapp_transcriptions_whatsapp_message_id_fkey') THEN
    EXECUTE $q0$ALTER TABLE "public"."whatsapp_transcriptions" DROP CONSTRAINT "whatsapp_transcriptions_whatsapp_message_id_fkey"$q0$;
  END IF;
END $d3_231$;
DO $d3_232$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'criado_em' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "criado_em"$q0$;
  END IF;
END $d3_232$;
DO $d3_233$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'regiao' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "regiao"$q0$;
  END IF;
END $d3_233$;
DO $d3_234$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums') AND a.attname = 'uf' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."_stg_pac_nums" DROP COLUMN "uf"$q0$;
  END IF;
END $d3_234$;
DO $d3_235$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = '_deprecated_cnae_principal' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "_deprecated_cnae_principal"$q0$;
  END IF;
END $d3_235$;
DO $d3_236$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = '_deprecated_cnae_principal_desc' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "_deprecated_cnae_principal_desc"$q0$;
  END IF;
END $d3_236$;
DO $d3_237$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'address' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "address"$q0$;
  END IF;
END $d3_237$;
DO $d3_238$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'city' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "city"$q0$;
  END IF;
END $d3_238$;
DO $d3_239$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'email' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "email"$q0$;
  END IF;
END $d3_239$;
DO $d3_240$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'external_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "external_id"$q0$;
  END IF;
END $d3_240$;
DO $d3_241$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'facebook' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "facebook"$q0$;
  END IF;
END $d3_241$;
DO $d3_242$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'instagram' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "instagram"$q0$;
  END IF;
END $d3_242$;
DO $d3_243$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'lat' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "lat"$q0$;
  END IF;
END $d3_243$;
DO $d3_244$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'linkedin' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "linkedin"$q0$;
  END IF;
END $d3_244$;
DO $d3_245$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'lng' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "lng"$q0$;
  END IF;
END $d3_245$;
DO $d3_246$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "name"$q0$;
  END IF;
END $d3_246$;
DO $d3_247$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'phone' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "phone"$q0$;
  END IF;
END $d3_247$;
DO $d3_248$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'state' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "state"$q0$;
  END IF;
END $d3_248$;
DO $d3_249$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'strategic_roadmap' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "strategic_roadmap"$q0$;
  END IF;
END $d3_249$;
DO $d3_250$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'tiktok' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "tiktok"$q0$;
  END IF;
END $d3_250$;
DO $d3_251$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'twitter' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "twitter"$q0$;
  END IF;
END $d3_251$;
DO $d3_252$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND a.attname = 'youtube' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."companies" DROP COLUMN "youtube"$q0$;
  END IF;
END $d3_252$;
DO $d3_253$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'active' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "active"$q0$;
  END IF;
END $d3_253$;
DO $d3_254$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'notes' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "notes"$q0$;
  END IF;
END $d3_254$;
DO $d3_255$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'typical_price_range' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "typical_price_range"$q0$;
  END IF;
END $d3_255$;
DO $d3_256$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'user_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "user_id"$q0$;
  END IF;
END $d3_256$;
DO $d3_257$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND a.attname = 'win_rate_against' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."competitors" DROP COLUMN "win_rate_against"$q0$;
  END IF;
END $d3_257$;
DO $d3_258$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'external_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "external_id"$q0$;
  END IF;
END $d3_258$;
DO $d3_259$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'future_needs_forecast' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "future_needs_forecast"$q0$;
  END IF;
END $d3_259$;
DO $d3_260$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'interactions_count' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "interactions_count"$q0$;
  END IF;
END $d3_260$;
DO $d3_261$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'predictive_roadmap' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "predictive_roadmap"$q0$;
  END IF;
END $d3_261$;
DO $d3_262$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND a.attname = 'rapport_metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."contacts" DROP COLUMN "rapport_metadata"$q0$;
  END IF;
END $d3_262$;
DO $d3_263$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'expected_closing_date' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "expected_closing_date"$q0$;
  END IF;
END $d3_263$;
DO $d3_264$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'loss_reason' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "loss_reason"$q0$;
  END IF;
END $d3_264$;
DO $d3_265$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'notes' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "notes"$q0$;
  END IF;
END $d3_265$;
DO $d3_266$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'pipeline_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "pipeline_id"$q0$;
  END IF;
END $d3_266$;
DO $d3_267$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'priority' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "priority"$q0$;
  END IF;
END $d3_267$;
DO $d3_268$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'probability' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "probability"$q0$;
  END IF;
END $d3_268$;
DO $d3_269$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'stage_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "stage_id"$q0$;
  END IF;
END $d3_269$;
DO $d3_270$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'tags' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "tags"$q0$;
  END IF;
END $d3_270$;
DO $d3_271$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'title' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "title"$q0$;
  END IF;
END $d3_271$;
DO $d3_272$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND a.attname = 'value' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."deals" DROP COLUMN "value"$q0$;
  END IF;
END $d3_272$;
DO $d3_273$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND a.attname = 'investment' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP COLUMN "investment"$q0$;
  END IF;
END $d3_273$;
DO $d3_274$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND a.attname = 'revenue' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."email_campaigns" DROP COLUMN "revenue"$q0$;
  END IF;
END $d3_274$;
DO $d3_275$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND a.attname = 'nlp_analysis' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP COLUMN "nlp_analysis"$q0$;
  END IF;
END $d3_275$;
DO $d3_276$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND a.attname = 'transcription_metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."interactions" DROP COLUMN "transcription_metadata"$q0$;
  END IF;
END $d3_276$;
DO $d3_277$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND a.attname = 'added_by' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP COLUMN "added_by"$q0$;
  END IF;
END $d3_277$;
DO $d3_278$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND a.attname = 'description' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."ip_whitelist" DROP COLUMN "description"$q0$;
  END IF;
END $d3_278$;
DO $d3_279$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_history') AND a.attname = 'breakdown' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_score_history" DROP COLUMN "breakdown"$q0$;
  END IF;
END $d3_279$;
DO $d3_280$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'computed_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "computed_at"$q0$;
  END IF;
END $d3_280$;
DO $d3_281$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'decay_applied_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "decay_applied_at"$q0$;
  END IF;
END $d3_281$;
DO $d3_282$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'sale_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "sale_id"$q0$;
  END IF;
END $d3_282$;
DO $d3_283$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND a.attname = 'score' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_scores" DROP COLUMN "score"$q0$;
  END IF;
END $d3_283$;
DO $d3_284$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND a.attname = 'metadata' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."notifications" DROP COLUMN "metadata"$q0$;
  END IF;
END $d3_284$;
DO $d3_285$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND a.attname = 'read' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."notifications" DROP COLUMN "read"$q0$;
  END IF;
END $d3_285$;
DO $d3_286$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND a.attname = 'completed_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP COLUMN "completed_at"$q0$;
  END IF;
END $d3_286$;
DO $d3_287$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND a.attname = 'token' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."password_reset_requests" DROP COLUMN "token"$q0$;
  END IF;
END $d3_287$;
DO $d3_288$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "name"$q0$;
  END IF;
END $d3_288$;
DO $d3_289$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'order_index' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "order_index"$q0$;
  END IF;
END $d3_289$;
DO $d3_290$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND a.attname = 'probability' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipeline_stages" DROP COLUMN "probability"$q0$;
  END IF;
END $d3_290$;
DO $d3_291$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'description' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "description"$q0$;
  END IF;
END $d3_291$;
DO $d3_292$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "name"$q0$;
  END IF;
END $d3_292$;
DO $d3_293$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND a.attname = 'user_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."pipelines" DROP COLUMN "user_id"$q0$;
  END IF;
END $d3_293$;
DO $d3_294$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'price' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "price"$q0$;
  END IF;
END $d3_294$;
DO $d3_295$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'rating' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "rating"$q0$;
  END IF;
END $d3_295$;
DO $d3_296$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'sales_count' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "sales_count"$q0$;
  END IF;
END $d3_296$;
DO $d3_297$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'products') AND a.attname = 'status' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."products" DROP COLUMN "status"$q0$;
  END IF;
END $d3_297$;
DO $d3_298$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'goal_amount' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "goal_amount"$q0$;
  END IF;
END $d3_298$;
DO $d3_299$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'month' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "month"$q0$;
  END IF;
END $d3_299$;
DO $d3_300$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND a.attname = 'salesperson_id' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_goals" DROP COLUMN "salesperson_id"$q0$;
  END IF;
END $d3_300$;
DO $d3_301$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND a.attname = 'last_event_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP COLUMN "last_event_at"$q0$;
  END IF;
END $d3_301$;
DO $d3_302$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND a.attname = 'last_step_sent_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."sequence_enrollments" DROP COLUMN "last_step_sent_at"$q0$;
  END IF;
END $d3_302$;
DO $d3_303$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_roles') AND a.attname = 'updated_at' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."user_roles" DROP COLUMN "updated_at"$q0$;
  END IF;
END $d3_303$;
DO $d3_304$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND a.attname = 'device_name' AND a.attnum > 0 AND NOT a.attisdropped) THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_credentials" DROP COLUMN "device_name"$q0$;
  END IF;
END $d3_304$;
DO $d3_305$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_denied_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."access_denied_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."access_denied_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_305$;
DO $d3_306$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'active_power_ups' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."active_power_ups"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."active_power_ups" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_306$;
DO $d3_307$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'active_sessions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."active_sessions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."active_sessions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_307$;
DO $d3_308$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'available_spins' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."available_spins"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."available_spins" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_308$;
DO $d3_309$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'battle_participants' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."battle_participants"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."battle_participants" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_309$;
DO $d3_310$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'bitrix24_sync_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."bitrix24_sync_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."bitrix24_sync_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_310$;
DO $d3_311$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'blocked_ips' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."blocked_ips"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."blocked_ips" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_311$;
DO $d3_312$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadence_steps' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadence_steps"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadence_steps" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_312$;
DO $d3_313$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadence_tasks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadence_tasks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadence_tasks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_313$;
DO $d3_314$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cadences' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."cadences"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."cadences" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_314$;
DO $d3_315$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'challenge_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."challenge_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."challenge_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_315$;
DO $d3_316$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'chat_conversations' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."chat_conversations"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."chat_conversations" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_316$;
DO $d3_317$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'chat_messages' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."chat_messages"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."chat_messages" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_317$;
DO $d3_318$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'circuit_breaker_events' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."circuit_breaker_events"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."circuit_breaker_events" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_318$;
DO $d3_319$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_portfolio' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."client_portfolio"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."client_portfolio" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_319$;
DO $d3_320$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'collectible_badges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."collectible_badges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."collectible_badges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_320$;
DO $d3_321$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitive_chat_messages' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."competitive_chat_messages"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."competitive_chat_messages" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_321$;
DO $d3_322$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitive_seasons' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."competitive_seasons"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."competitive_seasons" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_322$;
DO $d3_323$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_challenge_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_challenge_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_challenge_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_323$;
DO $d3_324$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_metrics' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_metrics"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_metrics" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_324$;
DO $d3_325$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'daily_streak_achievements' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."daily_streak_achievements"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."daily_streak_achievements" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_325$;
DO $d3_326$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'demand_forecasts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."demand_forecasts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."demand_forecasts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_326$;
DO $d3_327$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'digital_signatures' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."digital_signatures"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."digital_signatures" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_327$;
DO $d3_328$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signers' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."document_signers"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."document_signers" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_328$;
DO $d3_329$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_tracking_events' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."email_tracking_events"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."email_tracking_events" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_329$;
DO $d3_330$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_versions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."entity_versions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."entity_versions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_330$;
DO $d3_331$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'feed_comments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."feed_comments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."feed_comments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_331$;
DO $d3_332$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'feed_reactions' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."feed_reactions"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."feed_reactions" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_332$;
DO $d3_333$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'icp_data' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."icp_data"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."icp_data" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_333$;
DO $d3_334$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'inventory_levels' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."inventory_levels"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."inventory_levels" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_334$;
DO $d3_335$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'known_devices' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."known_devices"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."known_devices" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_335$;
DO $d3_336$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'kudos' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."kudos"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."kudos" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_336$;
DO $d3_337$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_routing_log' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."lead_routing_log"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."lead_routing_log" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_337$;
DO $d3_338$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_alerts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."login_alerts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."login_alerts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_338$;
DO $d3_339$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mfa_verification_attempts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."mfa_verification_attempts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."mfa_verification_attempts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_339$;
DO $d3_340$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'objections_library' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."objections_library"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."objections_library" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_340$;
DO $d3_341$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'performance_bets' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."performance_bets"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."performance_bets" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_341$;
DO $d3_342$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_items' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbook_items"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_items" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_342$;
DO $d3_343$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_progress' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbook_progress"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbook_progress" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_343$;
DO $d3_344$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbooks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."playbooks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."playbooks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_344$;
DO $d3_345$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'price_alerts' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."price_alerts"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."price_alerts" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_345$;
DO $d3_346$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'price_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."price_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."price_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_346$;
DO $d3_347$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'prize_wheel_spins' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."prize_wheel_spins"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."prize_wheel_spins" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_347$;
DO $d3_348$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'progressive_goals' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."progressive_goals"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."progressive_goals" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_348$;
DO $d3_349$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'prospect_cadences' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."prospect_cadences"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."prospect_cadences" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_349$;
DO $d3_350$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'quote_sync_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."quote_sync_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."quote_sync_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_350$;
DO $d3_351$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'quotes' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."quotes"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."quotes" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_351$;
DO $d3_352$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rank_change_notifications' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rank_change_notifications"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rank_change_notifications" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_352$;
DO $d3_353$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rate_limit_logs' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rate_limit_logs"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rate_limit_logs" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_353$;
DO $d3_354$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rate_limit_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."rate_limit_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."rate_limit_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_354$;
DO $d3_355$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'reauthentication_requests' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."reauthentication_requests"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."reauthentication_requests" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_355$;
DO $d3_356$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_battles' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_battles"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_battles" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_356$;
DO $d3_357$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_streaks' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_streaks"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_streaks" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_357$;
DO $d3_358$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_territories' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sales_territories"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sales_territories" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_358$;
DO $d3_359$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'salesperson_badges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."salesperson_badges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."salesperson_badges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_359$;
DO $d3_360$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'salesperson_leagues' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."salesperson_leagues"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."salesperson_leagues" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_360$;
DO $d3_361$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'saved_filters' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."saved_filters"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."saved_filters" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_361$;
DO $d3_362$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'security_alert_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."security_alert_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."security_alert_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_362$;
DO $d3_363$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'security_alert_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."security_alert_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."security_alert_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_363$;
DO $d3_364$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_verification_codes' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."sms_verification_codes"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."sms_verification_codes" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_364$;
DO $d3_365$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stock_movements' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."stock_movements"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."stock_movements" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_365$;
DO $d3_366$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_order_items' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_order_items"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_order_items" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_366$;
DO $d3_367$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_orders' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_orders"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_orders" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_367$;
DO $d3_368$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_products' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_products"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_products" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_368$;
DO $d3_369$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_risk_assessments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."supplier_risk_assessments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."supplier_risk_assessments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_369$;
DO $d3_370$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'team_closers' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."team_closers"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."team_closers" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_370$;
DO $d3_371$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'teams' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."teams"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."teams" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_371$;
DO $d3_372$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'territory_history' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."territory_history"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."territory_history" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_372$;
DO $d3_373$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournament_matches' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournament_matches"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournament_matches" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_373$;
DO $d3_374$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournament_participants' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournament_participants"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournament_participants" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_374$;
DO $d3_375$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tournaments' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."tournaments"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."tournaments" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_375$;
DO $d3_376$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_mfa_settings' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."user_mfa_settings"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."user_mfa_settings" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_376$;
DO $d3_377$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'victory_feed' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."victory_feed"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."victory_feed" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_377$;
DO $d3_378$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_challenges' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."webauthn_challenges"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."webauthn_challenges" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_378$;
DO $d3_379$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'weekly_matchups' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."weekly_matchups"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."weekly_matchups" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_379$;
DO $d3_380$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'workflow_rules' AND c.relkind IN ('r','p')) AND to_regclass('_dormant."workflow_rules"') IS NULL THEN
    EXECUTE $q0$ALTER TABLE "public"."workflow_rules" SET SCHEMA _dormant$q0$;
  END IF;
END $d3_380$;
DO $d3_381$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_account_plans_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_account_plans') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_account_plans_account_id"$q0$;
  END IF;
END $d3_381$;
DO $d3_382$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_accounts_parent_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_accounts_parent_account_id"$q0$;
  END IF;
END $d3_382$;
DO $d3_383$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_buying_committee_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_buying_committee_account_id"$q0$;
  END IF;
END $d3_383$;
DO $d3_384$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_abm_whitespace_opportunities_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_whitespace_opportunities') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_abm_whitespace_opportunities_account_id"$q0$;
  END IF;
END $d3_384$;
DO $d3_385$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_access_blocked_log_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'access_blocked_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_access_blocked_log_user_id"$q0$;
  END IF;
END $d3_385$;
DO $d3_386$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_achievements_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'achievements') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_achievements_salesperson_id"$q0$;
  END IF;
END $d3_386$;
DO $d3_387$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_chat_messages_thread_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_chat_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_chat_messages_thread_id"$q0$;
  END IF;
END $d3_387$;
DO $d3_388$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_audit_logs_contact_id"$q0$;
  END IF;
END $d3_388$;
DO $d3_389$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_audit_logs_user_id"$q0$;
  END IF;
END $d3_389$;
DO $d3_390$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_recommendation_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_recommendation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_recommendation_logs_user_id"$q0$;
  END IF;
END $d3_390$;
DO $d3_391$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ai_tone_preferences_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ai_tone_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ai_tone_preferences_company_id"$q0$;
  END IF;
END $d3_391$;
DO $d3_392$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_applied_objection_responses_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'applied_objection_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_applied_objection_responses_user_id"$q0$;
  END IF;
END $d3_392$;
DO $d3_393$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_automation_logs_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_automation_logs_rule_id"$q0$;
  END IF;
END $d3_393$;
DO $d3_394$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_brain_dominance_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'brain_dominance_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_brain_dominance_analysis_contact_id"$q0$;
  END IF;
END $d3_394$;
DO $d3_395$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_company_id"$q0$;
  END IF;
END $d3_395$;
DO $d3_396$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_contact_id"$q0$;
  END IF;
END $d3_396$;
DO $d3_397$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_call_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'call_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_call_logs_user_id"$q0$;
  END IF;
END $d3_397$;
DO $d3_398$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_campaign_recipients_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'campaign_recipients') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_campaign_recipients_contact_id"$q0$;
  END IF;
END $d3_398$;
DO $d3_399$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_canned_responses_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'canned_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_canned_responses_user_id"$q0$;
  END IF;
END $d3_399$;
DO $d3_400$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_evaluations_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_evaluations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_evaluations_carrier_id"$q0$;
  END IF;
END $d3_400$;
DO $d3_401$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_homologations_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_homologations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_homologations_carrier_id"$q0$;
  END IF;
END $d3_401$;
DO $d3_402$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_score_history_carrier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_score_history_carrier_id"$q0$;
  END IF;
END $d3_402$;
DO $d3_403$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_carrier_scores_segment_code' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_carrier_scores_segment_code"$q0$;
  END IF;
END $d3_403$;
DO $d3_404$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_churn_risk_scores_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_churn_risk_scores_contact_id"$q0$;
  END IF;
END $d3_404$;
DO $d3_405$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_city_whitelist_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'city_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_city_whitelist_user_id"$q0$;
  END IF;
END $d3_405$;
DO $d3_406$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_client_values_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_client_values_contact_id"$q0$;
  END IF;
END $d3_406$;
DO $d3_407$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cognitive_bias_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cognitive_bias_history_contact_id"$q0$;
  END IF;
END $d3_407$;
DO $d3_408$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cognitive_bias_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cognitive_bias_history_interaction_id"$q0$;
  END IF;
END $d3_408$;
DO $d3_409$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_communication_preferences_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_communication_preferences_contact_id"$q0$;
  END IF;
END $d3_409$;
DO $d3_410$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_companies_name_trgm' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_companies_name_trgm"$q0$;
  END IF;
END $d3_410$;
DO $d3_411$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_companies_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_companies_user_id"$q0$;
  END IF;
END $d3_411$;
DO $d3_412$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_company_addresses_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_company_addresses_company_id"$q0$;
  END IF;
END $d3_412$;
DO $d3_413$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_company_cnaes_cnae_codigo' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_cnaes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_company_cnaes_cnae_codigo"$q0$;
  END IF;
END $d3_413$;
DO $d3_414$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_compatibility_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_compatibility_alerts_contact_id"$q0$;
  END IF;
END $d3_414$;
DO $d3_415$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'competitors_user_id_name_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'competitors') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."competitors_user_id_name_key"$q0$;
  END IF;
END $d3_415$;
DO $d3_416$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_anomalies_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_anomalies_connection_id"$q0$;
  END IF;
END $d3_416$;
DO $d3_417$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_anomalies_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_anomalies') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_anomalies_webhook_id"$q0$;
  END IF;
END $d3_417$;
DO $d3_418$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_connection_test_logs_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'connection_test_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_connection_test_logs_connection_id"$q0$;
  END IF;
END $d3_418$;
DO $d3_419$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profile_versions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profile_versions_contact_id"$q0$;
  END IF;
END $d3_419$;
DO $d3_420$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profile_versions_profile_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profile_versions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profile_versions_profile_id"$q0$;
  END IF;
END $d3_420$;
DO $d3_421$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_analytical_profiles_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_analytical_profiles') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_analytical_profiles_user_id"$q0$;
  END IF;
END $d3_421$;
DO $d3_422$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_automation_settings_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_automation_settings') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_automation_settings_user_id"$q0$;
  END IF;
END $d3_422$;
DO $d3_423$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_behavior_approver_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_behavior_approver_id"$q0$;
  END IF;
END $d3_423$;
DO $d3_424$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_cadence_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_cadence_contact_id"$q0$;
  END IF;
END $d3_424$;
DO $d3_425$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_decision_making_approver_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_decision_making') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_decision_making_approver_id"$q0$;
  END IF;
END $d3_425$;
DO $d3_426$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_family_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_family_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_family_history_contact_id"$q0$;
  END IF;
END $d3_426$;
DO $d3_427$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_next_actions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_next_actions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_next_actions_contact_id"$q0$;
  END IF;
END $d3_427$;
DO $d3_428$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_objection_scripts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_objection_scripts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_objection_scripts_contact_id"$q0$;
  END IF;
END $d3_428$;
DO $d3_429$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_preferences_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_preferences_contact_id"$q0$;
  END IF;
END $d3_429$;
DO $d3_430$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contact_time_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_time_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contact_time_analysis_contact_id"$q0$;
  END IF;
END $d3_430$;
DO $d3_431$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contacts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contacts_company_id"$q0$;
  END IF;
END $d3_431$;
DO $d3_432$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_contacts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_contacts_user_id"$q0$;
  END IF;
END $d3_432$;
DO $d3_433$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_conversation_analyses_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_conversation_analyses_contact_id"$q0$;
  END IF;
END $d3_433$;
DO $d3_434$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_conversation_analyses_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'conversation_analyses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_conversation_analyses_interaction_id"$q0$;
  END IF;
END $d3_434$;
DO $d3_435$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_alerts_contact_id"$q0$;
  END IF;
END $d3_435$;
DO $d3_436$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_alerts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_alerts_user_id"$q0$;
  END IF;
END $d3_436$;
DO $d3_437$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_logs_contact_id"$q0$;
  END IF;
END $d3_437$;
DO $d3_438$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_logs_user_id"$q0$;
  END IF;
END $d3_438$;
DO $d3_439$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_automation_reprocess_queue_log_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_automation_reprocess_queue') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_automation_reprocess_queue_log_id"$q0$;
  END IF;
END $d3_439$;
DO $d3_440$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_consent_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_consent_audit_logs_contact_id"$q0$;
  END IF;
END $d3_440$;
DO $d3_441$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_consent_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_consent_audit_logs_user_id"$q0$;
  END IF;
END $d3_441$;
DO $d3_442$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_metric_overrides_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_metric_overrides') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_metric_overrides_contact_id"$q0$;
  END IF;
END $d3_442$;
DO $d3_443$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_metric_overrides_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_metric_overrides') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_metric_overrides_user_id"$q0$;
  END IF;
END $d3_443$;
DO $d3_444$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_objection_intelligence_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_objection_intelligence') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_objection_intelligence_contact_id"$q0$;
  END IF;
END $d3_444$;
DO $d3_445$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_relationship_audit_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_relationship_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_relationship_audit_logs_contact_id"$q0$;
  END IF;
END $d3_445$;
DO $d3_446$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_crm_relationship_audit_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_relationship_audit_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_crm_relationship_audit_logs_user_id"$q0$;
  END IF;
END $d3_446$;
DO $d3_447$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_accounts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_accounts_company_id"$q0$;
  END IF;
END $d3_447$;
DO $d3_448$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_accounts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_accounts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_accounts_contact_id"$q0$;
  END IF;
END $d3_448$;
DO $d3_449$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_health_signals_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_health_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_health_signals_account_id"$q0$;
  END IF;
END $d3_449$;
DO $d3_450$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_nps_responses_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_nps_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_nps_responses_account_id"$q0$;
  END IF;
END $d3_450$;
DO $d3_451$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_nps_responses_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_nps_responses') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_nps_responses_contact_id"$q0$;
  END IF;
END $d3_451$;
DO $d3_452$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_qbrs_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_qbrs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_qbrs_account_id"$q0$;
  END IF;
END $d3_452$;
DO $d3_453$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_cs_renewals_account_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cs_renewals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_cs_renewals_account_id"$q0$;
  END IF;
END $d3_453$;
DO $d3_454$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_contact_id"$q0$;
  END IF;
END $d3_454$;
DO $d3_455$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_interaction_id"$q0$;
  END IF;
END $d3_455$;
DO $d3_456$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_ticket_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_ticket_id"$q0$;
  END IF;
END $d3_456$;
DO $d3_457$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_csat_surveys_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'csat_surveys') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_csat_surveys_user_id"$q0$;
  END IF;
END $d3_457$;
DO $d3_458$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_custom_field_values_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'custom_field_values') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_custom_field_values_user_id"$q0$;
  END IF;
END $d3_458$;
DO $d3_459$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_customers_sdr_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_customers_sdr_id"$q0$;
  END IF;
END $d3_459$;
DO $d3_460$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_customers_vendedor_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_customers_vendedor_id"$q0$;
  END IF;
END $d3_460$;
DO $d3_461$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_chat_history_deal_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_chat_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_chat_history_deal_id"$q0$;
  END IF;
END $d3_461$;
DO $d3_462$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_chat_history_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_chat_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_chat_history_salesperson_id"$q0$;
  END IF;
END $d3_462$;
DO $d3_463$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_forecasts_period_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_forecasts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_forecasts_period_id"$q0$;
  END IF;
END $d3_463$;
DO $d3_464$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_outcomes_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_outcomes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_outcomes_sale_id"$q0$;
  END IF;
END $d3_464$;
DO $d3_465$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_outcomes_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_outcomes') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_outcomes_salesperson_id"$q0$;
  END IF;
END $d3_465$;
DO $d3_466$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_activities_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_activities') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_activities_room_id"$q0$;
  END IF;
END $d3_466$;
DO $d3_467$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_comments_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_comments_room_id"$q0$;
  END IF;
END $d3_467$;
DO $d3_468$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_documents_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_documents_room_id"$q0$;
  END IF;
END $d3_468$;
DO $d3_469$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_milestones_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_milestones') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_milestones_room_id"$q0$;
  END IF;
END $d3_469$;
DO $d3_470$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_room_stakeholders_room_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_room_stakeholders_room_id"$q0$;
  END IF;
END $d3_470$;
DO $d3_471$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deal_stage_history_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_stage_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deal_stage_history_sale_id"$q0$;
  END IF;
END $d3_471$;
DO $d3_472$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_company_id"$q0$;
  END IF;
END $d3_472$;
DO $d3_473$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_pipeline_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_pipeline_id"$q0$;
  END IF;
END $d3_473$;
DO $d3_474$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_stage_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_stage_id"$q0$;
  END IF;
END $d3_474$;
DO $d3_475$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_deals_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_deals_user_id"$q0$;
  END IF;
END $d3_475$;
DO $d3_476$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_decision_criteria_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_decision_criteria_contact_id"$q0$;
  END IF;
END $d3_476$;
DO $d3_477$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_device_login_notifications_device_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_device_login_notifications_device_id"$q0$;
  END IF;
END $d3_477$;
DO $d3_478$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_device_login_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'device_login_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_device_login_notifications_user_id"$q0$;
  END IF;
END $d3_478$;
DO $d3_479$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_analysis_history_contact_id"$q0$;
  END IF;
END $d3_479$;
DO $d3_480$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_480$;
DO $d3_481$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_communication_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_communication_logs_contact_id"$q0$;
  END IF;
END $d3_481$;
DO $d3_482$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_disc_communication_logs_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_disc_communication_logs_interaction_id"$q0$;
  END IF;
END $d3_482$;
DO $d3_483$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_company_id"$q0$;
  END IF;
END $d3_483$;
DO $d3_484$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_contact_id"$q0$;
  END IF;
END $d3_484$;
DO $d3_485$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_signatures_template_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_signatures') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_signatures_template_id"$q0$;
  END IF;
END $d3_485$;
DO $d3_486$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_document_views_signature_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_document_views_signature_id"$q0$;
  END IF;
END $d3_486$;
DO $d3_487$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_campaigns_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_campaigns') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_campaigns_user_id"$q0$;
  END IF;
END $d3_487$;
DO $d3_488$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_finder_results_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_finder_results_contact_id"$q0$;
  END IF;
END $d3_488$;
DO $d3_489$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_email_verifications_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_email_verifications_contact_id"$q0$;
  END IF;
END $d3_489$;
DO $d3_490$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_anchors_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_anchors') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_anchors_contact_id"$q0$;
  END IF;
END $d3_490$;
DO $d3_491$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_states_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_states_history_contact_id"$q0$;
  END IF;
END $d3_491$;
DO $d3_492$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_emotional_states_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_emotional_states_history_interaction_id"$q0$;
  END IF;
END $d3_492$;
DO $d3_493$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_entity_relationships_created_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'entity_relationships') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_entity_relationships_created_by"$q0$;
  END IF;
END $d3_493$;
DO $d3_494$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_eq_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_eq_analysis_history_contact_id"$q0$;
  END IF;
END $d3_494$;
DO $d3_495$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_eq_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_eq_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_495$;
DO $d3_496$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_error_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'error_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_error_logs_user_id"$q0$;
  END IF;
END $d3_496$;
DO $d3_497$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_user_id"$q0$;
  END IF;
END $d3_497$;
DO $d3_498$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_v2_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_v2_contact_id"$q0$;
  END IF;
END $d3_498$;
DO $d3_499$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_follow_up_approvals_v2_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'follow_up_approvals_v2') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_follow_up_approvals_v2_user_id"$q0$;
  END IF;
END $d3_499$;
DO $d3_500$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_forecast_categories_history_deal_forecast_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'forecast_categories_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_forecast_categories_history_deal_forecast_id"$q0$;
  END IF;
END $d3_500$;
DO $d3_501$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_form_submissions_form_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_form_submissions_form_id"$q0$;
  END IF;
END $d3_501$;
DO $d3_502$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_geo_allowed_countries_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'geo_allowed_countries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_geo_allowed_countries_user_id"$q0$;
  END IF;
END $d3_502$;
DO $d3_503$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_handoff_requests_from_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_handoff_requests_from_member_id"$q0$;
  END IF;
END $d3_503$;
DO $d3_504$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_handoff_requests_to_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_handoff_requests_to_member_id"$q0$;
  END IF;
END $d3_504$;
DO $d3_505$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_health_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_health_alerts_contact_id"$q0$;
  END IF;
END $d3_505$;
DO $d3_506$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_hidden_objections_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_hidden_objections_contact_id"$q0$;
  END IF;
END $d3_506$;
DO $d3_507$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_hidden_objections_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_hidden_objections_interaction_id"$q0$;
  END IF;
END $d3_507$;
DO $d3_508$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_incoming_webhook_dlq_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_incoming_webhook_dlq_webhook_id"$q0$;
  END IF;
END $d3_508$;
DO $d3_509$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_incoming_webhook_logs_webhook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_incoming_webhook_logs_webhook_id"$q0$;
  END IF;
END $d3_509$;
DO $d3_510$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_insights_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_insights_contact_id"$q0$;
  END IF;
END $d3_510$;
DO $d3_511$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_insights_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_insights_user_id"$q0$;
  END IF;
END $d3_511$;
DO $d3_512$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_intent_signals_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_intent_signals_company_id"$q0$;
  END IF;
END $d3_512$;
DO $d3_513$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_intent_signals_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'intent_signals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_intent_signals_contact_id"$q0$;
  END IF;
END $d3_513$;
DO $d3_514$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_company_id"$q0$;
  END IF;
END $d3_514$;
DO $d3_515$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_contact_id"$q0$;
  END IF;
END $d3_515$;
DO $d3_516$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_last_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_last_interaction_id"$q0$;
  END IF;
END $d3_516$;
DO $d3_517$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interaction_summaries_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interaction_summaries') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interaction_summaries_user_id"$q0$;
  END IF;
END $d3_517$;
DO $d3_518$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_company_id"$q0$;
  END IF;
END $d3_518$;
DO $d3_519$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_contact_id"$q0$;
  END IF;
END $d3_519$;
DO $d3_520$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_interactions_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_interactions_user_id"$q0$;
  END IF;
END $d3_520$;
DO $d3_521$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ip_whitelist_added_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ip_whitelist_added_by"$q0$;
  END IF;
END $d3_521$;
DO $d3_522$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ip_whitelist_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ip_whitelist_user_id"$q0$;
  END IF;
END $d3_522$;
DO $d3_523$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'ip_whitelist_ip_address_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ip_whitelist') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."ip_whitelist_ip_address_key"$q0$;
  END IF;
END $d3_523$;
DO $d3_524$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_knowledge_base_articles_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'knowledge_base_articles') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_knowledge_base_articles_user_id"$q0$;
  END IF;
END $d3_524$;
DO $d3_525$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_landing_page_submissions_landing_page_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'landing_page_submissions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_landing_page_submissions_landing_page_id"$q0$;
  END IF;
END $d3_525$;
DO $d3_526$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_assigned_to' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_assigned_to"$q0$;
  END IF;
END $d3_526$;
DO $d3_527$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_previous_owner' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_previous_owner"$q0$;
  END IF;
END $d3_527$;
DO $d3_528$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_assignments_routing_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_assignments_routing_rule_id"$q0$;
  END IF;
END $d3_528$;
DO $d3_529$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_magnet_downloads_magnet_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_magnet_downloads') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_magnet_downloads_magnet_id"$q0$;
  END IF;
END $d3_529$;
DO $d3_530$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_magnets_form_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_magnets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_magnets_form_id"$q0$;
  END IF;
END $d3_530$;
DO $d3_531$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_routing_rules_fallback_rule_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_routing_rules') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_routing_rules_fallback_rule_id"$q0$;
  END IF;
END $d3_531$;
DO $d3_532$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_score_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_score_history_contact_id"$q0$;
  END IF;
END $d3_532$;
DO $d3_533$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_lead_score_threshold_log_automation_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_score_threshold_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_lead_score_threshold_log_automation_id"$q0$;
  END IF;
END $d3_533$;
DO $d3_534$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'lead_scores_sale_id_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'lead_scores') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."lead_scores_sale_id_key"$q0$;
  END IF;
END $d3_534$;
DO $d3_535$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_life_events_contact_id"$q0$;
  END IF;
END $d3_535$;
DO $d3_536$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_login_attempts_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'login_attempts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_login_attempts_user_id"$q0$;
  END IF;
END $d3_536$;
DO $d3_537$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_marketing_campaign_stats_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_campaign_stats') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_marketing_campaign_stats_user_id"$q0$;
  END IF;
END $d3_537$;
DO $d3_538$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_marketing_roi_data_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'marketing_roi_data') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_marketing_roi_data_user_id"$q0$;
  END IF;
END $d3_538$;
DO $d3_539$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_mcp_tool_calls_connection_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mcp_tool_calls') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_mcp_tool_calls_connection_id"$q0$;
  END IF;
END $d3_539$;
DO $d3_540$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_metaprogram_analysis_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'metaprogram_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_metaprogram_analysis_user_id"$q0$;
  END IF;
END $d3_540$;
DO $d3_541$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_mql_classifications_criteria_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'mql_classifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_mql_classifications_criteria_id"$q0$;
  END IF;
END $d3_541$;
DO $d3_542$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_behavioral_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_behavioral_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_behavioral_history_contact_id"$q0$;
  END IF;
END $d3_542$;
DO $d3_543$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_pnl_sessions_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_pnl_sessions_company_id"$q0$;
  END IF;
END $d3_543$;
DO $d3_544$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_neuro_pnl_sessions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_neuro_pnl_sessions_contact_id"$q0$;
  END IF;
END $d3_544$;
DO $d3_545$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_contact_id"$q0$;
  END IF;
END $d3_545$;
DO $d3_546$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_interaction_id"$q0$;
  END IF;
END $d3_546$;
DO $d3_547$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nlp_feedback_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nlp_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nlp_feedback_user_id"$q0$;
  END IF;
END $d3_547$;
DO $d3_548$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notification_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notification_logs_contact_id"$q0$;
  END IF;
END $d3_548$;
DO $d3_549$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notification_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notification_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notification_logs_user_id"$q0$;
  END IF;
END $d3_549$;
DO $d3_550$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_notifications_user_id"$q0$;
  END IF;
END $d3_550$;
DO $d3_551$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_enrollments_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_enrollments_contact_id"$q0$;
  END IF;
END $d3_551$;
DO $d3_552$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_enrollments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_enrollments_user_id"$q0$;
  END IF;
END $d3_552$;
DO $d3_553$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_nurturing_workflows_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'nurturing_workflows') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_nurturing_workflows_user_id"$q0$;
  END IF;
END $d3_553$;
DO $d3_554$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_offer_suggestions_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'offer_suggestions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_offer_suggestions_contact_id"$q0$;
  END IF;
END $d3_554$;
DO $d3_555$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_password_reset_requests_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_password_reset_requests_user_id"$q0$;
  END IF;
END $d3_555$;
DO $d3_556$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'password_reset_requests_token_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'password_reset_requests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."password_reset_requests_token_key"$q0$;
  END IF;
END $d3_556$;
DO $d3_557$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_people_intelligence_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'people_intelligence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_people_intelligence_events_contact_id"$q0$;
  END IF;
END $d3_557$;
DO $d3_558$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_phone_validations_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_phone_validations_contact_id"$q0$;
  END IF;
END $d3_558$;
DO $d3_559$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_pipeline_stages_pipeline_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipeline_stages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_pipeline_stages_pipeline_id"$q0$;
  END IF;
END $d3_559$;
DO $d3_560$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_pipelines_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'pipelines') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_pipelines_user_id"$q0$;
  END IF;
END $d3_560$;
DO $d3_561$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_playbook_usage_log_battle_card_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_playbook_usage_log_battle_card_id"$q0$;
  END IF;
END $d3_561$;
DO $d3_562$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_playbook_usage_log_playbook_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'playbook_usage_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_playbook_usage_log_playbook_id"$q0$;
  END IF;
END $d3_562$;
DO $d3_563$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_proximo_passo_feedback_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'proximo_passo_feedback') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_proximo_passo_feedback_user_id"$q0$;
  END IF;
END $d3_563$;
DO $d3_564$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_psychographic_audit_log_changed_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'psychographic_audit_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_psychographic_audit_log_changed_by"$q0$;
  END IF;
END $d3_564$;
DO $d3_565$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_psychographic_audit_log_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'psychographic_audit_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_psychographic_audit_log_contact_id"$q0$;
  END IF;
END $d3_565$;
DO $d3_566$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_purchase_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_purchase_history_contact_id"$q0$;
  END IF;
END $d3_566$;
DO $d3_567$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_redistribution_log_from_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'redistribution_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_redistribution_log_from_member_id"$q0$;
  END IF;
END $d3_567$;
DO $d3_568$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_redistribution_log_to_member_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'redistribution_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_redistribution_log_to_member_id"$q0$;
  END IF;
END $d3_568$;
DO $d3_569$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_rfm_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_rfm_analysis_contact_id"$q0$;
  END IF;
END $d3_569$;
DO $d3_570$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_rfm_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_rfm_history_contact_id"$q0$;
  END IF;
END $d3_570$;
DO $d3_571$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'sales_goals_salesperson_id_month_key' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_goals') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."sales_goals_salesperson_id_month_key"$q0$;
  END IF;
END $d3_571$;
DO $d3_572$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_tasks_sale_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_tasks_sale_id"$q0$;
  END IF;
END $d3_572$;
DO $d3_573$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_tasks_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_tasks_salesperson_id"$q0$;
  END IF;
END $d3_573$;
DO $d3_574$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_team_members_manager_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_team_members_manager_id"$q0$;
  END IF;
END $d3_574$;
DO $d3_575$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sales_team_members_profile_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_team_members') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sales_team_members_profile_user_id"$q0$;
  END IF;
END $d3_575$;
DO $d3_576$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_score_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_score_history_contact_id"$q0$;
  END IF;
END $d3_576$;
DO $d3_577$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sdr_closer_assignments_closer_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sdr_closer_assignments_closer_id"$q0$;
  END IF;
END $d3_577$;
DO $d3_578$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sdr_closer_assignments_sdr_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sdr_closer_assignments_sdr_id"$q0$;
  END IF;
END $d3_578$;
DO $d3_579$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sentiment_annotations_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sentiment_annotations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sentiment_annotations_contact_id"$q0$;
  END IF;
END $d3_579$;
DO $d3_580$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_contact_id"$q0$;
  END IF;
END $d3_580$;
DO $d3_581$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_sequence_id"$q0$;
  END IF;
END $d3_581$;
DO $d3_582$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_enrollments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_enrollments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_enrollments_user_id"$q0$;
  END IF;
END $d3_582$;
DO $d3_583$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_events_enrollment_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_events_enrollment_id"$q0$;
  END IF;
END $d3_583$;
DO $d3_584$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_events_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_events_sequence_id"$q0$;
  END IF;
END $d3_584$;
DO $d3_585$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_enrollment_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_enrollment_id"$q0$;
  END IF;
END $d3_585$;
DO $d3_586$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_sequence_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_sequence_id"$q0$;
  END IF;
END $d3_586$;
DO $d3_587$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequence_send_log_step_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequence_send_log_step_id"$q0$;
  END IF;
END $d3_587$;
DO $d3_588$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sequences_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequences') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sequences_user_id"$q0$;
  END IF;
END $d3_588$;
DO $d3_589$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_smart_notifications_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'smart_notifications') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_smart_notifications_user_id"$q0$;
  END IF;
END $d3_589$;
DO $d3_590$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sms_campaign_recipients_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_campaign_recipients') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sms_campaign_recipients_contact_id"$q0$;
  END IF;
END $d3_590$;
DO $d3_591$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_sms_opt_outs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sms_opt_outs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_sms_opt_outs_contact_id"$q0$;
  END IF;
END $d3_591$;
DO $d3_592$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'uq_social_behavior_analysis_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_behavior_analysis') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."uq_social_behavior_analysis_contact_id"$q0$;
  END IF;
END $d3_592$;
DO $d3_593$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_consent_audit_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_consent_audit_contact_id"$q0$;
  END IF;
END $d3_593$;
DO $d3_594$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_consent_audit_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_consent_audit_user_id"$q0$;
  END IF;
END $d3_594$;
DO $d3_595$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_insights_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_insights_contact_id"$q0$;
  END IF;
END $d3_595$;
DO $d3_596$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_insights_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_insights') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_insights_user_id"$q0$;
  END IF;
END $d3_596$;
DO $d3_597$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_life_events_contact_id"$q0$;
  END IF;
END $d3_597$;
DO $d3_598$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_social_sync_queue_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_sync_queue') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_social_sync_queue_contact_id"$q0$;
  END IF;
END $d3_598$;
DO $d3_599$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_stakeholder_alerts_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stakeholder_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_stakeholder_alerts_company_id"$q0$;
  END IF;
END $d3_599$;
DO $d3_600$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_stakeholder_alerts_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'stakeholder_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_stakeholder_alerts_contact_id"$q0$;
  END IF;
END $d3_600$;
DO $d3_601$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_life_events_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_life_events_contact_id"$q0$;
  END IF;
END $d3_601$;
DO $d3_602$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_life_events_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_life_events_user_id"$q0$;
  END IF;
END $d3_602$;
DO $d3_603$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_suggested_rapport_intel_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_rapport_intel') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_suggested_rapport_intel_contact_id"$q0$;
  END IF;
END $d3_603$;
DO $d3_604$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_evaluations_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_evaluations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_evaluations_supplier_id"$q0$;
  END IF;
END $d3_604$;
DO $d3_605$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_homologations_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_homologations_supplier_id"$q0$;
  END IF;
END $d3_605$;
DO $d3_606$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_supplier_score_history_supplier_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_score_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_supplier_score_history_supplier_id"$q0$;
  END IF;
END $d3_606$;
DO $d3_607$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_assigned_to' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_assigned_to"$q0$;
  END IF;
END $d3_607$;
DO $d3_608$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_company_id"$q0$;
  END IF;
END $d3_608$;
DO $d3_609$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_contact_id"$q0$;
  END IF;
END $d3_609$;
DO $d3_610$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_support_tickets_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'support_tickets') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_support_tickets_user_id"$q0$;
  END IF;
END $d3_610$;
DO $d3_611$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_system_alerts_acknowledged_by' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'system_alerts') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_system_alerts_acknowledged_by"$q0$;
  END IF;
END $d3_611$;
DO $d3_612$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_tasks_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_tasks_contact_id"$q0$;
  END IF;
END $d3_612$;
DO $d3_613$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_tasks_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_tasks_user_id"$q0$;
  END IF;
END $d3_613$;
DO $d3_614$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ticket_comments_ticket_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ticket_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ticket_comments_ticket_id"$q0$;
  END IF;
END $d3_614$;
DO $d3_615$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_ticket_comments_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'ticket_comments') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_ticket_comments_user_id"$q0$;
  END IF;
END $d3_615$;
DO $d3_616$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_ab_tests_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_ab_tests') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_ab_tests_contact_id"$q0$;
  END IF;
END $d3_616$;
DO $d3_617$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_channel_effectiveness_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_channel_effectiveness') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_channel_effectiveness_contact_id"$q0$;
  END IF;
END $d3_617$;
DO $d3_618$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_intensity_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_intensity_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_intensity_history_contact_id"$q0$;
  END IF;
END $d3_618$;
DO $d3_619$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_trigger_intensity_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'trigger_intensity_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_trigger_intensity_history_interaction_id"$q0$;
  END IF;
END $d3_619$;
DO $d3_620$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_user_known_devices_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'user_known_devices') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_user_known_devices_user_id"$q0$;
  END IF;
END $d3_620$;
DO $d3_621$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_vak_analysis_history_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_vak_analysis_history_contact_id"$q0$;
  END IF;
END $d3_621$;
DO $d3_622$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_vak_analysis_history_interaction_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_vak_analysis_history_interaction_id"$q0$;
  END IF;
END $d3_622$;
DO $d3_623$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_company_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_company_id"$q0$;
  END IF;
END $d3_623$;
DO $d3_624$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_contact_id"$q0$;
  END IF;
END $d3_624$;
DO $d3_625$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_visit_checkins_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'visit_checkins') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_visit_checkins_user_id"$q0$;
  END IF;
END $d3_625$;
DO $d3_626$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_webauthn_credentials_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'webauthn_credentials') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_webauthn_credentials_user_id"$q0$;
  END IF;
END $d3_626$;
DO $d3_627$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_ingestion_logs_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_ingestion_logs_contact_id"$q0$;
  END IF;
END $d3_627$;
DO $d3_628$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_ingestion_logs_user_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_ingestion_logs') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_ingestion_logs_user_id"$q0$;
  END IF;
END $d3_628$;
DO $d3_629$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_messages_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_messages_contact_id"$q0$;
  END IF;
END $d3_629$;
DO $d3_630$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'uq_whatsapp_messages_message_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."uq_whatsapp_messages_message_id"$q0$;
  END IF;
END $d3_630$;
DO $d3_631$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_messages_index_contact_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages_index') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_messages_index_contact_id"$q0$;
  END IF;
END $d3_631$;
DO $d3_632$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_whatsapp_transcriptions_whatsapp_message_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_transcriptions') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_whatsapp_transcriptions_whatsapp_message_id"$q0$;
  END IF;
END $d3_632$;
DO $d3_633$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_win_loss_records_competitor_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_win_loss_records_competitor_id"$q0$;
  END IF;
END $d3_633$;
DO $d3_634$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_win_loss_records_primary_reason_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_win_loss_records_primary_reason_id"$q0$;
  END IF;
END $d3_634$;
DO $d3_635$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class i JOIN pg_index x ON x.indexrelid = i.oid WHERE i.relnamespace = 'public'::regnamespace AND i.relname = 'idx_fk_xp_history_salesperson_id' AND x.indrelid = (SELECT c.oid FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'xp_history') AND NOT EXISTS (SELECT 1 FROM pg_constraint k WHERE k.conindid = i.oid)) THEN
    EXECUTE $q0$DROP INDEX "public"."idx_fk_xp_history_salesperson_id"$q0$;
  END IF;
END $d3_635$;
DO $d3_636$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = '_stg_pac_nums' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."_stg_pac_nums_pkey"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "_stg_pac_nums_pkey" ON public._stg_pac_nums USING btree (id)$q0$;
  END IF;
END $d3_636$;
DO $d3_637$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_accounts' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_abm_accounts_parent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_abm_accounts_parent" ON public.abm_accounts USING btree (parent_account_id)$q0$;
  END IF;
END $d3_637$;
DO $d3_638$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'abm_buying_committee' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_abm_committee_account"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_abm_committee_account" ON public.abm_buying_committee USING btree (account_id)$q0$;
  END IF;
END $d3_638$;
DO $d3_639$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'achievements' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_achievements_salesperson_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_achievements_salesperson_id" ON public.achievements USING btree (salesperson_id)$q0$;
  END IF;
END $d3_639$;
DO $d3_640$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'automation_logs' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_auto_logs_rule"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_auto_logs_rule" ON public.automation_logs USING btree (rule_id)$q0$;
  END IF;
END $d3_640$;
DO $d3_641$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'brain_dominance_analysis' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_brain_dominance_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_brain_dominance_contact_id" ON public.brain_dominance_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_641$;
DO $d3_642$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'carrier_scores' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_carrier_scores_segment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_carrier_scores_segment" ON public.carrier_scores USING btree (segment_code)$q0$;
  END IF;
END $d3_642$;
DO $d3_643$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'churn_risk_scores' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_churn_risk_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_churn_risk_contact" ON public.churn_risk_scores USING btree (contact_id)$q0$;
  END IF;
END $d3_643$;
DO $d3_644$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'client_values' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_client_values_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_client_values_contact" ON public.client_values USING btree (contact_id)$q0$;
  END IF;
END $d3_644$;
DO $d3_645$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_cog_bias_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cog_bias_contact" ON public.cognitive_bias_history USING btree (contact_id)$q0$;
  END IF;
END $d3_645$;
DO $d3_646$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'cognitive_bias_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_cognitive_bias_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cognitive_bias_history_interaction_id" ON public.cognitive_bias_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_646$;
DO $d3_647$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'communication_preferences' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_comm_pref_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_comm_pref_contact" ON public.communication_preferences USING btree (contact_id)$q0$;
  END IF;
END $d3_647$;
DO $d3_648$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'companies' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_companies_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_companies_user_id" ON public.companies USING btree (user_id)$q0$;
  END IF;
END $d3_648$;
DO $d3_649$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_addresses' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_company_addresses_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_company_addresses_company" ON public.company_addresses USING btree (company_id)$q0$;
  END IF;
END $d3_649$;
DO $d3_650$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'company_cnaes' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_company_cnaes_cnae"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_company_cnaes_cnae" ON public.company_cnaes USING btree (cnae_codigo)$q0$;
  END IF;
END $d3_650$;
DO $d3_651$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'compatibility_alerts' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_compatibility_alerts_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_compatibility_alerts_contact_id" ON public.compatibility_alerts USING btree (contact_id)$q0$;
  END IF;
END $d3_651$;
DO $d3_652$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_behavior' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_contact_behavior_approver_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contact_behavior_approver_id" ON public.contact_behavior USING btree (approver_id)$q0$;
  END IF;
END $d3_652$;
DO $d3_653$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_cadence' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_cadence_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cadence_contact" ON public.contact_cadence USING btree (contact_id)$q0$;
  END IF;
END $d3_653$;
DO $d3_654$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_next_actions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_cna_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cna_contact_id" ON public.contact_next_actions USING btree (contact_id)$q0$;
  END IF;
END $d3_654$;
DO $d3_655$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_preferences' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_cont_pref_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cont_pref_contact" ON public.contact_preferences USING btree (contact_id)$q0$;
  END IF;
END $d3_655$;
DO $d3_656$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contact_time_analysis' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_time_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_time_analysis_contact" ON public.contact_time_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_656$;
DO $d3_657$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_contacts_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contacts_company" ON public.contacts USING btree (company_id)$q0$;
  END IF;
END $d3_657$;
DO $d3_658$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'contacts' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_contacts_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_contacts_user_id" ON public.contacts USING btree (user_id)$q0$;
  END IF;
END $d3_658$;
DO $d3_659$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_crm_consent_audit_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_crm_consent_audit_contact_id" ON public.crm_consent_audit_logs USING btree (contact_id)$q0$;
  END IF;
END $d3_659$;
DO $d3_660$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_consent_audit_logs' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_crm_consent_audit_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_crm_consent_audit_user_id" ON public.crm_consent_audit_logs USING btree (user_id)$q0$;
  END IF;
END $d3_660$;
DO $d3_661$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'crm_objection_intelligence' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_objection_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_objection_contact_id" ON public.crm_objection_intelligence USING btree (contact_id)$q0$;
  END IF;
END $d3_661$;
DO $d3_662$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_customers_sdr_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_customers_sdr_id" ON public.customers USING btree (sdr_id)$q0$;
  END IF;
END $d3_662$;
DO $d3_663$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'customers' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_customers_vendedor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_customers_vendedor" ON public.customers USING btree (vendedor_id)$q0$;
  END IF;
END $d3_663$;
DO $d3_664$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_documents' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_dr_docs_room"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dr_docs_room" ON public.deal_room_documents USING btree (room_id)$q0$;
  END IF;
END $d3_664$;
DO $d3_665$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deal_room_stakeholders' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_dr_stakeholders_room"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dr_stakeholders_room" ON public.deal_room_stakeholders USING btree (room_id)$q0$;
  END IF;
END $d3_665$;
DO $d3_666$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_deals_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_deals_company" ON public.deals USING btree (company_id)$q0$;
  END IF;
END $d3_666$;
DO $d3_667$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'deals' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_deals_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_deals_user" ON public.deals USING btree (user_id)$q0$;
  END IF;
END $d3_667$;
DO $d3_668$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'decision_criteria' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_decision_criteria_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_decision_criteria_contact" ON public.decision_criteria USING btree (contact_id)$q0$;
  END IF;
END $d3_668$;
DO $d3_669$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_disc_analysis_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_analysis_history_contact" ON public.disc_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_669$;
DO $d3_670$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_disc_analysis_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_analysis_history_interaction_id" ON public.disc_analysis_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_670$;
DO $d3_671$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_disc_communication_logs_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_communication_logs_contact" ON public.disc_communication_logs USING btree (contact_id)$q0$;
  END IF;
END $d3_671$;
DO $d3_672$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'disc_communication_logs' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_disc_communication_logs_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_disc_communication_logs_interaction_id" ON public.disc_communication_logs USING btree (interaction_id)$q0$;
  END IF;
END $d3_672$;
DO $d3_673$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_templates' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_document_templates_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_document_templates_user" ON public.document_templates USING btree (user_id)$q0$;
  END IF;
END $d3_673$;
DO $d3_674$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'document_views' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_document_views_signature"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_document_views_signature" ON public.document_views USING btree (signature_id)$q0$;
  END IF;
END $d3_674$;
DO $d3_675$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_finder_results' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_efr_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_efr_contact" ON public.email_finder_results USING btree (contact_id)$q0$;
  END IF;
END $d3_675$;
DO $d3_676$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'email_verifications' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_email_verif_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_email_verif_contact" ON public.email_verifications USING btree (contact_id)$q0$;
  END IF;
END $d3_676$;
DO $d3_677$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_anchors' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_emotional_anchors_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_anchors_contact" ON public.emotional_anchors USING btree (contact_id)$q0$;
  END IF;
END $d3_677$;
DO $d3_678$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_emotional_states_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_states_contact" ON public.emotional_states_history USING btree (contact_id)$q0$;
  END IF;
END $d3_678$;
DO $d3_679$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'emotional_states_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_emotional_states_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_emotional_states_history_interaction_id" ON public.emotional_states_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_679$;
DO $d3_680$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_eq_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_eq_analysis_contact" ON public.eq_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_680$;
DO $d3_681$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'eq_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_eq_analysis_history_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_eq_analysis_history_interaction_id" ON public.eq_analysis_history USING btree (interaction_id)$q0$;
  END IF;
END $d3_681$;
DO $d3_682$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_fs_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_fs_contact" ON public.form_submissions USING btree (contact_id)$q0$;
  END IF;
END $d3_682$;
DO $d3_683$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'form_submissions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_fs_form"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_fs_form" ON public.form_submissions USING btree (form_id)$q0$;
  END IF;
END $d3_683$;
DO $d3_684$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_handoff_from"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_handoff_from" ON public.handoff_requests USING btree (from_member_id)$q0$;
  END IF;
END $d3_684$;
DO $d3_685$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'handoff_requests' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_handoff_to"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_handoff_to" ON public.handoff_requests USING btree (to_member_id)$q0$;
  END IF;
END $d3_685$;
DO $d3_686$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'health_alerts' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_health_alerts_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_health_alerts_contact" ON public.health_alerts USING btree (contact_id)$q0$;
  END IF;
END $d3_686$;
DO $d3_687$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_hidden_objections_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_hidden_objections_contact" ON public.hidden_objections USING btree (contact_id)$q0$;
  END IF;
END $d3_687$;
DO $d3_688$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'hidden_objections' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_hidden_objections_interaction_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_hidden_objections_interaction_id" ON public.hidden_objections USING btree (interaction_id)$q0$;
  END IF;
END $d3_688$;
DO $d3_689$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'incoming_webhook_dlq' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_dlq_webhook_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_dlq_webhook_id" ON public.incoming_webhook_dlq USING btree (webhook_id)$q0$;
  END IF;
END $d3_689$;
DO $d3_690$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'insights' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_insights_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_insights_contact" ON public.insights USING btree (contact_id)$q0$;
  END IF;
END $d3_690$;
DO $d3_691$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_interactions_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_company" ON public.interactions USING btree (company_id)$q0$;
  END IF;
END $d3_691$;
DO $d3_692$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_interactions_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_contact" ON public.interactions USING btree (contact_id)$q0$;
  END IF;
END $d3_692$;
DO $d3_693$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'interactions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_interactions_user_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_interactions_user_id" ON public.interactions USING btree (user_id)$q0$;
  END IF;
END $d3_693$;
DO $d3_694$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'life_events' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_life_events_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_life_events_contact" ON public.life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_694$;
DO $d3_695$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_behavioral_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_neuro_history_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_neuro_history_contact_id" ON public.neuro_behavioral_history USING btree (contact_id)$q0$;
  END IF;
END $d3_695$;
DO $d3_696$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'neuro_pnl_sessions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_neuro_pnl_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_neuro_pnl_contact_id" ON public.neuro_pnl_sessions USING btree (contact_id)$q0$;
  END IF;
END $d3_696$;
DO $d3_697$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'offer_suggestions' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_offer_suggestions_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_offer_suggestions_contact" ON public.offer_suggestions USING btree (contact_id)$q0$;
  END IF;
END $d3_697$;
DO $d3_698$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'phone_validations' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_phone_val_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_phone_val_contact" ON public.phone_validations USING btree (contact_id)$q0$;
  END IF;
END $d3_698$;
DO $d3_699$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_purchase_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_purchase_history_contact" ON public.purchase_history USING btree (contact_id)$q0$;
  END IF;
END $d3_699$;
DO $d3_700$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'purchase_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_purchase_history_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_purchase_history_user" ON public.purchase_history USING btree (user_id)$q0$;
  END IF;
END $d3_700$;
DO $d3_701$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'reporting'::regnamespace AND c.relname = 'mv_daily_kpis' AND c.relkind IN ('r','p','m')) AND to_regclass('"reporting"."idx_mv_daily_kpis_date"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "idx_mv_daily_kpis_date" ON reporting.mv_daily_kpis USING btree (snapshot_date)$q0$;
  END IF;
END $d3_701$;
DO $d3_702$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'reporting'::regnamespace AND c.relname = 'mv_daily_stats' AND c.relkind IN ('r','p','m')) AND to_regclass('"reporting"."idx_mv_daily_stats_date"') IS NULL THEN
    EXECUTE $q0$CREATE UNIQUE INDEX "idx_mv_daily_stats_date" ON reporting.mv_daily_stats USING btree (stats_date)$q0$;
  END IF;
END $d3_702$;
DO $d3_703$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_analysis' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_rfm_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_rfm_analysis_contact" ON public.rfm_analysis USING btree (contact_id)$q0$;
  END IF;
END $d3_703$;
DO $d3_704$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'rfm_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_rfm_history_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_rfm_history_contact" ON public.rfm_history USING btree (contact_id)$q0$;
  END IF;
END $d3_704$;
DO $d3_705$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_sales_tasks_sale_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sales_tasks_sale_id" ON public.sales_tasks USING btree (sale_id)$q0$;
  END IF;
END $d3_705$;
DO $d3_706$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sales_tasks' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_sales_tasks_sp"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sales_tasks_sp" ON public.sales_tasks USING btree (salesperson_id)$q0$;
  END IF;
END $d3_706$;
DO $d3_707$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'score_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_score_history_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_score_history_contact_id" ON public.score_history USING btree (contact_id)$q0$;
  END IF;
END $d3_707$;
DO $d3_708$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_sdr_closer_closer"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sdr_closer_closer" ON public.sdr_closer_assignments USING btree (closer_id)$q0$;
  END IF;
END $d3_708$;
DO $d3_709$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sdr_closer_assignments' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_sdr_closer_sdr"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_sdr_closer_sdr" ON public.sdr_closer_assignments USING btree (sdr_id)$q0$;
  END IF;
END $d3_709$;
DO $d3_710$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'search_products_cache' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_search_products_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_search_products_user" ON public.search_products_cache USING btree (user_id)$q0$;
  END IF;
END $d3_710$;
DO $d3_711$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'sequence_send_log' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_seq_send_log_enrollment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_seq_send_log_enrollment" ON public.sequence_send_log USING btree (enrollment_id)$q0$;
  END IF;
END $d3_711$;
DO $d3_712$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_consent_audit' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_consent_audit_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_consent_audit_contact" ON public.social_consent_audit USING btree (contact_id)$q0$;
  END IF;
END $d3_712$;
DO $d3_713$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'social_life_events' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_social_life_events_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_social_life_events_contact" ON public.social_life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_713$;
DO $d3_714$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'suggested_life_events' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_suggested_life_events_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_suggested_life_events_contact_id" ON public.suggested_life_events USING btree (contact_id)$q0$;
  END IF;
END $d3_714$;
DO $d3_715$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'supplier_homologations' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_supplier_homologations_supplier"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_supplier_homologations_supplier" ON public.supplier_homologations USING btree (supplier_id)$q0$;
  END IF;
END $d3_715$;
DO $d3_716$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'tasks' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_tasks_contact_id_fk"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_tasks_contact_id_fk" ON public.tasks USING btree (contact_id)$q0$;
  END IF;
END $d3_716$;
DO $d3_717$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_vak_analysis_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_vak_analysis_contact" ON public.vak_analysis_history USING btree (contact_id)$q0$;
  END IF;
END $d3_717$;
DO $d3_718$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vak_analysis_history' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_vak_analysis_user"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_vak_analysis_user" ON public.vak_analysis_history USING btree (user_id)$q0$;
  END IF;
END $d3_718$;
DO $d3_719$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'whatsapp_messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_whatsapp_messages_contact_id"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_whatsapp_messages_contact_id" ON public.whatsapp_messages USING btree (contact_id)$q0$;
  END IF;
END $d3_719$;
DO $d3_720$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_win_loss_records_competitor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_win_loss_records_competitor" ON public.win_loss_records USING btree (competitor_id)$q0$;
  END IF;
END $d3_720$;
DO $d3_721$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'win_loss_records' AND c.relkind IN ('r','p','m')) AND to_regclass('"public"."idx_win_loss_records_primary_reason"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_win_loss_records_primary_reason" ON public.win_loss_records USING btree (primary_reason_id)$q0$;
  END IF;
END $d3_721$;
DO $d3_722$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_cost_log' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_acl_occurred"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_acl_occurred" ON zapp_history.ai_cost_log USING btree (occurred_at DESC)$q0$;
  END IF;
END $d3_722$;
DO $d3_723$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_cost_log' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ai_cost_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_cost_contact" ON zapp_history.ai_cost_log USING btree (contact_id)$q0$;
  END IF;
END $d3_723$;
DO $d3_724$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_training_dataset' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ai_training_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_training_contact" ON zapp_history.ai_training_dataset USING btree (contact_id)$q0$;
  END IF;
END $d3_724$;
DO $d3_725$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'ai_training_dataset' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ai_training_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ai_training_conv" ON zapp_history.ai_training_dataset USING btree (conversation_id)$q0$;
  END IF;
END $d3_725$;
DO $d3_726$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'async_request_log' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_arl_entity"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_arl_entity" ON zapp_history.async_request_log USING btree (entity_type, entity_id)$q0$;
  END IF;
END $d3_726$;
DO $d3_727$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'async_request_log' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_arl_kind_time"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_arl_kind_time" ON zapp_history.async_request_log USING btree (request_kind, triggered_at DESC)$q0$;
  END IF;
END $d3_727$;
DO $d3_728$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_cds_contact_date"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_contact_date" ON zapp_history.conversation_daily_summaries USING btree (contact_id, summary_date DESC)$q0$;
  END IF;
END $d3_728$;
DO $d3_729$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_cds_date"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_date" ON zapp_history.conversation_daily_summaries USING btree (summary_date DESC)$q0$;
  END IF;
END $d3_729$;
DO $d3_730$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_cds_pending_sync"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_cds_pending_sync" ON zapp_history.conversation_daily_summaries USING btree (created_at) WHERE (synced_to_interactions = false)$q0$;
  END IF;
END $d3_730$;
DO $d3_731$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_daily_summaries_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_company" ON zapp_history.conversation_daily_summaries USING btree (company_id)$q0$;
  END IF;
END $d3_731$;
DO $d3_732$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_daily_summaries_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_conv" ON zapp_history.conversation_daily_summaries USING btree (conversation_id)$q0$;
  END IF;
END $d3_732$;
DO $d3_733$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversation_daily_summaries' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_daily_summaries_interaction"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_daily_summaries_interaction" ON zapp_history.conversation_daily_summaries USING btree (interaction_id)$q0$;
  END IF;
END $d3_733$;
DO $d3_734$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_conv_wpp_conn"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conv_wpp_conn" ON zapp_history.conversations USING btree (whatsapp_connection_id)$q0$;
  END IF;
END $d3_734$;
DO $d3_735$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_conversations_company"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_company" ON zapp_history.conversations USING btree (company_id, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_735$;
DO $d3_736$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_conversations_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_contact" ON zapp_history.conversations USING btree (contact_id, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_736$;
DO $d3_737$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_conversations_remote_jid"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_remote_jid" ON zapp_history.conversations USING btree (remote_jid)$q0$;
  END IF;
END $d3_737$;
DO $d3_738$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'conversations' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_conversations_status"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_conversations_status" ON zapp_history.conversations USING btree (status, last_message_at DESC NULLS LAST)$q0$;
  END IF;
END $d3_738$;
DO $d3_739$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_audio_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_audio_conv" ON zapp_history.message_audio USING btree (conversation_id)$q0$;
  END IF;
END $d3_739$;
DO $d3_740$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ma_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ma_contact_created" ON zapp_history.message_audio USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_740$;
DO $d3_741$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_audio' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ma_pending_transcription"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ma_pending_transcription" ON zapp_history.message_audio USING btree (created_at) WHERE ((transcription_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (transcription_attempts < 5))$q0$;
  END IF;
END $d3_741$;
DO $d3_742$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_embeddings' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_me_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_me_contact" ON zapp_history.message_embeddings USING btree (contact_id)$q0$;
  END IF;
END $d3_742$;
DO $d3_743$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ml_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_contact" ON zapp_history.message_links USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_743$;
DO $d3_744$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ml_conversation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_conversation" ON zapp_history.message_links USING btree (conversation_id)$q0$;
  END IF;
END $d3_744$;
DO $d3_745$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ml_domain"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_domain" ON zapp_history.message_links USING btree (domain)$q0$;
  END IF;
END $d3_745$;
DO $d3_746$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ml_message"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_message" ON zapp_history.message_links USING btree (message_id)$q0$;
  END IF;
END $d3_746$;
DO $d3_747$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_links' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ml_pending"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ml_pending" ON zapp_history.message_links USING btree (created_at) WHERE ((fetch_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (fetch_attempts < 3))$q0$;
  END IF;
END $d3_747$;
DO $d3_748$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_media_conv"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_media_conv" ON zapp_history.message_media USING btree (conversation_id)$q0$;
  END IF;
END $d3_748$;
DO $d3_749$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_mm_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_contact_created" ON zapp_history.message_media USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_749$;
DO $d3_750$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_mm_message"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_message" ON zapp_history.message_media USING btree (message_id)$q0$;
  END IF;
END $d3_750$;
DO $d3_751$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_mm_pending_download"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_pending_download" ON zapp_history.message_media USING btree (created_at) WHERE ((download_status = ANY (ARRAY['pending'::text, 'failed'::text])) AND (download_attempts < 5))$q0$;
  END IF;
END $d3_751$;
DO $d3_752$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'message_media' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_mm_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_mm_type" ON zapp_history.message_media USING btree (media_type, created_at DESC)$q0$;
  END IF;
END $d3_752$;
DO $d3_753$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_auth"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_auth" ON zapp_history.messages USING btree (((decision_authority ->> 'level'::text))) WHERE (decision_authority IS NOT NULL)$q0$;
  END IF;
END $d3_753$;
DO $d3_754$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_bant"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_bant" ON zapp_history.messages USING btree (((bant_score ->> 'classification'::text))) WHERE (bant_score IS NOT NULL)$q0$;
  END IF;
END $d3_754$;
DO $d3_755$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_budget"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_budget" ON zapp_history.messages USING btree (budget_detected DESC NULLS LAST) WHERE (budget_detected IS NOT NULL)$q0$;
  END IF;
END $d3_755$;
DO $d3_756$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_budget_sens"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_budget_sens" ON zapp_history.messages USING btree (((budget_sensitivity ->> 'sensitivity'::text))) WHERE (budget_sensitivity IS NOT NULL)$q0$;
  END IF;
END $d3_756$;
DO $d3_757$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_business_hours"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_business_hours" ON zapp_history.messages USING btree (in_business_hours)$q0$;
  END IF;
END $d3_757$;
DO $d3_758$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_buying_triggers"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_buying_triggers" ON zapp_history.messages USING gin (buying_triggers) WHERE ((buying_triggers IS NOT NULL) AND (array_length(buying_triggers, 1) > 0))$q0$;
  END IF;
END $d3_758$;
DO $d3_759$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_churn_risk"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_churn_risk" ON zapp_history.messages USING btree (((churn_risk ->> 'risk'::text))) WHERE ((churn_risk IS NOT NULL) AND ((churn_risk ->> 'risk'::text) <> 'none'::text))$q0$;
  END IF;
END $d3_759$;
DO $d3_760$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_company_size"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_company_size" ON zapp_history.messages USING btree (((company_size ->> 'size'::text))) WHERE (company_size IS NOT NULL)$q0$;
  END IF;
END $d3_760$;
DO $d3_761$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_competitor"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_competitor" ON zapp_history.messages USING btree (((competitor_mention ->> 'context'::text))) WHERE (competitor_mention IS NOT NULL)$q0$;
  END IF;
END $d3_761$;
DO $d3_762$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_complexity"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_complexity" ON zapp_history.messages USING btree (((order_complexity ->> 'level'::text))) WHERE (order_complexity IS NOT NULL)$q0$;
  END IF;
END $d3_762$;
DO $d3_763$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_contact_created"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_contact_created" ON zapp_history.messages USING btree (contact_id, created_at DESC)$q0$;
  END IF;
END $d3_763$;
DO $d3_764$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_content_fts"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_content_fts" ON zapp_history.messages USING gin (to_tsvector('portuguese'::regconfig, COALESCE(content, ''::text)))$q0$;
  END IF;
END $d3_764$;
DO $d3_765$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_conversation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_conversation" ON zapp_history.messages USING btree (conversation_id, created_at DESC)$q0$;
  END IF;
END $d3_765$;
DO $d3_766$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_credibility"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_credibility" ON zapp_history.messages USING btree (((credibility ->> 'level'::text))) WHERE (credibility IS NOT NULL)$q0$;
  END IF;
END $d3_766$;
DO $d3_767$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_customization"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_customization" ON zapp_history.messages USING gin (customization_extracted) WHERE (customization_extracted IS NOT NULL)$q0$;
  END IF;
END $d3_767$;
DO $d3_768$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_delivery"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_delivery" ON zapp_history.messages USING btree (((delivery_preference ->> 'method'::text))) WHERE (delivery_preference IS NOT NULL)$q0$;
  END IF;
END $d3_768$;
DO $d3_769$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_direction"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_direction" ON zapp_history.messages USING btree (direction, created_at DESC)$q0$;
  END IF;
END $d3_769$;
DO $d3_770$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_disc"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_disc" ON zapp_history.messages USING btree (((disc_profile ->> 'dominant'::text))) WHERE (disc_profile IS NOT NULL)$q0$;
  END IF;
END $d3_770$;
DO $d3_771$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_emotion"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_emotion" ON zapp_history.messages USING btree (((emotional_state ->> 'dominant'::text))) WHERE (emotional_state IS NOT NULL)$q0$;
  END IF;
END $d3_771$;
DO $d3_772$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_event_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_event_type" ON zapp_history.messages USING btree (event_type) WHERE (event_type IS NOT NULL)$q0$;
  END IF;
END $d3_772$;
DO $d3_773$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_funnel_stage"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_funnel_stage" ON zapp_history.messages USING btree (funnel_stage) WHERE (funnel_stage IS NOT NULL)$q0$;
  END IF;
END $d3_773$;
DO $d3_774$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_hesitation"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_hesitation" ON zapp_history.messages USING btree (((hesitation ->> 'level'::text))) WHERE (hesitation IS NOT NULL)$q0$;
  END IF;
END $d3_774$;
DO $d3_775$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_intent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_intent" ON zapp_history.messages USING btree (primary_intent) WHERE (primary_intent IS NOT NULL)$q0$;
  END IF;
END $d3_775$;
DO $d3_776$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_journey"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_journey" ON zapp_history.messages USING btree (journey_stage) WHERE (journey_stage IS NOT NULL)$q0$;
  END IF;
END $d3_776$;
DO $d3_777$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_lang"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_lang" ON zapp_history.messages USING btree (((language_info ->> 'lang'::text))) WHERE (language_info IS NOT NULL)$q0$;
  END IF;
END $d3_777$;
DO $d3_778$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_lead_score"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_lead_score" ON zapp_history.messages USING btree (lead_score DESC NULLS LAST) WHERE (lead_score IS NOT NULL)$q0$;
  END IF;
END $d3_778$;
DO $d3_779$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_nlp_order"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_nlp_order" ON zapp_history.messages USING gin (nlp_structured_order) WHERE (nlp_structured_order IS NOT NULL)$q0$;
  END IF;
END $d3_779$;
DO $d3_780$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_nlp_sentiment"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_nlp_sentiment" ON zapp_history.messages USING btree (nlp_sentiment) WHERE (nlp_sentiment IS NOT NULL)$q0$;
  END IF;
END $d3_780$;
DO $d3_781$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_objections"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_objections" ON zapp_history.messages USING gin (objections) WHERE ((objections IS NOT NULL) AND (array_length(objections, 1) > 0))$q0$;
  END IF;
END $d3_781$;
DO $d3_782$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_priority_quad"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_priority_quad" ON zapp_history.messages USING btree (priority_quadrant) WHERE (priority_quadrant IS NOT NULL)$q0$;
  END IF;
END $d3_782$;
DO $d3_783$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_question_type"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_question_type" ON zapp_history.messages USING btree (((question_analysis ->> 'type'::text))) WHERE (question_analysis IS NOT NULL)$q0$;
  END IF;
END $d3_783$;
DO $d3_784$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_quoted_msg"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_quoted_msg" ON zapp_history.messages USING btree (quoted_message_id) WHERE (quoted_message_id IS NOT NULL)$q0$;
  END IF;
END $d3_784$;
DO $d3_785$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_referral"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_referral" ON zapp_history.messages USING btree (((referral_source ->> 'source'::text))) WHERE (referral_source IS NOT NULL)$q0$;
  END IF;
END $d3_785$;
DO $d3_786$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_rel_status"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_rel_status" ON zapp_history.messages USING btree (((relationship_status ->> 'status'::text))) WHERE (relationship_status IS NOT NULL)$q0$;
  END IF;
END $d3_786$;
DO $d3_787$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_speaker_role"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_speaker_role" ON zapp_history.messages USING btree (speaker_role) WHERE (speaker_role IS NOT NULL)$q0$;
  END IF;
END $d3_787$;
DO $d3_788$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_suggested_response"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_suggested_response" ON zapp_history.messages USING btree (suggested_response_at) WHERE (suggested_response_at IS NOT NULL)$q0$;
  END IF;
END $d3_788$;
DO $d3_789$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_tone"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_tone" ON zapp_history.messages USING btree (((communication_tone ->> 'tone'::text))) WHERE (communication_tone IS NOT NULL)$q0$;
  END IF;
END $d3_789$;
DO $d3_790$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_topics"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_topics" ON zapp_history.messages USING gin (topics) WHERE ((topics IS NOT NULL) AND (array_length(topics, 1) > 0))$q0$;
  END IF;
END $d3_790$;
DO $d3_791$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_messages_unit"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_messages_unit" ON zapp_history.messages USING btree (unit_of_measure) WHERE (unit_of_measure IS NOT NULL)$q0$;
  END IF;
END $d3_791$;
DO $d3_792$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_msg_bant_classification"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_bant_classification" ON zapp_history.messages USING btree (((bant_score ->> 'classification'::text)))$q0$;
  END IF;
END $d3_792$;
DO $d3_793$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_msg_primary_intent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_primary_intent" ON zapp_history.messages USING btree (primary_intent) WHERE (nlp_processed_at IS NOT NULL)$q0$;
  END IF;
END $d3_793$;
DO $d3_794$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_msg_quarantined"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_quarantined" ON zapp_history.messages USING btree (created_at DESC) WHERE (quarantined = true)$q0$;
  END IF;
END $d3_794$;
DO $d3_795$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'messages' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_msg_sql_qualified_recent"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_msg_sql_qualified_recent" ON zapp_history.messages USING btree (created_at DESC) WHERE ((lead_score >= 80) AND (quarantined = false))$q0$;
  END IF;
END $d3_795$;
DO $d3_796$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = 'zapp_history'::regnamespace AND c.relname = 'phone_to_contact' AND c.relkind IN ('r','p','m')) AND to_regclass('"zapp_history"."idx_ptc_contact"') IS NULL THEN
    EXECUTE $q0$CREATE INDEX "idx_ptc_contact" ON zapp_history.phone_to_contact USING btree (contact_id)$q0$;
  END IF;
END $d3_796$;
DO $d3_797$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."system_alerts"') AND a.attname = 'is_simulated' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."system_alerts"') AND a.attname = 'is_simulated') IS DISTINCT FROM '(boolean,f,"",false)' THEN
    EXECUTE $q0$ALTER TABLE public."system_alerts" DROP COLUMN "is_simulated"$q0$;
    EXECUTE $q0$ALTER TABLE public."system_alerts" ADD COLUMN "is_simulated" boolean DEFAULT false$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_797$;
DO $d3_798$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."workspace_accounts"') AND a.attname = 'email_normalizado' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."workspace_accounts"') AND a.attname = 'email_normalizado') IS DISTINCT FROM '("character varying(255)",f,s,"lower(TRIM(BOTH FROM email))")' THEN
    EXECUTE $q0$ALTER TABLE public."workspace_accounts" DROP COLUMN "email_normalizado"$q0$;
    EXECUTE $q0$ALTER TABLE public."workspace_accounts" ADD COLUMN "email_normalizado" character varying(255) GENERATED ALWAYS AS (lower(TRIM(BOTH FROM email))) STORED$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_798$;
DO $d3_799$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."rfm_analysis"') AND a.attname = 'rfm_score' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."rfm_analysis"') AND a.attname = 'rfm_score') IS DISTINCT FROM '(text,f,s,"(((recency_score)::text || (frequency_score)::text) || (monetary_score)::text)")' THEN
    EXECUTE $q0$ALTER TABLE public."rfm_analysis" DROP COLUMN "rfm_score"$q0$;
    EXECUTE $q0$ALTER TABLE public."rfm_analysis" ADD COLUMN "rfm_score" text GENERATED ALWAYS AS ((((recency_score)::text || (frequency_score)::text) || (monetary_score)::text)) STORED$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_799$;
DO $d3_800$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."products"') AND a.attname = 'margin_pct' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."products"') AND a.attname = 'margin_pct') IS DISTINCT FROM '("numeric(5,2)",f,s,"
CASE
    WHEN (unit_price > (0)::numeric) THEN (((unit_price - cost_price) / unit_price) * (100)::numeric)
    ELSE (0)::numeric
END")' THEN
    EXECUTE $q0$ALTER TABLE public."products" DROP COLUMN "margin_pct"$q0$;
    EXECUTE $q0$ALTER TABLE public."products" ADD COLUMN "margin_pct" numeric(5,2) GENERATED ALWAYS AS (
CASE
    WHEN (unit_price > (0)::numeric) THEN (((unit_price - cost_price) / unit_price) * (100)::numeric)
    ELSE (0)::numeric
END) STORED$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_800$;
DO $d3_801$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."visit_checkins"') AND a.attname = 'duration_minutes' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."visit_checkins"') AND a.attname = 'duration_minutes') IS DISTINCT FROM '(integer,f,s,"
CASE
    WHEN (checkout_at IS NOT NULL) THEN ((EXTRACT(epoch FROM (checkout_at - checkin_at)))::integer / 60)
    ELSE NULL::integer
END")' THEN
    EXECUTE $q0$ALTER TABLE public."visit_checkins" DROP COLUMN "duration_minutes"$q0$;
    EXECUTE $q0$ALTER TABLE public."visit_checkins" ADD COLUMN "duration_minutes" integer GENERATED ALWAYS AS (
CASE
    WHEN (checkout_at IS NOT NULL) THEN ((EXTRACT(epoch FROM (checkout_at - checkin_at)))::integer / 60)
    ELSE NULL::integer
END) STORED$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_801$;
DO $d3_802$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = to_regclass('public."lead_scores"') AND a.attname = 'score_change' AND NOT a.attisdropped) AND (SELECT row(format_type(a.atttypid, a.atttypmod), a.attnotnull, a.attgenerated::text, pg_get_expr(d.adbin, d.adrelid))::text FROM pg_attribute a LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum WHERE a.attrelid = to_regclass('public."lead_scores"') AND a.attname = 'score_change') IS DISTINCT FROM '(integer,f,s,"(total_score - COALESCE(previous_score, 0))")' THEN
    EXECUTE $q0$ALTER TABLE public."lead_scores" DROP COLUMN "score_change"$q0$;
    EXECUTE $q0$ALTER TABLE public."lead_scores" ADD COLUMN "score_change" integer GENERATED ALWAYS AS ((total_score - COALESCE(previous_score, 0))) STORED$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_802$;
DO $d3_803$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF (SELECT c.relkind FROM pg_class c WHERE c.oid = to_regclass('public.audit_log')) = 'p' THEN
    EXECUTE $q0$ALTER TABLE public.audit_log RENAME TO audit_log_particionada$q0$;
    EXECUTE $q0$CREATE TABLE public.audit_log (LIKE public.audit_log_particionada INCLUDING DEFAULTS INCLUDING GENERATED INCLUDING IDENTITY INCLUDING STORAGE INCLUDING COMMENTS)$q0$;
    EXECUTE $q0$INSERT INTO public.audit_log SELECT * FROM public.audit_log_particionada$q0$;
    EXECUTE $q0$DROP TABLE public.audit_log_particionada$q0$;
    EXECUTE $q0$ALTER TABLE public.audit_log ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id)$q0$;
    EXECUTE $q0$ALTER TABLE public.audit_log ADD CONSTRAINT "audit_log_action_check" CHECK ((action = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))$q0$;
    EXECUTE $q0$CREATE INDEX "idx_audit_log_action" ON public.audit_log USING btree (action)$q0$;
    EXECUTE $q0$CREATE INDEX "idx_audit_log_created_at" ON public.audit_log USING btree (created_at DESC)$q0$;
    EXECUTE $q0$CREATE INDEX "idx_audit_log_entity_id" ON public.audit_log USING btree (entity_id) WHERE (entity_id IS NOT NULL)$q0$;
    EXECUTE $q0$CREATE INDEX "idx_audit_log_table_action" ON public.audit_log USING btree (table_name, action, created_at DESC)$q0$;
    EXECUTE $q0$ALTER TABLE public.audit_log ENABLE ROW LEVEL SECURITY$q0$;
    EXECUTE $q0$CREATE POLICY "System can insert audit logs" ON "public"."audit_log" AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own audit logs" ON "public"."audit_log" AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
    EXECUTE $q0$CREATE POLICY "audit_log_admin_select" ON "public"."audit_log" AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(( SELECT auth.uid() AS uid), 'admin'::app_role))$q0$;
    EXECUTE $q0$CREATE POLICY "audit_log_service" ON "public"."audit_log" AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true)$q0$;
    EXECUTE $q0$REVOKE ALL ON public.audit_log FROM PUBLIC, anon, authenticated, service_role$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, MAINTAIN ON public.audit_log TO authenticated$q0$;
    EXECUTE $q0$GRANT INSERT, SELECT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER, MAINTAIN ON public.audit_log TO service_role$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_803$;
DO $d3_804$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."access_denied_logs"') AND p.polname = 'access_denied_logs_admin_all') THEN
    EXECUTE $q0$DROP POLICY "access_denied_logs_admin_all" ON _dormant."access_denied_logs"$q0$;
  END IF;
END $d3_804$;
DO $d3_805$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."access_denied_logs"') AND p.polname = 'access_denied_logs_self_select') THEN
    EXECUTE $q0$DROP POLICY "access_denied_logs_self_select" ON _dormant."access_denied_logs"$q0$;
  END IF;
END $d3_805$;
DO $d3_806$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."active_power_ups"') AND p.polname = 'active_power_ups_admin_all') THEN
    EXECUTE $q0$DROP POLICY "active_power_ups_admin_all" ON _dormant."active_power_ups"$q0$;
  END IF;
END $d3_806$;
DO $d3_807$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."active_power_ups"') AND p.polname = 'active_power_ups_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "active_power_ups_read_authenticated" ON _dormant."active_power_ups"$q0$;
  END IF;
END $d3_807$;
DO $d3_808$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."active_sessions"') AND p.polname = 'active_sessions_admin_all') THEN
    EXECUTE $q0$DROP POLICY "active_sessions_admin_all" ON _dormant."active_sessions"$q0$;
  END IF;
END $d3_808$;
DO $d3_809$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."active_sessions"') AND p.polname = 'active_sessions_self_select') THEN
    EXECUTE $q0$DROP POLICY "active_sessions_self_select" ON _dormant."active_sessions"$q0$;
  END IF;
END $d3_809$;
DO $d3_810$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."available_spins"') AND p.polname = 'available_spins_admin_all') THEN
    EXECUTE $q0$DROP POLICY "available_spins_admin_all" ON _dormant."available_spins"$q0$;
  END IF;
END $d3_810$;
DO $d3_811$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."available_spins"') AND p.polname = 'available_spins_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "available_spins_read_authenticated" ON _dormant."available_spins"$q0$;
  END IF;
END $d3_811$;
DO $d3_812$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."battle_participants"') AND p.polname = 'battle_participants_admin_all') THEN
    EXECUTE $q0$DROP POLICY "battle_participants_admin_all" ON _dormant."battle_participants"$q0$;
  END IF;
END $d3_812$;
DO $d3_813$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."battle_participants"') AND p.polname = 'battle_participants_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "battle_participants_read_authenticated" ON _dormant."battle_participants"$q0$;
  END IF;
END $d3_813$;
DO $d3_814$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."bitrix24_sync_logs"') AND p.polname = 'bitrix24_sync_logs_admin_all') THEN
    EXECUTE $q0$DROP POLICY "bitrix24_sync_logs_admin_all" ON _dormant."bitrix24_sync_logs"$q0$;
  END IF;
END $d3_814$;
DO $d3_815$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."bitrix24_sync_logs"') AND p.polname = 'bitrix24_sync_logs_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "bitrix24_sync_logs_read_authenticated" ON _dormant."bitrix24_sync_logs"$q0$;
  END IF;
END $d3_815$;
DO $d3_816$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."cadence_steps"') AND p.polname = 'cadence_steps_admin_all') THEN
    EXECUTE $q0$DROP POLICY "cadence_steps_admin_all" ON _dormant."cadence_steps"$q0$;
  END IF;
END $d3_816$;
DO $d3_817$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."cadence_steps"') AND p.polname = 'cadence_steps_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "cadence_steps_read_authenticated" ON _dormant."cadence_steps"$q0$;
  END IF;
END $d3_817$;
DO $d3_818$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."cadence_tasks"') AND p.polname = 'cadence_tasks_admin_all') THEN
    EXECUTE $q0$DROP POLICY "cadence_tasks_admin_all" ON _dormant."cadence_tasks"$q0$;
  END IF;
END $d3_818$;
DO $d3_819$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."cadence_tasks"') AND p.polname = 'cadence_tasks_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "cadence_tasks_read_authenticated" ON _dormant."cadence_tasks"$q0$;
  END IF;
END $d3_819$;
DO $d3_820$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."cadences"') AND p.polname = 'cadences_all') THEN
    EXECUTE $q0$DROP POLICY "cadences_all" ON _dormant."cadences"$q0$;
  END IF;
END $d3_820$;
DO $d3_821$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."challenge_progress"') AND p.polname = 'challenge_progress_admin_all') THEN
    EXECUTE $q0$DROP POLICY "challenge_progress_admin_all" ON _dormant."challenge_progress"$q0$;
  END IF;
END $d3_821$;
DO $d3_822$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."challenge_progress"') AND p.polname = 'challenge_progress_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "challenge_progress_read_authenticated" ON _dormant."challenge_progress"$q0$;
  END IF;
END $d3_822$;
DO $d3_823$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."chat_conversations"') AND p.polname = 'chat_conversations_admin_all') THEN
    EXECUTE $q0$DROP POLICY "chat_conversations_admin_all" ON _dormant."chat_conversations"$q0$;
  END IF;
END $d3_823$;
DO $d3_824$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."chat_conversations"') AND p.polname = 'chat_conversations_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "chat_conversations_read_authenticated" ON _dormant."chat_conversations"$q0$;
  END IF;
END $d3_824$;
DO $d3_825$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."chat_messages"') AND p.polname = 'chat_messages_admin_all') THEN
    EXECUTE $q0$DROP POLICY "chat_messages_admin_all" ON _dormant."chat_messages"$q0$;
  END IF;
END $d3_825$;
DO $d3_826$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."chat_messages"') AND p.polname = 'chat_messages_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "chat_messages_read_authenticated" ON _dormant."chat_messages"$q0$;
  END IF;
END $d3_826$;
DO $d3_827$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."circuit_breaker_events"') AND p.polname = 'circuit_breaker_events_admin_all') THEN
    EXECUTE $q0$DROP POLICY "circuit_breaker_events_admin_all" ON _dormant."circuit_breaker_events"$q0$;
  END IF;
END $d3_827$;
DO $d3_828$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."circuit_breaker_events"') AND p.polname = 'circuit_breaker_events_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "circuit_breaker_events_read_authenticated" ON _dormant."circuit_breaker_events"$q0$;
  END IF;
END $d3_828$;
DO $d3_829$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."client_portfolio"') AND p.polname = 'client_portfolio_admin_all') THEN
    EXECUTE $q0$DROP POLICY "client_portfolio_admin_all" ON _dormant."client_portfolio"$q0$;
  END IF;
END $d3_829$;
DO $d3_830$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."client_portfolio"') AND p.polname = 'client_portfolio_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "client_portfolio_read_authenticated" ON _dormant."client_portfolio"$q0$;
  END IF;
END $d3_830$;
DO $d3_831$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."collectible_badges"') AND p.polname = 'badges_all') THEN
    EXECUTE $q0$DROP POLICY "badges_all" ON _dormant."collectible_badges"$q0$;
  END IF;
END $d3_831$;
DO $d3_832$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."competitive_chat_messages"') AND p.polname = 'competitive_chat_messages_admin_all') THEN
    EXECUTE $q0$DROP POLICY "competitive_chat_messages_admin_all" ON _dormant."competitive_chat_messages"$q0$;
  END IF;
END $d3_832$;
DO $d3_833$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."competitive_chat_messages"') AND p.polname = 'competitive_chat_messages_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "competitive_chat_messages_read_authenticated" ON _dormant."competitive_chat_messages"$q0$;
  END IF;
END $d3_833$;
DO $d3_834$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."competitive_seasons"') AND p.polname = 'competitive_seasons_admin_all') THEN
    EXECUTE $q0$DROP POLICY "competitive_seasons_admin_all" ON _dormant."competitive_seasons"$q0$;
  END IF;
END $d3_834$;
DO $d3_835$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."competitive_seasons"') AND p.polname = 'competitive_seasons_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "competitive_seasons_read_authenticated" ON _dormant."competitive_seasons"$q0$;
  END IF;
END $d3_835$;
DO $d3_836$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."daily_challenge_progress"') AND p.polname = 'daily_challenge_progress_admin_all') THEN
    EXECUTE $q0$DROP POLICY "daily_challenge_progress_admin_all" ON _dormant."daily_challenge_progress"$q0$;
  END IF;
END $d3_836$;
DO $d3_837$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."daily_challenge_progress"') AND p.polname = 'daily_challenge_progress_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "daily_challenge_progress_read_authenticated" ON _dormant."daily_challenge_progress"$q0$;
  END IF;
END $d3_837$;
DO $d3_838$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."daily_metrics"') AND p.polname = 'Allow public read access to daily_metrics') THEN
    EXECUTE $q0$DROP POLICY "Allow public read access to daily_metrics" ON _dormant."daily_metrics"$q0$;
  END IF;
END $d3_838$;
DO $d3_839$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."daily_streak_achievements"') AND p.polname = 'daily_streak_achievements_admin_all') THEN
    EXECUTE $q0$DROP POLICY "daily_streak_achievements_admin_all" ON _dormant."daily_streak_achievements"$q0$;
  END IF;
END $d3_839$;
DO $d3_840$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."daily_streak_achievements"') AND p.polname = 'daily_streak_achievements_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "daily_streak_achievements_read_authenticated" ON _dormant."daily_streak_achievements"$q0$;
  END IF;
END $d3_840$;
DO $d3_841$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."demand_forecasts"') AND p.polname = 'demand_forecasts_admin_all') THEN
    EXECUTE $q0$DROP POLICY "demand_forecasts_admin_all" ON _dormant."demand_forecasts"$q0$;
  END IF;
END $d3_841$;
DO $d3_842$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."demand_forecasts"') AND p.polname = 'demand_forecasts_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "demand_forecasts_read_authenticated" ON _dormant."demand_forecasts"$q0$;
  END IF;
END $d3_842$;
DO $d3_843$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."digital_signatures"') AND p.polname = 'digital_signatures_admin_all') THEN
    EXECUTE $q0$DROP POLICY "digital_signatures_admin_all" ON _dormant."digital_signatures"$q0$;
  END IF;
END $d3_843$;
DO $d3_844$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."digital_signatures"') AND p.polname = 'digital_signatures_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "digital_signatures_read_authenticated" ON _dormant."digital_signatures"$q0$;
  END IF;
END $d3_844$;
DO $d3_845$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."document_signers"') AND p.polname = 'document_signers_admin_all') THEN
    EXECUTE $q0$DROP POLICY "document_signers_admin_all" ON _dormant."document_signers"$q0$;
  END IF;
END $d3_845$;
DO $d3_846$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."document_signers"') AND p.polname = 'document_signers_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "document_signers_read_authenticated" ON _dormant."document_signers"$q0$;
  END IF;
END $d3_846$;
DO $d3_847$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."email_tracking_events"') AND p.polname = 'email_tracking_events_admin_all') THEN
    EXECUTE $q0$DROP POLICY "email_tracking_events_admin_all" ON _dormant."email_tracking_events"$q0$;
  END IF;
END $d3_847$;
DO $d3_848$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."email_tracking_events"') AND p.polname = 'email_tracking_events_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "email_tracking_events_read_authenticated" ON _dormant."email_tracking_events"$q0$;
  END IF;
END $d3_848$;
DO $d3_849$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."entity_versions"') AND p.polname = 'Users can view versions') THEN
    EXECUTE $q0$DROP POLICY "Users can view versions" ON _dormant."entity_versions"$q0$;
  END IF;
END $d3_849$;
DO $d3_850$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."feed_comments"') AND p.polname = 'feed_comments_admin_all') THEN
    EXECUTE $q0$DROP POLICY "feed_comments_admin_all" ON _dormant."feed_comments"$q0$;
  END IF;
END $d3_850$;
DO $d3_851$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."feed_comments"') AND p.polname = 'feed_comments_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "feed_comments_read_authenticated" ON _dormant."feed_comments"$q0$;
  END IF;
END $d3_851$;
DO $d3_852$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."feed_reactions"') AND p.polname = 'feed_reactions_admin_all') THEN
    EXECUTE $q0$DROP POLICY "feed_reactions_admin_all" ON _dormant."feed_reactions"$q0$;
  END IF;
END $d3_852$;
DO $d3_853$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."feed_reactions"') AND p.polname = 'feed_reactions_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "feed_reactions_read_authenticated" ON _dormant."feed_reactions"$q0$;
  END IF;
END $d3_853$;
DO $d3_854$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."icp_data"') AND p.polname = 'icp_data_admin_all') THEN
    EXECUTE $q0$DROP POLICY "icp_data_admin_all" ON _dormant."icp_data"$q0$;
  END IF;
END $d3_854$;
DO $d3_855$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."icp_data"') AND p.polname = 'icp_data_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "icp_data_read_authenticated" ON _dormant."icp_data"$q0$;
  END IF;
END $d3_855$;
DO $d3_856$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."inventory_levels"') AND p.polname = 'inventory_levels_admin_all') THEN
    EXECUTE $q0$DROP POLICY "inventory_levels_admin_all" ON _dormant."inventory_levels"$q0$;
  END IF;
END $d3_856$;
DO $d3_857$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."inventory_levels"') AND p.polname = 'inventory_levels_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "inventory_levels_read_authenticated" ON _dormant."inventory_levels"$q0$;
  END IF;
END $d3_857$;
DO $d3_858$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."known_devices"') AND p.polname = 'known_devices_admin_all') THEN
    EXECUTE $q0$DROP POLICY "known_devices_admin_all" ON _dormant."known_devices"$q0$;
  END IF;
END $d3_858$;
DO $d3_859$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."known_devices"') AND p.polname = 'known_devices_self_select') THEN
    EXECUTE $q0$DROP POLICY "known_devices_self_select" ON _dormant."known_devices"$q0$;
  END IF;
END $d3_859$;
DO $d3_860$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."kudos"') AND p.polname = 'kudos_admin_all') THEN
    EXECUTE $q0$DROP POLICY "kudos_admin_all" ON _dormant."kudos"$q0$;
  END IF;
END $d3_860$;
DO $d3_861$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."kudos"') AND p.polname = 'kudos_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "kudos_read_authenticated" ON _dormant."kudos"$q0$;
  END IF;
END $d3_861$;
DO $d3_862$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."lead_routing_log"') AND p.polname = 'lead_routing_log_admin_all') THEN
    EXECUTE $q0$DROP POLICY "lead_routing_log_admin_all" ON _dormant."lead_routing_log"$q0$;
  END IF;
END $d3_862$;
DO $d3_863$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."lead_routing_log"') AND p.polname = 'lead_routing_log_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "lead_routing_log_read_authenticated" ON _dormant."lead_routing_log"$q0$;
  END IF;
END $d3_863$;
DO $d3_864$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."login_alerts"') AND p.polname = 'login_alerts_admin_all') THEN
    EXECUTE $q0$DROP POLICY "login_alerts_admin_all" ON _dormant."login_alerts"$q0$;
  END IF;
END $d3_864$;
DO $d3_865$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."login_alerts"') AND p.polname = 'login_alerts_self_select') THEN
    EXECUTE $q0$DROP POLICY "login_alerts_self_select" ON _dormant."login_alerts"$q0$;
  END IF;
END $d3_865$;
DO $d3_866$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."mfa_verification_attempts"') AND p.polname = 'mfa_verification_attempts_admin_all') THEN
    EXECUTE $q0$DROP POLICY "mfa_verification_attempts_admin_all" ON _dormant."mfa_verification_attempts"$q0$;
  END IF;
END $d3_866$;
DO $d3_867$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."mfa_verification_attempts"') AND p.polname = 'mfa_verification_attempts_self_select') THEN
    EXECUTE $q0$DROP POLICY "mfa_verification_attempts_self_select" ON _dormant."mfa_verification_attempts"$q0$;
  END IF;
END $d3_867$;
DO $d3_868$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."objections_library"') AND p.polname = 'objections_library_admin_all') THEN
    EXECUTE $q0$DROP POLICY "objections_library_admin_all" ON _dormant."objections_library"$q0$;
  END IF;
END $d3_868$;
DO $d3_869$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."objections_library"') AND p.polname = 'objections_library_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "objections_library_read_authenticated" ON _dormant."objections_library"$q0$;
  END IF;
END $d3_869$;
DO $d3_870$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."performance_bets"') AND p.polname = 'performance_bets_admin_all') THEN
    EXECUTE $q0$DROP POLICY "performance_bets_admin_all" ON _dormant."performance_bets"$q0$;
  END IF;
END $d3_870$;
DO $d3_871$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."performance_bets"') AND p.polname = 'performance_bets_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "performance_bets_read_authenticated" ON _dormant."performance_bets"$q0$;
  END IF;
END $d3_871$;
DO $d3_872$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."playbook_items"') AND p.polname = 'playbook_items_admin_all') THEN
    EXECUTE $q0$DROP POLICY "playbook_items_admin_all" ON _dormant."playbook_items"$q0$;
  END IF;
END $d3_872$;
DO $d3_873$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."playbook_items"') AND p.polname = 'playbook_items_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "playbook_items_read_authenticated" ON _dormant."playbook_items"$q0$;
  END IF;
END $d3_873$;
DO $d3_874$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."playbook_progress"') AND p.polname = 'playbook_progress_admin_all') THEN
    EXECUTE $q0$DROP POLICY "playbook_progress_admin_all" ON _dormant."playbook_progress"$q0$;
  END IF;
END $d3_874$;
DO $d3_875$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."playbook_progress"') AND p.polname = 'playbook_progress_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "playbook_progress_read_authenticated" ON _dormant."playbook_progress"$q0$;
  END IF;
END $d3_875$;
DO $d3_876$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."playbooks"') AND p.polname = 'playbooks_all') THEN
    EXECUTE $q0$DROP POLICY "playbooks_all" ON _dormant."playbooks"$q0$;
  END IF;
END $d3_876$;
DO $d3_877$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."price_alerts"') AND p.polname = 'price_alerts_admin_all') THEN
    EXECUTE $q0$DROP POLICY "price_alerts_admin_all" ON _dormant."price_alerts"$q0$;
  END IF;
END $d3_877$;
DO $d3_878$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."price_alerts"') AND p.polname = 'price_alerts_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "price_alerts_read_authenticated" ON _dormant."price_alerts"$q0$;
  END IF;
END $d3_878$;
DO $d3_879$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."price_history"') AND p.polname = 'price_history_admin_all') THEN
    EXECUTE $q0$DROP POLICY "price_history_admin_all" ON _dormant."price_history"$q0$;
  END IF;
END $d3_879$;
DO $d3_880$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."price_history"') AND p.polname = 'price_history_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "price_history_read_authenticated" ON _dormant."price_history"$q0$;
  END IF;
END $d3_880$;
DO $d3_881$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."prize_wheel_spins"') AND p.polname = 'prize_wheel_spins_admin_all') THEN
    EXECUTE $q0$DROP POLICY "prize_wheel_spins_admin_all" ON _dormant."prize_wheel_spins"$q0$;
  END IF;
END $d3_881$;
DO $d3_882$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."prize_wheel_spins"') AND p.polname = 'prize_wheel_spins_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "prize_wheel_spins_read_authenticated" ON _dormant."prize_wheel_spins"$q0$;
  END IF;
END $d3_882$;
DO $d3_883$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."progressive_goals"') AND p.polname = 'progressive_goals_admin_all') THEN
    EXECUTE $q0$DROP POLICY "progressive_goals_admin_all" ON _dormant."progressive_goals"$q0$;
  END IF;
END $d3_883$;
DO $d3_884$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."progressive_goals"') AND p.polname = 'progressive_goals_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "progressive_goals_read_authenticated" ON _dormant."progressive_goals"$q0$;
  END IF;
END $d3_884$;
DO $d3_885$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."prospect_cadences"') AND p.polname = 'prospect_cadences_admin_all') THEN
    EXECUTE $q0$DROP POLICY "prospect_cadences_admin_all" ON _dormant."prospect_cadences"$q0$;
  END IF;
END $d3_885$;
DO $d3_886$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."prospect_cadences"') AND p.polname = 'prospect_cadences_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "prospect_cadences_read_authenticated" ON _dormant."prospect_cadences"$q0$;
  END IF;
END $d3_886$;
DO $d3_887$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."quote_sync_logs"') AND p.polname = 'quote_sync_logs_admin_all') THEN
    EXECUTE $q0$DROP POLICY "quote_sync_logs_admin_all" ON _dormant."quote_sync_logs"$q0$;
  END IF;
END $d3_887$;
DO $d3_888$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."quote_sync_logs"') AND p.polname = 'quote_sync_logs_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "quote_sync_logs_read_authenticated" ON _dormant."quote_sync_logs"$q0$;
  END IF;
END $d3_888$;
DO $d3_889$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."quotes"') AND p.polname = 'quotes_admin_all') THEN
    EXECUTE $q0$DROP POLICY "quotes_admin_all" ON _dormant."quotes"$q0$;
  END IF;
END $d3_889$;
DO $d3_890$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."quotes"') AND p.polname = 'quotes_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "quotes_read_authenticated" ON _dormant."quotes"$q0$;
  END IF;
END $d3_890$;
DO $d3_891$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."rank_change_notifications"') AND p.polname = 'rank_change_notifications_admin_all') THEN
    EXECUTE $q0$DROP POLICY "rank_change_notifications_admin_all" ON _dormant."rank_change_notifications"$q0$;
  END IF;
END $d3_891$;
DO $d3_892$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."rank_change_notifications"') AND p.polname = 'rank_change_notifications_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "rank_change_notifications_read_authenticated" ON _dormant."rank_change_notifications"$q0$;
  END IF;
END $d3_892$;
DO $d3_893$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."reauthentication_requests"') AND p.polname = 'reauthentication_requests_admin_all') THEN
    EXECUTE $q0$DROP POLICY "reauthentication_requests_admin_all" ON _dormant."reauthentication_requests"$q0$;
  END IF;
END $d3_893$;
DO $d3_894$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."reauthentication_requests"') AND p.polname = 'reauthentication_requests_self_select') THEN
    EXECUTE $q0$DROP POLICY "reauthentication_requests_self_select" ON _dormant."reauthentication_requests"$q0$;
  END IF;
END $d3_894$;
DO $d3_895$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_battles"') AND p.polname = 'sales_battles_admin_all') THEN
    EXECUTE $q0$DROP POLICY "sales_battles_admin_all" ON _dormant."sales_battles"$q0$;
  END IF;
END $d3_895$;
DO $d3_896$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_battles"') AND p.polname = 'sales_battles_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "sales_battles_read_authenticated" ON _dormant."sales_battles"$q0$;
  END IF;
END $d3_896$;
DO $d3_897$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_streaks"') AND p.polname = 'sales_streaks_admin_all') THEN
    EXECUTE $q0$DROP POLICY "sales_streaks_admin_all" ON _dormant."sales_streaks"$q0$;
  END IF;
END $d3_897$;
DO $d3_898$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_streaks"') AND p.polname = 'sales_streaks_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "sales_streaks_read_authenticated" ON _dormant."sales_streaks"$q0$;
  END IF;
END $d3_898$;
DO $d3_899$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_territories"') AND p.polname = 'sales_territories_admin_all') THEN
    EXECUTE $q0$DROP POLICY "sales_territories_admin_all" ON _dormant."sales_territories"$q0$;
  END IF;
END $d3_899$;
DO $d3_900$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sales_territories"') AND p.polname = 'sales_territories_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "sales_territories_read_authenticated" ON _dormant."sales_territories"$q0$;
  END IF;
END $d3_900$;
DO $d3_901$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."salesperson_badges"') AND p.polname = 'salesperson_badges_admin_all') THEN
    EXECUTE $q0$DROP POLICY "salesperson_badges_admin_all" ON _dormant."salesperson_badges"$q0$;
  END IF;
END $d3_901$;
DO $d3_902$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."salesperson_badges"') AND p.polname = 'salesperson_badges_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "salesperson_badges_read_authenticated" ON _dormant."salesperson_badges"$q0$;
  END IF;
END $d3_902$;
DO $d3_903$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."salesperson_leagues"') AND p.polname = 'salesperson_leagues_admin_all') THEN
    EXECUTE $q0$DROP POLICY "salesperson_leagues_admin_all" ON _dormant."salesperson_leagues"$q0$;
  END IF;
END $d3_903$;
DO $d3_904$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."salesperson_leagues"') AND p.polname = 'salesperson_leagues_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "salesperson_leagues_read_authenticated" ON _dormant."salesperson_leagues"$q0$;
  END IF;
END $d3_904$;
DO $d3_905$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."security_alert_history"') AND p.polname = 'security_alert_history_admin_all') THEN
    EXECUTE $q0$DROP POLICY "security_alert_history_admin_all" ON _dormant."security_alert_history"$q0$;
  END IF;
END $d3_905$;
DO $d3_906$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."security_alert_history"') AND p.polname = 'security_alert_history_self_select') THEN
    EXECUTE $q0$DROP POLICY "security_alert_history_self_select" ON _dormant."security_alert_history"$q0$;
  END IF;
END $d3_906$;
DO $d3_907$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."security_alert_settings"') AND p.polname = 'security_alert_settings_admin_all') THEN
    EXECUTE $q0$DROP POLICY "security_alert_settings_admin_all" ON _dormant."security_alert_settings"$q0$;
  END IF;
END $d3_907$;
DO $d3_908$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."security_alert_settings"') AND p.polname = 'security_alert_settings_self_select') THEN
    EXECUTE $q0$DROP POLICY "security_alert_settings_self_select" ON _dormant."security_alert_settings"$q0$;
  END IF;
END $d3_908$;
DO $d3_909$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sms_verification_codes"') AND p.polname = 'sms_verification_codes_admin_all') THEN
    EXECUTE $q0$DROP POLICY "sms_verification_codes_admin_all" ON _dormant."sms_verification_codes"$q0$;
  END IF;
END $d3_909$;
DO $d3_910$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."sms_verification_codes"') AND p.polname = 'sms_verification_codes_self_select') THEN
    EXECUTE $q0$DROP POLICY "sms_verification_codes_self_select" ON _dormant."sms_verification_codes"$q0$;
  END IF;
END $d3_910$;
DO $d3_911$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."stock_movements"') AND p.polname = 'stock_movements_admin_all') THEN
    EXECUTE $q0$DROP POLICY "stock_movements_admin_all" ON _dormant."stock_movements"$q0$;
  END IF;
END $d3_911$;
DO $d3_912$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."stock_movements"') AND p.polname = 'stock_movements_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "stock_movements_read_authenticated" ON _dormant."stock_movements"$q0$;
  END IF;
END $d3_912$;
DO $d3_913$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_order_items"') AND p.polname = 'supplier_order_items_admin_all') THEN
    EXECUTE $q0$DROP POLICY "supplier_order_items_admin_all" ON _dormant."supplier_order_items"$q0$;
  END IF;
END $d3_913$;
DO $d3_914$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_order_items"') AND p.polname = 'supplier_order_items_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "supplier_order_items_read_authenticated" ON _dormant."supplier_order_items"$q0$;
  END IF;
END $d3_914$;
DO $d3_915$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_orders"') AND p.polname = 'supplier_orders_admin_all') THEN
    EXECUTE $q0$DROP POLICY "supplier_orders_admin_all" ON _dormant."supplier_orders"$q0$;
  END IF;
END $d3_915$;
DO $d3_916$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_orders"') AND p.polname = 'supplier_orders_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "supplier_orders_read_authenticated" ON _dormant."supplier_orders"$q0$;
  END IF;
END $d3_916$;
DO $d3_917$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_products"') AND p.polname = 'supplier_products_admin_all') THEN
    EXECUTE $q0$DROP POLICY "supplier_products_admin_all" ON _dormant."supplier_products"$q0$;
  END IF;
END $d3_917$;
DO $d3_918$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_products"') AND p.polname = 'supplier_products_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "supplier_products_read_authenticated" ON _dormant."supplier_products"$q0$;
  END IF;
END $d3_918$;
DO $d3_919$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_risk_assessments"') AND p.polname = 'supplier_risk_assessments_admin_all') THEN
    EXECUTE $q0$DROP POLICY "supplier_risk_assessments_admin_all" ON _dormant."supplier_risk_assessments"$q0$;
  END IF;
END $d3_919$;
DO $d3_920$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."supplier_risk_assessments"') AND p.polname = 'supplier_risk_assessments_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "supplier_risk_assessments_read_authenticated" ON _dormant."supplier_risk_assessments"$q0$;
  END IF;
END $d3_920$;
DO $d3_921$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."team_closers"') AND p.polname = 'team_closers_all') THEN
    EXECUTE $q0$DROP POLICY "team_closers_all" ON _dormant."team_closers"$q0$;
  END IF;
END $d3_921$;
DO $d3_922$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."team_closers"') AND p.polname = 'team_closers_select') THEN
    EXECUTE $q0$DROP POLICY "team_closers_select" ON _dormant."team_closers"$q0$;
  END IF;
END $d3_922$;
DO $d3_923$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."teams"') AND p.polname = 'teams_all') THEN
    EXECUTE $q0$DROP POLICY "teams_all" ON _dormant."teams"$q0$;
  END IF;
END $d3_923$;
DO $d3_924$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."teams"') AND p.polname = 'teams_select') THEN
    EXECUTE $q0$DROP POLICY "teams_select" ON _dormant."teams"$q0$;
  END IF;
END $d3_924$;
DO $d3_925$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."territory_history"') AND p.polname = 'territory_history_admin_all') THEN
    EXECUTE $q0$DROP POLICY "territory_history_admin_all" ON _dormant."territory_history"$q0$;
  END IF;
END $d3_925$;
DO $d3_926$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."territory_history"') AND p.polname = 'territory_history_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "territory_history_read_authenticated" ON _dormant."territory_history"$q0$;
  END IF;
END $d3_926$;
DO $d3_927$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournament_matches"') AND p.polname = 'tournament_matches_admin_all') THEN
    EXECUTE $q0$DROP POLICY "tournament_matches_admin_all" ON _dormant."tournament_matches"$q0$;
  END IF;
END $d3_927$;
DO $d3_928$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournament_matches"') AND p.polname = 'tournament_matches_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "tournament_matches_read_authenticated" ON _dormant."tournament_matches"$q0$;
  END IF;
END $d3_928$;
DO $d3_929$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournament_participants"') AND p.polname = 'tournament_participants_admin_all') THEN
    EXECUTE $q0$DROP POLICY "tournament_participants_admin_all" ON _dormant."tournament_participants"$q0$;
  END IF;
END $d3_929$;
DO $d3_930$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournament_participants"') AND p.polname = 'tournament_participants_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "tournament_participants_read_authenticated" ON _dormant."tournament_participants"$q0$;
  END IF;
END $d3_930$;
DO $d3_931$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournaments"') AND p.polname = 'tournaments_admin_all') THEN
    EXECUTE $q0$DROP POLICY "tournaments_admin_all" ON _dormant."tournaments"$q0$;
  END IF;
END $d3_931$;
DO $d3_932$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."tournaments"') AND p.polname = 'tournaments_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "tournaments_read_authenticated" ON _dormant."tournaments"$q0$;
  END IF;
END $d3_932$;
DO $d3_933$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."user_mfa_settings"') AND p.polname = 'user_mfa_settings_admin_all') THEN
    EXECUTE $q0$DROP POLICY "user_mfa_settings_admin_all" ON _dormant."user_mfa_settings"$q0$;
  END IF;
END $d3_933$;
DO $d3_934$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."user_mfa_settings"') AND p.polname = 'user_mfa_settings_self_select') THEN
    EXECUTE $q0$DROP POLICY "user_mfa_settings_self_select" ON _dormant."user_mfa_settings"$q0$;
  END IF;
END $d3_934$;
DO $d3_935$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."victory_feed"') AND p.polname = 'victory_all') THEN
    EXECUTE $q0$DROP POLICY "victory_all" ON _dormant."victory_feed"$q0$;
  END IF;
END $d3_935$;
DO $d3_936$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."webauthn_challenges"') AND p.polname = 'webauthn_challenges_admin_all') THEN
    EXECUTE $q0$DROP POLICY "webauthn_challenges_admin_all" ON _dormant."webauthn_challenges"$q0$;
  END IF;
END $d3_936$;
DO $d3_937$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."webauthn_challenges"') AND p.polname = 'webauthn_challenges_self_select') THEN
    EXECUTE $q0$DROP POLICY "webauthn_challenges_self_select" ON _dormant."webauthn_challenges"$q0$;
  END IF;
END $d3_937$;
DO $d3_938$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."weekly_matchups"') AND p.polname = 'weekly_matchups_admin_all') THEN
    EXECUTE $q0$DROP POLICY "weekly_matchups_admin_all" ON _dormant."weekly_matchups"$q0$;
  END IF;
END $d3_938$;
DO $d3_939$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."weekly_matchups"') AND p.polname = 'weekly_matchups_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "weekly_matchups_read_authenticated" ON _dormant."weekly_matchups"$q0$;
  END IF;
END $d3_939$;
DO $d3_940$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."workflow_rules"') AND p.polname = 'workflow_rules_admin_all') THEN
    EXECUTE $q0$DROP POLICY "workflow_rules_admin_all" ON _dormant."workflow_rules"$q0$;
  END IF;
END $d3_940$;
DO $d3_941$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = to_regclass('_dormant."workflow_rules"') AND p.polname = 'workflow_rules_read_authenticated') THEN
    EXECUTE $q0$DROP POLICY "workflow_rules_read_authenticated" ON _dormant."workflow_rules"$q0$;
  END IF;
END $d3_941$;
DO $d3_942$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."access_denied_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'access_denied_logs' AND policyname = 'dormant_deny_all_access_denied_logs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_access_denied_logs" ON _dormant."access_denied_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_access_denied_logs" ON "_dormant"."access_denied_logs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_942$;
DO $d3_943$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."active_power_ups"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'active_power_ups' AND policyname = 'dormant_deny_all_active_power_ups') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_active_power_ups" ON _dormant."active_power_ups"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_active_power_ups" ON "_dormant"."active_power_ups" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_943$;
DO $d3_944$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."active_sessions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'active_sessions' AND policyname = 'dormant_deny_all_active_sessions') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_active_sessions" ON _dormant."active_sessions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_active_sessions" ON "_dormant"."active_sessions" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_944$;
DO $d3_945$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."activity_log"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'activity_log' AND policyname = 'dormant_deny_all_activity_log') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_activity_log" ON _dormant."activity_log"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_activity_log" ON "_dormant"."activity_log" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_945$;
DO $d3_946$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."alert_log"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'alert_log' AND policyname = 'dormant_deny_all_alert_log') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_alert_log" ON _dormant."alert_log"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_alert_log" ON "_dormant"."alert_log" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_946$;
DO $d3_947$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."alertas_inativacao"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'alertas_inativacao' AND policyname = 'dormant_deny_all_alertas_inativacao') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_alertas_inativacao" ON _dormant."alertas_inativacao"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_alertas_inativacao" ON "_dormant"."alertas_inativacao" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_947$;
DO $d3_948$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."api_usage_log"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'api_usage_log' AND policyname = 'dormant_deny_all_api_usage_log') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_api_usage_log" ON _dormant."api_usage_log"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_api_usage_log" ON "_dormant"."api_usage_log" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_948$;
DO $d3_949$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_logs' AND policyname = 'Users can create their own automation logs') IS DISTINCT FROM '(PERMISSIVE,{authenticated},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own automation logs" ON _dormant."automation_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own automation logs" ON "_dormant"."automation_logs" AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_949$;
DO $d3_950$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_logs' AND policyname = 'Users can delete their own automation logs') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own automation logs" ON _dormant."automation_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own automation logs" ON "_dormant"."automation_logs" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_950$;
DO $d3_951$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_logs' AND policyname = 'Users can only update own automation logs') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)","(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can only update own automation logs" ON _dormant."automation_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can only update own automation logs" ON "_dormant"."automation_logs" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_951$;
DO $d3_952$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_logs' AND policyname = 'Users can view their own automation logs') IS DISTINCT FROM '(PERMISSIVE,{authenticated},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own automation logs" ON _dormant."automation_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own automation logs" ON "_dormant"."automation_logs" AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_952$;
DO $d3_953$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_rules"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_rules' AND policyname = 'Users can create their own automation rules') IS DISTINCT FROM '(PERMISSIVE,{authenticated},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own automation rules" ON _dormant."automation_rules"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own automation rules" ON "_dormant"."automation_rules" AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_953$;
DO $d3_954$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_rules"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_rules' AND policyname = 'Users can delete their own automation rules') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own automation rules" ON _dormant."automation_rules"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own automation rules" ON "_dormant"."automation_rules" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_954$;
DO $d3_955$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_rules"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_rules' AND policyname = 'Users can update their own automation rules') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own automation rules" ON _dormant."automation_rules"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own automation rules" ON "_dormant"."automation_rules" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_955$;
DO $d3_956$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."automation_rules"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'automation_rules' AND policyname = 'Users can view their own automation rules') IS DISTINCT FROM '(PERMISSIVE,{authenticated},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own automation rules" ON _dormant."automation_rules"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own automation rules" ON "_dormant"."automation_rules" AS PERMISSIVE FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_956$;
DO $d3_957$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."available_spins"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'available_spins' AND policyname = 'dormant_deny_all_available_spins') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_available_spins" ON _dormant."available_spins"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_available_spins" ON "_dormant"."available_spins" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_957$;
DO $d3_958$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."battle_participants"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'battle_participants' AND policyname = 'dormant_deny_all_battle_participants') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_battle_participants" ON _dormant."battle_participants"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_battle_participants" ON "_dormant"."battle_participants" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_958$;
DO $d3_959$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."bitrix24_sync_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'bitrix24_sync_logs' AND policyname = 'dormant_deny_all_bitrix24_sync_logs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_bitrix24_sync_logs" ON _dormant."bitrix24_sync_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_bitrix24_sync_logs" ON "_dormant"."bitrix24_sync_logs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_959$;
DO $d3_960$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."blocked_ips"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'blocked_ips' AND policyname = 'dormant_deny_all_blocked_ips') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_blocked_ips" ON _dormant."blocked_ips"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_blocked_ips" ON "_dormant"."blocked_ips" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_960$;
DO $d3_961$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cadence_steps"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cadence_steps' AND policyname = 'dormant_deny_all_cadence_steps') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_cadence_steps" ON _dormant."cadence_steps"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_cadence_steps" ON "_dormant"."cadence_steps" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_961$;
DO $d3_962$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cadence_tasks"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cadence_tasks' AND policyname = 'dormant_deny_all_cadence_tasks') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_cadence_tasks" ON _dormant."cadence_tasks"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_cadence_tasks" ON "_dormant"."cadence_tasks" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_962$;
DO $d3_963$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cadences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cadences' AND policyname = 'dormant_deny_all_cadences') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_cadences" ON _dormant."cadences"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_cadences" ON "_dormant"."cadences" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_963$;
DO $d3_964$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."carrier_contacts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'carrier_contacts' AND policyname = 'dormant_deny_all_carrier_contacts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_carrier_contacts" ON _dormant."carrier_contacts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_carrier_contacts" ON "_dormant"."carrier_contacts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_964$;
DO $d3_965$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."challenge_progress"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'challenge_progress' AND policyname = 'dormant_deny_all_challenge_progress') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_challenge_progress" ON _dormant."challenge_progress"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_challenge_progress" ON "_dormant"."challenge_progress" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_965$;
DO $d3_966$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."chat_conversations"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'chat_conversations' AND policyname = 'dormant_deny_all_chat_conversations') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_chat_conversations" ON _dormant."chat_conversations"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_chat_conversations" ON "_dormant"."chat_conversations" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_966$;
DO $d3_967$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."chat_messages"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'chat_messages' AND policyname = 'dormant_deny_all_chat_messages') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_chat_messages" ON _dormant."chat_messages"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_chat_messages" ON "_dormant"."chat_messages" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_967$;
DO $d3_968$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."circuit_breaker_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'circuit_breaker_events' AND policyname = 'dormant_deny_all_circuit_breaker_events') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_circuit_breaker_events" ON _dormant."circuit_breaker_events"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_circuit_breaker_events" ON "_dormant"."circuit_breaker_events" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_968$;
DO $d3_969$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."client_portfolio"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'client_portfolio' AND policyname = 'dormant_deny_all_client_portfolio') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_client_portfolio" ON _dormant."client_portfolio"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_client_portfolio" ON "_dormant"."client_portfolio" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_969$;
DO $d3_970$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."client_values"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'client_values' AND policyname = 'Users can create their own client values') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own client values" ON _dormant."client_values"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own client values" ON "_dormant"."client_values" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_970$;
DO $d3_971$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."client_values"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'client_values' AND policyname = 'Users can delete their own client values') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own client values" ON _dormant."client_values"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own client values" ON "_dormant"."client_values" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_971$;
DO $d3_972$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."client_values"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'client_values' AND policyname = 'Users can update their own client values') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own client values" ON _dormant."client_values"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own client values" ON "_dormant"."client_values" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_972$;
DO $d3_973$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."client_values"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'client_values' AND policyname = 'Users can view their own client values') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own client values" ON _dormant."client_values"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own client values" ON "_dormant"."client_values" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_973$;
DO $d3_974$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cognitive_bias_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can create their own cognitive bias history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own cognitive bias history" ON _dormant."cognitive_bias_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own cognitive bias history" ON "_dormant"."cognitive_bias_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_974$;
DO $d3_975$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cognitive_bias_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can delete their own cognitive bias history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own cognitive bias history" ON _dormant."cognitive_bias_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own cognitive bias history" ON "_dormant"."cognitive_bias_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_975$;
DO $d3_976$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cognitive_bias_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can update their own cognitive_bias_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own cognitive_bias_history" ON _dormant."cognitive_bias_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own cognitive_bias_history" ON "_dormant"."cognitive_bias_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_976$;
DO $d3_977$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cognitive_bias_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cognitive_bias_history' AND policyname = 'Users can view their own cognitive bias history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own cognitive bias history" ON _dormant."cognitive_bias_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own cognitive bias history" ON "_dormant"."cognitive_bias_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_977$;
DO $d3_978$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."cognitive_biases"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'cognitive_biases' AND policyname = 'dormant_deny_all_cognitive_biases') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_cognitive_biases" ON _dormant."cognitive_biases"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_cognitive_biases" ON "_dormant"."cognitive_biases" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_978$;
DO $d3_979$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."collectible_badges"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'collectible_badges' AND policyname = 'dormant_deny_all_collectible_badges') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_collectible_badges" ON _dormant."collectible_badges"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_collectible_badges" ON "_dormant"."collectible_badges" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_979$;
DO $d3_980$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."communication_cadence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'communication_cadence' AND policyname = 'dormant_deny_all_communication_cadence') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_communication_cadence" ON _dormant."communication_cadence"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_communication_cadence" ON "_dormant"."communication_cadence" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_980$;
DO $d3_981$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."communication_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'communication_preferences' AND policyname = 'dormant_deny_all_communication_preferences') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_communication_preferences" ON _dormant."communication_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_communication_preferences" ON "_dormant"."communication_preferences" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_981$;
DO $d3_982$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."company_tags"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'company_tags' AND policyname = 'dormant_deny_all_company_tags') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_company_tags" ON _dormant."company_tags"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_company_tags" ON "_dormant"."company_tags" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_982$;
DO $d3_983$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_alerts' AND policyname = 'Users can create their own compatibility alerts') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own compatibility alerts" ON _dormant."compatibility_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own compatibility alerts" ON "_dormant"."compatibility_alerts" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_983$;
DO $d3_984$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_alerts' AND policyname = 'Users can delete their own compatibility alerts') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own compatibility alerts" ON _dormant."compatibility_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own compatibility alerts" ON "_dormant"."compatibility_alerts" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_984$;
DO $d3_985$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_alerts' AND policyname = 'Users can update their own compatibility alerts') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own compatibility alerts" ON _dormant."compatibility_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own compatibility alerts" ON "_dormant"."compatibility_alerts" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_985$;
DO $d3_986$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_alerts' AND policyname = 'Users can view their own compatibility alerts') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own compatibility alerts" ON _dormant."compatibility_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own compatibility alerts" ON "_dormant"."compatibility_alerts" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_986$;
DO $d3_987$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_settings' AND policyname = 'Users can create their own compatibility settings') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own compatibility settings" ON _dormant."compatibility_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own compatibility settings" ON "_dormant"."compatibility_settings" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_987$;
DO $d3_988$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_settings' AND policyname = 'Users can delete their own compatibility_settings') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own compatibility_settings" ON _dormant."compatibility_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own compatibility_settings" ON "_dormant"."compatibility_settings" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_988$;
DO $d3_989$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_settings' AND policyname = 'Users can update their own compatibility settings') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own compatibility settings" ON _dormant."compatibility_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own compatibility settings" ON "_dormant"."compatibility_settings" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_989$;
DO $d3_990$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."compatibility_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'compatibility_settings' AND policyname = 'Users can view their own compatibility settings') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own compatibility settings" ON _dormant."compatibility_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own compatibility settings" ON "_dormant"."compatibility_settings" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_990$;
DO $d3_991$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."competitive_chat_messages"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'competitive_chat_messages' AND policyname = 'dormant_deny_all_competitive_chat_messages') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_competitive_chat_messages" ON _dormant."competitive_chat_messages"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_competitive_chat_messages" ON "_dormant"."competitive_chat_messages" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_991$;
DO $d3_992$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."competitive_seasons"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'competitive_seasons' AND policyname = 'dormant_deny_all_competitive_seasons') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_competitive_seasons" ON _dormant."competitive_seasons"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_competitive_seasons" ON "_dormant"."competitive_seasons" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_992$;
DO $d3_993$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_availability"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_availability' AND policyname = 'dormant_deny_all_contact_availability') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_availability" ON _dormant."contact_availability"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_availability" ON "_dormant"."contact_availability" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_993$;
DO $d3_994$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_cadence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_cadence' AND policyname = 'Users can create their own contact cadence') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own contact cadence" ON _dormant."contact_cadence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own contact cadence" ON "_dormant"."contact_cadence" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_994$;
DO $d3_995$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_cadence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_cadence' AND policyname = 'Users can delete their own contact cadence') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own contact cadence" ON _dormant."contact_cadence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own contact cadence" ON "_dormant"."contact_cadence" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_995$;
DO $d3_996$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_cadence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_cadence' AND policyname = 'Users can update their own contact cadence') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own contact cadence" ON _dormant."contact_cadence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own contact cadence" ON "_dormant"."contact_cadence" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_996$;
DO $d3_997$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_cadence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_cadence' AND policyname = 'Users can view their own contact cadence') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own contact cadence" ON _dormant."contact_cadence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own contact cadence" ON "_dormant"."contact_cadence" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_997$;
DO $d3_998$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_compatibility"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_compatibility' AND policyname = 'dormant_deny_all_contact_compatibility') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_compatibility" ON _dormant."contact_compatibility"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_compatibility" ON "_dormant"."contact_compatibility" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_998$;
DO $d3_999$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_metaprograms"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_metaprograms' AND policyname = 'dormant_deny_all_contact_metaprograms') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_metaprograms" ON _dormant."contact_metaprograms"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_metaprograms" ON "_dormant"."contact_metaprograms" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_999$;
DO $d3_1000$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_preferences' AND policyname = 'Users can create their own contact preferences') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own contact preferences" ON _dormant."contact_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own contact preferences" ON "_dormant"."contact_preferences" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1000$;
DO $d3_1001$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_preferences' AND policyname = 'Users can delete their own contact preferences') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own contact preferences" ON _dormant."contact_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own contact preferences" ON "_dormant"."contact_preferences" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1001$;
DO $d3_1002$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_preferences' AND policyname = 'Users can update their own contact preferences') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own contact preferences" ON _dormant."contact_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own contact preferences" ON "_dormant"."contact_preferences" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1002$;
DO $d3_1003$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_preferences' AND policyname = 'Users can view their own contact preferences') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own contact preferences" ON _dormant."contact_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own contact preferences" ON "_dormant"."contact_preferences" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1003$;
DO $d3_1004$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_relationships"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_relationships' AND policyname = 'dormant_deny_all_contact_relationships') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_relationships" ON _dormant."contact_relationships"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_relationships" ON "_dormant"."contact_relationships" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1004$;
DO $d3_1005$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_relatives"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_relatives' AND policyname = 'Users can delete their own contact_relatives') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own contact_relatives" ON _dormant."contact_relatives"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own contact_relatives" ON "_dormant"."contact_relatives" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1005$;
DO $d3_1006$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_relatives"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_relatives' AND policyname = 'Users can insert their own contact_relatives') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own contact_relatives" ON _dormant."contact_relatives"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own contact_relatives" ON "_dormant"."contact_relatives" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1006$;
DO $d3_1007$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_relatives"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_relatives' AND policyname = 'Users can update their own contact_relatives') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own contact_relatives" ON _dormant."contact_relatives"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own contact_relatives" ON "_dormant"."contact_relatives" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1007$;
DO $d3_1008$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_relatives"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_relatives' AND policyname = 'Users can view their own contact_relatives') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own contact_relatives" ON _dormant."contact_relatives"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own contact_relatives" ON "_dormant"."contact_relatives" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1008$;
DO $d3_1009$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_rfm_scores"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_rfm_scores' AND policyname = 'dormant_deny_all_contact_rfm_scores') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_rfm_scores" ON _dormant."contact_rfm_scores"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_rfm_scores" ON "_dormant"."contact_rfm_scores" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1009$;
DO $d3_1010$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_tags"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_tags' AND policyname = 'dormant_deny_all_contact_tags') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_contact_tags" ON _dormant."contact_tags"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_contact_tags" ON "_dormant"."contact_tags" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1010$;
DO $d3_1011$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_time_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_time_analysis' AND policyname = 'Users can delete their own contact time analysis') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own contact time analysis" ON _dormant."contact_time_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own contact time analysis" ON "_dormant"."contact_time_analysis" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1011$;
DO $d3_1012$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_time_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_time_analysis' AND policyname = 'Users can insert their own contact time analysis') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own contact time analysis" ON _dormant."contact_time_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own contact time analysis" ON "_dormant"."contact_time_analysis" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1012$;
DO $d3_1013$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_time_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_time_analysis' AND policyname = 'Users can update their own contact time analysis') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own contact time analysis" ON _dormant."contact_time_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own contact time analysis" ON "_dormant"."contact_time_analysis" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1013$;
DO $d3_1014$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."contact_time_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'contact_time_analysis' AND policyname = 'Users can view their own contact time analysis') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own contact time analysis" ON _dormant."contact_time_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own contact time analysis" ON "_dormant"."contact_time_analysis" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1014$;
DO $d3_1015$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."custom_field_values"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'custom_field_values' AND policyname = 'dormant_deny_all_custom_field_values') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_custom_field_values" ON _dormant."custom_field_values"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_custom_field_values" ON "_dormant"."custom_field_values" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1015$;
DO $d3_1016$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."custom_fields"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'custom_fields' AND policyname = 'dormant_deny_all_custom_fields') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_custom_fields" ON _dormant."custom_fields"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_custom_fields" ON "_dormant"."custom_fields" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1016$;
DO $d3_1017$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."customer_contacts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'customer_contacts' AND policyname = 'dormant_deny_all_customer_contacts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_customer_contacts" ON _dormant."customer_contacts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_customer_contacts" ON "_dormant"."customer_contacts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1017$;
DO $d3_1018$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."daily_challenge_progress"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'daily_challenge_progress' AND policyname = 'dormant_deny_all_daily_challenge_progress') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_daily_challenge_progress" ON _dormant."daily_challenge_progress"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_daily_challenge_progress" ON "_dormant"."daily_challenge_progress" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1018$;
DO $d3_1019$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."daily_metrics"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'daily_metrics' AND policyname = 'dormant_deny_all_daily_metrics') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_daily_metrics" ON _dormant."daily_metrics"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_daily_metrics" ON "_dormant"."daily_metrics" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1019$;
DO $d3_1020$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."daily_streak_achievements"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'daily_streak_achievements' AND policyname = 'dormant_deny_all_daily_streak_achievements') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_daily_streak_achievements" ON _dormant."daily_streak_achievements"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_daily_streak_achievements" ON "_dormant"."daily_streak_achievements" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1020$;
DO $d3_1021$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."dashboard_layouts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'dashboard_layouts' AND policyname = 'dormant_deny_all_dashboard_layouts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_dashboard_layouts" ON _dormant."dashboard_layouts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_dashboard_layouts" ON "_dormant"."dashboard_layouts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1021$;
DO $d3_1022$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."dashboard_widgets"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'dashboard_widgets' AND policyname = 'dormant_deny_all_dashboard_widgets') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_dashboard_widgets" ON _dormant."dashboard_widgets"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_dashboard_widgets" ON "_dormant"."dashboard_widgets" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1022$;
DO $d3_1023$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."deal_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'deal_history' AND policyname = 'dormant_deny_all_deal_history') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_deal_history" ON _dormant."deal_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_deal_history" ON "_dormant"."deal_history" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1023$;
DO $d3_1024$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."deal_products"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'deal_products' AND policyname = 'dormant_deny_all_deal_products') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_deal_products" ON _dormant."deal_products"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_deal_products" ON "_dormant"."deal_products" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1024$;
DO $d3_1025$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."deal_products_catalog"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'deal_products_catalog' AND policyname = 'dormant_deny_all_deal_products_catalog') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_deal_products_catalog" ON _dormant."deal_products_catalog"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_deal_products_catalog" ON "_dormant"."deal_products_catalog" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1025$;
DO $d3_1026$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."deals"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'deals' AND policyname = 'dormant_deny_all_deals') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_deals" ON _dormant."deals"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_deals" ON "_dormant"."deals" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1026$;
DO $d3_1027$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."decision_criteria"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'decision_criteria' AND policyname = 'dormant_deny_all_decision_criteria') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_decision_criteria" ON _dormant."decision_criteria"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_decision_criteria" ON "_dormant"."decision_criteria" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1027$;
DO $d3_1028$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."demand_forecasts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'demand_forecasts' AND policyname = 'dormant_deny_all_demand_forecasts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_demand_forecasts" ON _dormant."demand_forecasts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_demand_forecasts" ON "_dormant"."demand_forecasts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1028$;
DO $d3_1029$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."digital_signatures"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'digital_signatures' AND policyname = 'dormant_deny_all_digital_signatures') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_digital_signatures" ON _dormant."digital_signatures"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_digital_signatures" ON "_dormant"."digital_signatures" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1029$;
DO $d3_1030$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_analysis_history' AND policyname = 'Users can create their own DISC analysis') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own DISC analysis" ON _dormant."disc_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own DISC analysis" ON "_dormant"."disc_analysis_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1030$;
DO $d3_1031$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_analysis_history' AND policyname = 'Users can delete their own DISC analysis') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own DISC analysis" ON _dormant."disc_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own DISC analysis" ON "_dormant"."disc_analysis_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1031$;
DO $d3_1032$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_analysis_history' AND policyname = 'Users can update their own disc_analysis_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own disc_analysis_history" ON _dormant."disc_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own disc_analysis_history" ON "_dormant"."disc_analysis_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1032$;
DO $d3_1033$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_analysis_history' AND policyname = 'Users can view their own DISC analysis history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own DISC analysis history" ON _dormant."disc_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own DISC analysis history" ON "_dormant"."disc_analysis_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1033$;
DO $d3_1034$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_communication_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_communication_logs' AND policyname = 'Users can create their own DISC communication logs') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own DISC communication logs" ON _dormant."disc_communication_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own DISC communication logs" ON "_dormant"."disc_communication_logs" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1034$;
DO $d3_1035$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_communication_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_communication_logs' AND policyname = 'Users can delete their own disc_communication_logs') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own disc_communication_logs" ON _dormant."disc_communication_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own disc_communication_logs" ON "_dormant"."disc_communication_logs" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1035$;
DO $d3_1036$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_communication_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_communication_logs' AND policyname = 'Users can update their own DISC communication logs') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own DISC communication logs" ON _dormant."disc_communication_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own DISC communication logs" ON "_dormant"."disc_communication_logs" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1036$;
DO $d3_1037$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_communication_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_communication_logs' AND policyname = 'Users can view their own DISC communication logs') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own DISC communication logs" ON _dormant."disc_communication_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own DISC communication logs" ON "_dormant"."disc_communication_logs" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1037$;
DO $d3_1038$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_compatibility"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_compatibility' AND policyname = 'dormant_deny_all_disc_compatibility') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_disc_compatibility" ON _dormant."disc_compatibility"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_disc_compatibility" ON "_dormant"."disc_compatibility" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1038$;
DO $d3_1039$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_conversion_metrics"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_conversion_metrics' AND policyname = 'Users can manage their own DISC conversion metrics') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can manage their own DISC conversion metrics" ON _dormant."disc_conversion_metrics"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can manage their own DISC conversion metrics" ON "_dormant"."disc_conversion_metrics" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1039$;
DO $d3_1040$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_interaction_signals"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_interaction_signals' AND policyname = 'dormant_deny_all_disc_interaction_signals') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_disc_interaction_signals" ON _dormant."disc_interaction_signals"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_disc_interaction_signals" ON "_dormant"."disc_interaction_signals" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1040$;
DO $d3_1041$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."disc_questions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'disc_questions' AND policyname = 'dormant_deny_all_disc_questions') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_disc_questions" ON _dormant."disc_questions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_disc_questions" ON "_dormant"."disc_questions" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1041$;
DO $d3_1042$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."document_signers"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'document_signers' AND policyname = 'dormant_deny_all_document_signers') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_document_signers" ON _dormant."document_signers"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_document_signers" ON "_dormant"."document_signers" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1042$;
DO $d3_1043$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."email_tracking_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'email_tracking_events' AND policyname = 'dormant_deny_all_email_tracking_events') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_email_tracking_events" ON _dormant."email_tracking_events"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_email_tracking_events" ON "_dormant"."email_tracking_events" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1043$;
DO $d3_1044$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_anchors"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_anchors' AND policyname = 'dormant_deny_all_emotional_anchors') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_emotional_anchors" ON _dormant."emotional_anchors"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_emotional_anchors" ON "_dormant"."emotional_anchors" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1044$;
DO $d3_1045$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_states"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_states' AND policyname = 'dormant_deny_all_emotional_states') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_emotional_states" ON _dormant."emotional_states"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_emotional_states" ON "_dormant"."emotional_states" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1045$;
DO $d3_1046$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_states_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_states_history' AND policyname = 'Users can create their own emotional states history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own emotional states history" ON _dormant."emotional_states_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own emotional states history" ON "_dormant"."emotional_states_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1046$;
DO $d3_1047$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_states_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_states_history' AND policyname = 'Users can delete their own emotional states history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own emotional states history" ON _dormant."emotional_states_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own emotional states history" ON "_dormant"."emotional_states_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1047$;
DO $d3_1048$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_states_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_states_history' AND policyname = 'Users can update their own emotional_states_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own emotional_states_history" ON _dormant."emotional_states_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own emotional_states_history" ON "_dormant"."emotional_states_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1048$;
DO $d3_1049$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."emotional_states_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'emotional_states_history' AND policyname = 'Users can view their own emotional states history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own emotional states history" ON _dormant."emotional_states_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own emotional states history" ON "_dormant"."emotional_states_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1049$;
DO $d3_1050$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."entity_versions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'entity_versions' AND policyname = 'dormant_deny_all_entity_versions') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_entity_versions" ON _dormant."entity_versions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_entity_versions" ON "_dormant"."entity_versions" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1050$;
DO $d3_1051$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."eq_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'eq_analysis_history' AND policyname = 'Users can create their own EQ analysis history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own EQ analysis history" ON _dormant."eq_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own EQ analysis history" ON "_dormant"."eq_analysis_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1051$;
DO $d3_1052$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."eq_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'eq_analysis_history' AND policyname = 'Users can delete their own EQ analysis history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own EQ analysis history" ON _dormant."eq_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own EQ analysis history" ON "_dormant"."eq_analysis_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1052$;
DO $d3_1053$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."eq_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'eq_analysis_history' AND policyname = 'Users can update their own eq_analysis_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own eq_analysis_history" ON _dormant."eq_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own eq_analysis_history" ON "_dormant"."eq_analysis_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1053$;
DO $d3_1054$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."eq_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'eq_analysis_history' AND policyname = 'Users can view their own EQ analysis history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own EQ analysis history" ON _dormant."eq_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own EQ analysis history" ON "_dormant"."eq_analysis_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1054$;
DO $d3_1055$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."eq_pillar_details"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'eq_pillar_details' AND policyname = 'dormant_deny_all_eq_pillar_details') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_eq_pillar_details" ON _dormant."eq_pillar_details"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_eq_pillar_details" ON "_dormant"."eq_pillar_details" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1055$;
DO $d3_1056$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."favorite_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'favorite_templates' AND policyname = 'Users can delete their own favorites') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own favorites" ON _dormant."favorite_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own favorites" ON "_dormant"."favorite_templates" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1056$;
DO $d3_1057$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."favorite_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'favorite_templates' AND policyname = 'Users can insert their own favorites') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own favorites" ON _dormant."favorite_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own favorites" ON "_dormant"."favorite_templates" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1057$;
DO $d3_1058$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."favorite_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'favorite_templates' AND policyname = 'Users can view their own favorites') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own favorites" ON _dormant."favorite_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own favorites" ON "_dormant"."favorite_templates" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1058$;
DO $d3_1059$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."feed_comments"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'feed_comments' AND policyname = 'dormant_deny_all_feed_comments') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_feed_comments" ON _dormant."feed_comments"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_feed_comments" ON "_dormant"."feed_comments" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1059$;
DO $d3_1060$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."feed_reactions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'feed_reactions' AND policyname = 'dormant_deny_all_feed_reactions') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_feed_reactions" ON _dormant."feed_reactions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_feed_reactions" ON "_dormant"."feed_reactions" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1060$;
DO $d3_1061$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."health_alert_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'health_alert_settings' AND policyname = 'Users can create their own health settings') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own health settings" ON _dormant."health_alert_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own health settings" ON "_dormant"."health_alert_settings" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1061$;
DO $d3_1062$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."health_alert_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'health_alert_settings' AND policyname = 'Users can delete their own health_alert_settings') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own health_alert_settings" ON _dormant."health_alert_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own health_alert_settings" ON "_dormant"."health_alert_settings" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1062$;
DO $d3_1063$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."health_alert_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'health_alert_settings' AND policyname = 'Users can update their own health settings') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own health settings" ON _dormant."health_alert_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own health settings" ON "_dormant"."health_alert_settings" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1063$;
DO $d3_1064$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."health_alert_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'health_alert_settings' AND policyname = 'Users can view their own health settings') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own health settings" ON _dormant."health_alert_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own health settings" ON "_dormant"."health_alert_settings" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1064$;
DO $d3_1065$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."health_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'health_alerts' AND policyname = 'dormant_deny_all_health_alerts') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_health_alerts" ON _dormant."health_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_health_alerts" ON "_dormant"."health_alerts" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1065$;
DO $d3_1066$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."hidden_objections"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'hidden_objections' AND policyname = 'Users can create their own hidden objections') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own hidden objections" ON _dormant."hidden_objections"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own hidden objections" ON "_dormant"."hidden_objections" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1066$;
DO $d3_1067$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."hidden_objections"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'hidden_objections' AND policyname = 'Users can delete their own hidden objections') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own hidden objections" ON _dormant."hidden_objections"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own hidden objections" ON "_dormant"."hidden_objections" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1067$;
DO $d3_1068$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."hidden_objections"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'hidden_objections' AND policyname = 'Users can update their own hidden objections') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own hidden objections" ON _dormant."hidden_objections"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own hidden objections" ON "_dormant"."hidden_objections" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1068$;
DO $d3_1069$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."hidden_objections"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'hidden_objections' AND policyname = 'Users can view their own hidden objections') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own hidden objections" ON _dormant."hidden_objections"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own hidden objections" ON "_dormant"."hidden_objections" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1069$;
DO $d3_1070$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."icp_data"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'icp_data' AND policyname = 'dormant_deny_all_icp_data') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_icp_data" ON _dormant."icp_data"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_icp_data" ON "_dormant"."icp_data" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1070$;
DO $d3_1071$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."inactivity_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'inactivity_alerts' AND policyname = 'dashboard_alert_owner_select') IS DISTINCT FROM '(PERMISSIVE,{authenticated},SELECT,"(((contact_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((contact_id IS NULL) OR (EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = inactivity_alerts.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = inactivity_alerts.company_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))))",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dashboard_alert_owner_select" ON _dormant."inactivity_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "dashboard_alert_owner_select" ON "_dormant"."inactivity_alerts" AS PERMISSIVE FOR SELECT TO authenticated USING ((((contact_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((contact_id IS NULL) OR (EXISTS ( SELECT 1
   FROM contacts c
  WHERE ((c.id = inactivity_alerts.contact_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM companies c
  WHERE ((c.id = inactivity_alerts.company_id) AND (c.user_id = auth.uid()) AND (c.deleted_at IS NULL)))))))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1071$;
DO $d3_1072$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."influence_network"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'influence_network' AND policyname = 'dormant_deny_all_influence_network') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_influence_network" ON _dormant."influence_network"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_influence_network" ON "_dormant"."influence_network" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1072$;
DO $d3_1073$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."insights"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'insights' AND policyname = 'dormant_deny_all_insights') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_insights" ON _dormant."insights"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_insights" ON "_dormant"."insights" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1073$;
DO $d3_1074$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."interaction_participants"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'interaction_participants' AND policyname = 'dormant_deny_all_interaction_participants') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_interaction_participants" ON _dormant."interaction_participants"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_interaction_participants" ON "_dormant"."interaction_participants" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1074$;
DO $d3_1075$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."inventory_levels"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'inventory_levels' AND policyname = 'dormant_deny_all_inventory_levels') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_inventory_levels" ON _dormant."inventory_levels"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_inventory_levels" ON "_dormant"."inventory_levels" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1075$;
DO $d3_1076$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."ip_whitelist"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'ip_whitelist' AND policyname = 'dormant_deny_all_ip_whitelist') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_ip_whitelist" ON _dormant."ip_whitelist"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_ip_whitelist" ON "_dormant"."ip_whitelist" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1076$;
DO $d3_1077$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."known_devices"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'known_devices' AND policyname = 'dormant_deny_all_known_devices') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_known_devices" ON _dormant."known_devices"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_known_devices" ON "_dormant"."known_devices" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1077$;
DO $d3_1078$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."kudos"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'kudos' AND policyname = 'dormant_deny_all_kudos') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_kudos" ON _dormant."kudos"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_kudos" ON "_dormant"."kudos" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1078$;
DO $d3_1079$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lead_routing_log"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lead_routing_log' AND policyname = 'dormant_deny_all_lead_routing_log') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_lead_routing_log" ON _dormant."lead_routing_log"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_lead_routing_log" ON "_dormant"."lead_routing_log" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1079$;
DO $d3_1080$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lead_scores"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lead_scores' AND policyname = 'dormant_deny_all_lead_scores') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_lead_scores" ON _dormant."lead_scores"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_lead_scores" ON "_dormant"."lead_scores" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1080$;
DO $d3_1081$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."life_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'life_events' AND policyname = 'dormant_deny_all_life_events') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_life_events" ON _dormant."life_events"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_life_events" ON "_dormant"."life_events" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1081$;
DO $d3_1082$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."login_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'login_alerts' AND policyname = 'dormant_deny_all_login_alerts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_login_alerts" ON _dormant."login_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_login_alerts" ON "_dormant"."login_alerts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1082$;
DO $d3_1083$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."login_attempts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'login_attempts' AND policyname = 'dormant_deny_all_login_attempts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_login_attempts" ON _dormant."login_attempts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_login_attempts" ON "_dormant"."login_attempts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1083$;
DO $d3_1084$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lux_intelligence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lux_intelligence' AND policyname = 'Users can delete their own lux intelligence') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own lux intelligence" ON _dormant."lux_intelligence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own lux intelligence" ON "_dormant"."lux_intelligence" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1084$;
DO $d3_1085$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lux_intelligence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lux_intelligence' AND policyname = 'Users can insert their own lux intelligence') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own lux intelligence" ON _dormant."lux_intelligence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own lux intelligence" ON "_dormant"."lux_intelligence" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1085$;
DO $d3_1086$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lux_intelligence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lux_intelligence' AND policyname = 'Users can update their own lux intelligence') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own lux intelligence" ON _dormant."lux_intelligence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own lux intelligence" ON "_dormant"."lux_intelligence" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1086$;
DO $d3_1087$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."lux_intelligence"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'lux_intelligence' AND policyname = 'Users can view their own lux intelligence') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own lux intelligence" ON _dormant."lux_intelligence"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own lux intelligence" ON "_dormant"."lux_intelligence" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1087$;
DO $d3_1088$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."metaprogram_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can create their own metaprogram analysis') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own metaprogram analysis" ON _dormant."metaprogram_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own metaprogram analysis" ON "_dormant"."metaprogram_analysis" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1088$;
DO $d3_1089$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."metaprogram_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can delete their own metaprogram analysis') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own metaprogram analysis" ON _dormant."metaprogram_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own metaprogram analysis" ON "_dormant"."metaprogram_analysis" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1089$;
DO $d3_1090$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."metaprogram_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can update their own metaprogram_analysis') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own metaprogram_analysis" ON _dormant."metaprogram_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own metaprogram_analysis" ON "_dormant"."metaprogram_analysis" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1090$;
DO $d3_1091$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."metaprogram_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'metaprogram_analysis' AND policyname = 'Users can view their own metaprogram analysis') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own metaprogram analysis" ON _dormant."metaprogram_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own metaprogram analysis" ON "_dormant"."metaprogram_analysis" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1091$;
DO $d3_1092$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."metaprogram_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'metaprogram_templates' AND policyname = 'dormant_deny_all_metaprogram_templates') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_metaprogram_templates" ON _dormant."metaprogram_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_metaprogram_templates" ON "_dormant"."metaprogram_templates" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1092$;
DO $d3_1093$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."mfa_verification_attempts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'mfa_verification_attempts' AND policyname = 'dormant_deny_all_mfa_verification_attempts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_mfa_verification_attempts" ON _dormant."mfa_verification_attempts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_mfa_verification_attempts" ON "_dormant"."mfa_verification_attempts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1093$;
DO $d3_1094$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."notes"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'notes' AND policyname = 'dormant_deny_all_notes') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_notes" ON _dormant."notes"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_notes" ON "_dormant"."notes" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1094$;
DO $d3_1095$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."notification_preferences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'notification_preferences' AND policyname = 'dormant_deny_all_notification_preferences') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_notification_preferences" ON _dormant."notification_preferences"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_notification_preferences" ON "_dormant"."notification_preferences" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1095$;
DO $d3_1096$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."notifications"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'notifications' AND policyname = 'dormant_deny_all_notifications') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_notifications" ON _dormant."notifications"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_notifications" ON "_dormant"."notifications" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1096$;
DO $d3_1097$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."objection_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'objection_templates' AND policyname = 'dormant_deny_all_objection_templates') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_objection_templates" ON _dormant."objection_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_objection_templates" ON "_dormant"."objection_templates" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1097$;
DO $d3_1098$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."objections_library"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'objections_library' AND policyname = 'dormant_deny_all_objections_library') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_objections_library" ON _dormant."objections_library"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_objections_library" ON "_dormant"."objections_library" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1098$;
DO $d3_1099$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."offer_suggestions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'offer_suggestions' AND policyname = 'dormant_deny_all_offer_suggestions') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_offer_suggestions" ON _dormant."offer_suggestions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_offer_suggestions" ON "_dormant"."offer_suggestions" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1099$;
DO $d3_1100$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."password_reset_requests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'password_reset_requests' AND policyname = 'dormant_deny_all_password_reset_requests') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_password_reset_requests" ON _dormant."password_reset_requests"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_password_reset_requests" ON "_dormant"."password_reset_requests" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1100$;
DO $d3_1101$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."performance_bets"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'performance_bets' AND policyname = 'dormant_deny_all_performance_bets') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_performance_bets" ON _dormant."performance_bets"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_performance_bets" ON "_dormant"."performance_bets" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1101$;
DO $d3_1102$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."personalized_message_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'personalized_message_templates' AND policyname = 'dormant_deny_all_personalized_message_templates') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_personalized_message_templates" ON _dormant."personalized_message_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_personalized_message_templates" ON "_dormant"."personalized_message_templates" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1102$;
DO $d3_1103$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."playbook_items"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'playbook_items' AND policyname = 'dormant_deny_all_playbook_items') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_playbook_items" ON _dormant."playbook_items"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_playbook_items" ON "_dormant"."playbook_items" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1103$;
DO $d3_1104$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."playbook_progress"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'playbook_progress' AND policyname = 'dormant_deny_all_playbook_progress') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_playbook_progress" ON _dormant."playbook_progress"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_playbook_progress" ON "_dormant"."playbook_progress" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1104$;
DO $d3_1105$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."playbooks"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'playbooks' AND policyname = 'dormant_deny_all_playbooks') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_playbooks" ON _dormant."playbooks"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_playbooks" ON "_dormant"."playbooks" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1105$;
DO $d3_1106$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."price_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'price_alerts' AND policyname = 'dormant_deny_all_price_alerts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_price_alerts" ON _dormant."price_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_price_alerts" ON "_dormant"."price_alerts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1106$;
DO $d3_1107$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."price_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'price_history' AND policyname = 'dormant_deny_all_price_history') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_price_history" ON _dormant."price_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_price_history" ON "_dormant"."price_history" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1107$;
DO $d3_1108$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."prize_wheel_spins"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'prize_wheel_spins' AND policyname = 'dormant_deny_all_prize_wheel_spins') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_prize_wheel_spins" ON _dormant."prize_wheel_spins"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_prize_wheel_spins" ON "_dormant"."prize_wheel_spins" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1108$;
DO $d3_1109$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."products"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'products' AND policyname = 'dormant_deny_all_products') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_products" ON _dormant."products"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_products" ON "_dormant"."products" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1109$;
DO $d3_1110$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."progressive_goals"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'progressive_goals' AND policyname = 'dormant_deny_all_progressive_goals') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_progressive_goals" ON _dormant."progressive_goals"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_progressive_goals" ON "_dormant"."progressive_goals" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1110$;
DO $d3_1111$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."prospect_cadences"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'prospect_cadences' AND policyname = 'dormant_deny_all_prospect_cadences') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_prospect_cadences" ON _dormant."prospect_cadences"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_prospect_cadences" ON "_dormant"."prospect_cadences" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1111$;
DO $d3_1112$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."purchase_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'purchase_history' AND policyname = 'dormant_deny_all_purchase_history') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_purchase_history" ON _dormant."purchase_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_purchase_history" ON "_dormant"."purchase_history" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1112$;
DO $d3_1113$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."push_subscriptions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'push_subscriptions' AND policyname = 'dormant_deny_all_push_subscriptions') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_push_subscriptions" ON _dormant."push_subscriptions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_push_subscriptions" ON "_dormant"."push_subscriptions" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1113$;
DO $d3_1114$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."quote_sync_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'quote_sync_logs' AND policyname = 'dormant_deny_all_quote_sync_logs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_quote_sync_logs" ON _dormant."quote_sync_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_quote_sync_logs" ON "_dormant"."quote_sync_logs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1114$;
DO $d3_1115$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."quotes"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'quotes' AND policyname = 'dormant_deny_all_quotes') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_quotes" ON _dormant."quotes"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_quotes" ON "_dormant"."quotes" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1115$;
DO $d3_1116$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rank_change_notifications"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rank_change_notifications' AND policyname = 'dormant_deny_all_rank_change_notifications') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_rank_change_notifications" ON _dormant."rank_change_notifications"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_rank_change_notifications" ON "_dormant"."rank_change_notifications" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1116$;
DO $d3_1117$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rate_limit_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rate_limit_logs' AND policyname = 'dormant_deny_all_rate_limit_logs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_rate_limit_logs" ON _dormant."rate_limit_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_rate_limit_logs" ON "_dormant"."rate_limit_logs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1117$;
DO $d3_1118$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rate_limit_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rate_limit_settings' AND policyname = 'dormant_deny_all_rate_limit_settings') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_rate_limit_settings" ON _dormant."rate_limit_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_rate_limit_settings" ON "_dormant"."rate_limit_settings" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1118$;
DO $d3_1119$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."reauthentication_requests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'reauthentication_requests' AND policyname = 'dormant_deny_all_reauthentication_requests') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_reauthentication_requests" ON _dormant."reauthentication_requests"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_reauthentication_requests" ON "_dormant"."reauthentication_requests" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1119$;
DO $d3_1120$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rfm_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rfm_analysis' AND policyname = 'Users can manage their own RFM analysis') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can manage their own RFM analysis" ON _dormant."rfm_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can manage their own RFM analysis" ON "_dormant"."rfm_analysis" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1120$;
DO $d3_1121$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rfm_calculations"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rfm_calculations' AND policyname = 'dormant_deny_all_rfm_calculations') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_rfm_calculations" ON _dormant."rfm_calculations"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_rfm_calculations" ON "_dormant"."rfm_calculations" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1121$;
DO $d3_1122$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rfm_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rfm_history' AND policyname = 'dormant_deny_all_rfm_history') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_rfm_history" ON _dormant."rfm_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_rfm_history" ON "_dormant"."rfm_history" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1122$;
DO $d3_1123$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."rfm_metrics"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'rfm_metrics' AND policyname = 'Users can view their RFM metrics') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their RFM metrics" ON _dormant."rfm_metrics"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their RFM metrics" ON "_dormant"."rfm_metrics" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1123$;
DO $d3_1124$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sales_battles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sales_battles' AND policyname = 'dormant_deny_all_sales_battles') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sales_battles" ON _dormant."sales_battles"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sales_battles" ON "_dormant"."sales_battles" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1124$;
DO $d3_1125$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sales_goals"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sales_goals' AND policyname = 'dormant_deny_all_sales_goals') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sales_goals" ON _dormant."sales_goals"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sales_goals" ON "_dormant"."sales_goals" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1125$;
DO $d3_1126$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sales_streaks"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sales_streaks' AND policyname = 'dormant_deny_all_sales_streaks') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sales_streaks" ON _dormant."sales_streaks"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sales_streaks" ON "_dormant"."sales_streaks" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1126$;
DO $d3_1127$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sales_territories"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sales_territories' AND policyname = 'dormant_deny_all_sales_territories') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sales_territories" ON _dormant."sales_territories"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sales_territories" ON "_dormant"."sales_territories" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1127$;
DO $d3_1128$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."salesperson_badges"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'salesperson_badges' AND policyname = 'dormant_deny_all_salesperson_badges') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_salesperson_badges" ON _dormant."salesperson_badges"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_salesperson_badges" ON "_dormant"."salesperson_badges" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1128$;
DO $d3_1129$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."salesperson_leagues"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'salesperson_leagues' AND policyname = 'dormant_deny_all_salesperson_leagues') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_salesperson_leagues" ON _dormant."salesperson_leagues"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_salesperson_leagues" ON "_dormant"."salesperson_leagues" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1129$;
DO $d3_1130$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."saved_filters"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'saved_filters' AND policyname = 'Users can delete own filters') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete own filters" ON _dormant."saved_filters"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete own filters" ON "_dormant"."saved_filters" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1130$;
DO $d3_1131$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."saved_filters"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'saved_filters' AND policyname = 'Users can insert own filters') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert own filters" ON _dormant."saved_filters"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert own filters" ON "_dormant"."saved_filters" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1131$;
DO $d3_1132$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."saved_filters"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'saved_filters' AND policyname = 'Users can update own filters') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)","(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update own filters" ON _dormant."saved_filters"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update own filters" ON "_dormant"."saved_filters" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1132$;
DO $d3_1133$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."saved_filters"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'saved_filters' AND policyname = 'Users can view own filters') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view own filters" ON _dormant."saved_filters"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view own filters" ON "_dormant"."saved_filters" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1133$;
DO $d3_1134$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."score_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'score_history' AND policyname = 'Users can delete their own score history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own score history" ON _dormant."score_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own score history" ON "_dormant"."score_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1134$;
DO $d3_1135$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."score_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'score_history' AND policyname = 'Users can insert their own score history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own score history" ON _dormant."score_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own score history" ON "_dormant"."score_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1135$;
DO $d3_1136$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."score_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'score_history' AND policyname = 'Users can update their own score_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own score_history" ON _dormant."score_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own score_history" ON "_dormant"."score_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1136$;
DO $d3_1137$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."score_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'score_history' AND policyname = 'Users can view their own score history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own score history" ON _dormant."score_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own score history" ON "_dormant"."score_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1137$;
DO $d3_1138$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."script_usage_log"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'script_usage_log' AND policyname = 'dormant_deny_all_script_usage_log') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_script_usage_log" ON _dormant."script_usage_log"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_script_usage_log" ON "_dormant"."script_usage_log" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1138$;
DO $d3_1139$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."security_alert_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'security_alert_history' AND policyname = 'dormant_deny_all_security_alert_history') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_security_alert_history" ON _dormant."security_alert_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_security_alert_history" ON "_dormant"."security_alert_history" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1139$;
DO $d3_1140$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."security_alert_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'security_alert_settings' AND policyname = 'dormant_deny_all_security_alert_settings') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_security_alert_settings" ON _dormant."security_alert_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_security_alert_settings" ON "_dormant"."security_alert_settings" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1140$;
DO $d3_1141$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sla_configs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sla_configs' AND policyname = 'dormant_deny_all_sla_configs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sla_configs" ON _dormant."sla_configs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sla_configs" ON "_dormant"."sla_configs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1141$;
DO $d3_1142$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."sms_verification_codes"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'sms_verification_codes' AND policyname = 'dormant_deny_all_sms_verification_codes') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_sms_verification_codes" ON _dormant."sms_verification_codes"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_sms_verification_codes" ON "_dormant"."sms_verification_codes" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1142$;
DO $d3_1143$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_behavior_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can delete their own social behavior analysis') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own social behavior analysis" ON _dormant."social_behavior_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own social behavior analysis" ON "_dormant"."social_behavior_analysis" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1143$;
DO $d3_1144$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_behavior_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can insert their own social behavior analysis') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own social behavior analysis" ON _dormant."social_behavior_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own social behavior analysis" ON "_dormant"."social_behavior_analysis" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1144$;
DO $d3_1145$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_behavior_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can update their own social behavior analysis') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own social behavior analysis" ON _dormant."social_behavior_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own social behavior analysis" ON "_dormant"."social_behavior_analysis" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1145$;
DO $d3_1146$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_behavior_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_behavior_analysis' AND policyname = 'Users can view their own social behavior analysis') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own social behavior analysis" ON _dormant."social_behavior_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own social behavior analysis" ON "_dormant"."social_behavior_analysis" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1146$;
DO $d3_1147$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_life_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_life_events' AND policyname = 'Users can delete their own social life events') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own social life events" ON _dormant."social_life_events"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own social life events" ON "_dormant"."social_life_events" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1147$;
DO $d3_1148$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_life_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_life_events' AND policyname = 'Users can insert their own social life events') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own social life events" ON _dormant."social_life_events"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own social life events" ON "_dormant"."social_life_events" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1148$;
DO $d3_1149$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_life_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_life_events' AND policyname = 'Users can update their own social life events') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own social life events" ON _dormant."social_life_events"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own social life events" ON "_dormant"."social_life_events" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1149$;
DO $d3_1150$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_life_events"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_life_events' AND policyname = 'Users can view their own social life events') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own social life events" ON _dormant."social_life_events"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own social life events" ON "_dormant"."social_life_events" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1150$;
DO $d3_1151$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_mentions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_mentions' AND policyname = 'dormant_deny_all_social_mentions') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_social_mentions" ON _dormant."social_mentions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_social_mentions" ON "_dormant"."social_mentions" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1151$;
DO $d3_1152$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_profiles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_profiles' AND policyname = 'Users can delete their own social profiles') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own social profiles" ON _dormant."social_profiles"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own social profiles" ON "_dormant"."social_profiles" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1152$;
DO $d3_1153$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_profiles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_profiles' AND policyname = 'Users can insert their own social profiles') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own social profiles" ON _dormant."social_profiles"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own social profiles" ON "_dormant"."social_profiles" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1153$;
DO $d3_1154$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_profiles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_profiles' AND policyname = 'Users can update their own social profiles') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own social profiles" ON _dormant."social_profiles"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own social profiles" ON "_dormant"."social_profiles" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1154$;
DO $d3_1155$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_profiles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_profiles' AND policyname = 'Users can view their own social profiles') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own social profiles" ON _dormant."social_profiles"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own social profiles" ON "_dormant"."social_profiles" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1155$;
DO $d3_1156$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_scraping_schedule"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can delete their own scraping schedule') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own scraping schedule" ON _dormant."social_scraping_schedule"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own scraping schedule" ON "_dormant"."social_scraping_schedule" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1156$;
DO $d3_1157$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_scraping_schedule"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can insert their own scraping schedule') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own scraping schedule" ON _dormant."social_scraping_schedule"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own scraping schedule" ON "_dormant"."social_scraping_schedule" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1157$;
DO $d3_1158$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_scraping_schedule"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can update their own scraping schedule') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own scraping schedule" ON _dormant."social_scraping_schedule"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own scraping schedule" ON "_dormant"."social_scraping_schedule" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1158$;
DO $d3_1159$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."social_scraping_schedule"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'social_scraping_schedule' AND policyname = 'Users can view their own scraping schedule') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own scraping schedule" ON _dormant."social_scraping_schedule"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own scraping schedule" ON "_dormant"."social_scraping_schedule" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1159$;
DO $d3_1160$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."stakeholder_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can create their own stakeholder alerts') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own stakeholder alerts" ON _dormant."stakeholder_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own stakeholder alerts" ON "_dormant"."stakeholder_alerts" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1160$;
DO $d3_1161$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."stakeholder_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can delete their own stakeholder alerts') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own stakeholder alerts" ON _dormant."stakeholder_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own stakeholder alerts" ON "_dormant"."stakeholder_alerts" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1161$;
DO $d3_1162$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."stakeholder_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can update their own stakeholder alerts') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own stakeholder alerts" ON _dormant."stakeholder_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own stakeholder alerts" ON "_dormant"."stakeholder_alerts" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1162$;
DO $d3_1163$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."stakeholder_alerts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'stakeholder_alerts' AND policyname = 'Users can view their own stakeholder alerts') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own stakeholder alerts" ON _dormant."stakeholder_alerts"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own stakeholder alerts" ON "_dormant"."stakeholder_alerts" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1163$;
DO $d3_1164$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."stock_movements"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'stock_movements' AND policyname = 'dormant_deny_all_stock_movements') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_stock_movements" ON _dormant."stock_movements"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_stock_movements" ON "_dormant"."stock_movements" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1164$;
DO $d3_1165$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."supplier_contacts"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'supplier_contacts' AND policyname = 'dormant_deny_all_supplier_contacts') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_supplier_contacts" ON _dormant."supplier_contacts"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_supplier_contacts" ON "_dormant"."supplier_contacts" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1165$;
DO $d3_1166$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."supplier_order_items"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'supplier_order_items' AND policyname = 'dormant_deny_all_supplier_order_items') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_supplier_order_items" ON _dormant."supplier_order_items"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_supplier_order_items" ON "_dormant"."supplier_order_items" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1166$;
DO $d3_1167$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."supplier_orders"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'supplier_orders' AND policyname = 'dormant_deny_all_supplier_orders') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_supplier_orders" ON _dormant."supplier_orders"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_supplier_orders" ON "_dormant"."supplier_orders" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1167$;
DO $d3_1168$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."supplier_products"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'supplier_products' AND policyname = 'dormant_deny_all_supplier_products') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_supplier_products" ON _dormant."supplier_products"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_supplier_products" ON "_dormant"."supplier_products" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1168$;
DO $d3_1169$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."supplier_risk_assessments"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'supplier_risk_assessments' AND policyname = 'dormant_deny_all_supplier_risk_assessments') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_supplier_risk_assessments" ON _dormant."supplier_risk_assessments"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_supplier_risk_assessments" ON "_dormant"."supplier_risk_assessments" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1169$;
DO $d3_1170$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."tasks"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'tasks' AND policyname = 'dormant_deny_all_tasks') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_tasks" ON _dormant."tasks"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_tasks" ON "_dormant"."tasks" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1170$;
DO $d3_1171$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."team_closers"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'team_closers' AND policyname = 'dormant_deny_all_team_closers') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_team_closers" ON _dormant."team_closers"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_team_closers" ON "_dormant"."team_closers" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1171$;
DO $d3_1172$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."teams"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'teams' AND policyname = 'dormant_deny_all_teams') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_teams" ON _dormant."teams"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_teams" ON "_dormant"."teams" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1172$;
DO $d3_1173$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."template_performance"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'template_performance' AND policyname = 'dormant_deny_all_template_performance') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_template_performance" ON _dormant."template_performance"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_template_performance" ON "_dormant"."template_performance" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1173$;
DO $d3_1174$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."territory_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'territory_history' AND policyname = 'dormant_deny_all_territory_history') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_territory_history" ON _dormant."territory_history"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_territory_history" ON "_dormant"."territory_history" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1174$;
DO $d3_1175$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."time_analysis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'time_analysis' AND policyname = 'dormant_deny_all_time_analysis') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_time_analysis" ON _dormant."time_analysis"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_time_analysis" ON "_dormant"."time_analysis" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1175$;
DO $d3_1176$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."tournament_matches"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'tournament_matches' AND policyname = 'dormant_deny_all_tournament_matches') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_tournament_matches" ON _dormant."tournament_matches"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_tournament_matches" ON "_dormant"."tournament_matches" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1176$;
DO $d3_1177$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."tournament_participants"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'tournament_participants' AND policyname = 'dormant_deny_all_tournament_participants') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_tournament_participants" ON _dormant."tournament_participants"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_tournament_participants" ON "_dormant"."tournament_participants" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1177$;
DO $d3_1178$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."tournaments"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'tournaments' AND policyname = 'dormant_deny_all_tournaments') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_tournaments" ON _dormant."tournaments"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_tournaments" ON "_dormant"."tournaments" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1178$;
DO $d3_1179$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_ab_tests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can create their own AB tests') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own AB tests" ON _dormant."trigger_ab_tests"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own AB tests" ON "_dormant"."trigger_ab_tests" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1179$;
DO $d3_1180$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_ab_tests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can delete their own AB tests') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own AB tests" ON _dormant."trigger_ab_tests"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own AB tests" ON "_dormant"."trigger_ab_tests" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1180$;
DO $d3_1181$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_ab_tests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can update their own AB tests') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own AB tests" ON _dormant."trigger_ab_tests"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own AB tests" ON "_dormant"."trigger_ab_tests" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1181$;
DO $d3_1182$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_ab_tests"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_ab_tests' AND policyname = 'Users can view their own AB tests') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own AB tests" ON _dormant."trigger_ab_tests"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own AB tests" ON "_dormant"."trigger_ab_tests" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1182$;
DO $d3_1183$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_channel_effectiveness"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can create their own channel effectiveness') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own channel effectiveness" ON _dormant."trigger_channel_effectiveness"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own channel effectiveness" ON "_dormant"."trigger_channel_effectiveness" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1183$;
DO $d3_1184$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_channel_effectiveness"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can delete their own channel effectiveness') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own channel effectiveness" ON _dormant."trigger_channel_effectiveness"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own channel effectiveness" ON "_dormant"."trigger_channel_effectiveness" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1184$;
DO $d3_1185$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_channel_effectiveness"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can update their own channel effectiveness') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own channel effectiveness" ON _dormant."trigger_channel_effectiveness"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own channel effectiveness" ON "_dormant"."trigger_channel_effectiveness" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1185$;
DO $d3_1186$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_channel_effectiveness"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_channel_effectiveness' AND policyname = 'Users can view their own channel effectiveness') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own channel effectiveness" ON _dormant."trigger_channel_effectiveness"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own channel effectiveness" ON "_dormant"."trigger_channel_effectiveness" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1186$;
DO $d3_1187$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_intensity_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can create their own intensity history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own intensity history" ON _dormant."trigger_intensity_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own intensity history" ON "_dormant"."trigger_intensity_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1187$;
DO $d3_1188$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_intensity_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can delete their own intensity history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own intensity history" ON _dormant."trigger_intensity_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own intensity history" ON "_dormant"."trigger_intensity_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1188$;
DO $d3_1189$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_intensity_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can update their own intensity history') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own intensity history" ON _dormant."trigger_intensity_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own intensity history" ON "_dormant"."trigger_intensity_history" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1189$;
DO $d3_1190$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_intensity_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_intensity_history' AND policyname = 'Users can view their own intensity history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own intensity history" ON _dormant."trigger_intensity_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own intensity history" ON "_dormant"."trigger_intensity_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1190$;
DO $d3_1191$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_suggestions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_suggestions' AND policyname = 'dormant_deny_all_trigger_suggestions') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_trigger_suggestions" ON _dormant."trigger_suggestions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_trigger_suggestions" ON "_dormant"."trigger_suggestions" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1191$;
DO $d3_1192$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_usage_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_usage_history' AND policyname = 'Users can delete their own trigger usage history') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own trigger usage history" ON _dormant."trigger_usage_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own trigger usage history" ON "_dormant"."trigger_usage_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1192$;
DO $d3_1193$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_usage_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_usage_history' AND policyname = 'Users can insert their own trigger usage history') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own trigger usage history" ON _dormant."trigger_usage_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own trigger usage history" ON "_dormant"."trigger_usage_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1193$;
DO $d3_1194$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_usage_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_usage_history' AND policyname = 'Users can update their own trigger usage history') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own trigger usage history" ON _dormant."trigger_usage_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own trigger usage history" ON "_dormant"."trigger_usage_history" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1194$;
DO $d3_1195$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."trigger_usage_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'trigger_usage_history' AND policyname = 'Users can view their own trigger usage history') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own trigger usage history" ON _dormant."trigger_usage_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own trigger usage history" ON "_dormant"."trigger_usage_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1195$;
DO $d3_1196$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."user_companies_link"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'user_companies_link' AND policyname = 'dormant_deny_all_user_companies_link') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_user_companies_link" ON _dormant."user_companies_link"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_user_companies_link" ON "_dormant"."user_companies_link" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1196$;
DO $d3_1197$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."user_favorite_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'user_favorite_templates' AND policyname = 'dormant_deny_all_user_favorite_templates') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_user_favorite_templates" ON _dormant."user_favorite_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_user_favorite_templates" ON "_dormant"."user_favorite_templates" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1197$;
DO $d3_1198$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."user_mfa_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'user_mfa_settings' AND policyname = 'dormant_deny_all_user_mfa_settings') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_user_mfa_settings" ON _dormant."user_mfa_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_user_mfa_settings" ON "_dormant"."user_mfa_settings" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1198$;
DO $d3_1199$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."user_roles"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'user_roles' AND policyname = 'dormant_deny_all_user_roles') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_user_roles" ON _dormant."user_roles"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_user_roles" ON "_dormant"."user_roles" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1199$;
DO $d3_1200$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."vak_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'vak_analysis_history' AND policyname = 'Users can delete their own VAK analysis') IS DISTINCT FROM '(PERMISSIVE,{public},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own VAK analysis" ON _dormant."vak_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own VAK analysis" ON "_dormant"."vak_analysis_history" AS PERMISSIVE FOR DELETE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1200$;
DO $d3_1201$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."vak_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'vak_analysis_history' AND policyname = 'Users can insert their own VAK analysis') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can insert their own VAK analysis" ON _dormant."vak_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can insert their own VAK analysis" ON "_dormant"."vak_analysis_history" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1201$;
DO $d3_1202$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."vak_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'vak_analysis_history' AND policyname = 'Users can update their own vak_analysis_history') IS DISTINCT FROM '(PERMISSIVE,{authenticated},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own vak_analysis_history" ON _dormant."vak_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own vak_analysis_history" ON "_dormant"."vak_analysis_history" AS PERMISSIVE FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1202$;
DO $d3_1203$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."vak_analysis_history"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'vak_analysis_history' AND policyname = 'Users can view their own VAK analysis') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own VAK analysis" ON _dormant."vak_analysis_history"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own VAK analysis" ON "_dormant"."vak_analysis_history" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1203$;
DO $d3_1204$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."vak_templates"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'vak_templates' AND policyname = 'dormant_deny_all_vak_templates') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_vak_templates" ON _dormant."vak_templates"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_vak_templates" ON "_dormant"."vak_templates" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1204$;
DO $d3_1205$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."victory_feed"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'victory_feed' AND policyname = 'dormant_deny_all_victory_feed') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_victory_feed" ON _dormant."victory_feed"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_victory_feed" ON "_dormant"."victory_feed" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1205$;
DO $d3_1206$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."webauthn_challenges"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'webauthn_challenges' AND policyname = 'dormant_deny_all_webauthn_challenges') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_webauthn_challenges" ON _dormant."webauthn_challenges"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_webauthn_challenges" ON "_dormant"."webauthn_challenges" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1206$;
DO $d3_1207$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."webauthn_credentials"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'webauthn_credentials' AND policyname = 'dormant_deny_all_webauthn_credentials') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_webauthn_credentials" ON _dormant."webauthn_credentials"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_webauthn_credentials" ON "_dormant"."webauthn_credentials" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1207$;
DO $d3_1208$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_matchups"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_matchups' AND policyname = 'dormant_deny_all_weekly_matchups') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_weekly_matchups" ON _dormant."weekly_matchups"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_weekly_matchups" ON "_dormant"."weekly_matchups" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1208$;
DO $d3_1209$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_report_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_report_settings' AND policyname = 'Users can create their own report settings') IS DISTINCT FROM '(PERMISSIVE,{public},INSERT,,"(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can create their own report settings" ON _dormant."weekly_report_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can create their own report settings" ON "_dormant"."weekly_report_settings" AS PERMISSIVE FOR INSERT TO public WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1209$;
DO $d3_1210$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_report_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_report_settings' AND policyname = 'Users can delete their own weekly_report_settings') IS DISTINCT FROM '(PERMISSIVE,{authenticated},DELETE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can delete their own weekly_report_settings" ON _dormant."weekly_report_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can delete their own weekly_report_settings" ON "_dormant"."weekly_report_settings" AS PERMISSIVE FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1210$;
DO $d3_1211$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_report_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_report_settings' AND policyname = 'Users can update their own report settings') IS DISTINCT FROM '(PERMISSIVE,{public},UPDATE,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can update their own report settings" ON _dormant."weekly_report_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can update their own report settings" ON "_dormant"."weekly_report_settings" AS PERMISSIVE FOR UPDATE TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1211$;
DO $d3_1212$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_report_settings"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_report_settings' AND policyname = 'Users can view their own report settings') IS DISTINCT FROM '(PERMISSIVE,{public},SELECT,"(( SELECT auth.uid() AS uid) = user_id)",)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can view their own report settings" ON _dormant."weekly_report_settings"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can view their own report settings" ON "_dormant"."weekly_report_settings" AS PERMISSIVE FOR SELECT TO public USING ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1212$;
DO $d3_1213$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."weekly_reports"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'weekly_reports' AND policyname = 'dormant_deny_all_weekly_reports') IS DISTINCT FROM '(RESTRICTIVE,{public},ALL,false,)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_weekly_reports" ON _dormant."weekly_reports"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_weekly_reports" ON "_dormant"."weekly_reports" AS RESTRICTIVE FOR ALL TO public USING (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1213$;
DO $d3_1214$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."whatsapp_instances"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'whatsapp_instances' AND policyname = 'Users can manage their own whatsapp_instances') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)","(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can manage their own whatsapp_instances" ON _dormant."whatsapp_instances"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can manage their own whatsapp_instances" ON "_dormant"."whatsapp_instances" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1214$;
DO $d3_1215$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."whatsapp_kpis"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'whatsapp_kpis' AND policyname = 'Users can manage their own whatsapp_kpis') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)","(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can manage their own whatsapp_kpis" ON _dormant."whatsapp_kpis"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can manage their own whatsapp_kpis" ON "_dormant"."whatsapp_kpis" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1215$;
DO $d3_1216$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."whatsapp_messages"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'whatsapp_messages' AND policyname = 'Users can manage their own whatsapp_messages') IS DISTINCT FROM '(PERMISSIVE,{public},ALL,"(( SELECT auth.uid() AS uid) = user_id)","(( SELECT auth.uid() AS uid) = user_id)")' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "Users can manage their own whatsapp_messages" ON _dormant."whatsapp_messages"$q0$;
    EXECUTE $q0$CREATE POLICY "Users can manage their own whatsapp_messages" ON "_dormant"."whatsapp_messages" AS PERMISSIVE FOR ALL TO public USING ((( SELECT auth.uid() AS uid) = user_id)) WITH CHECK ((( SELECT auth.uid() AS uid) = user_id))$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1216$;
DO $d3_1217$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflow_action_logs"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflow_action_logs' AND policyname = 'dormant_deny_all_workflow_action_logs') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflow_action_logs" ON _dormant."workflow_action_logs"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflow_action_logs" ON "_dormant"."workflow_action_logs" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1217$;
DO $d3_1218$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflow_actions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflow_actions' AND policyname = 'dormant_deny_all_workflow_actions') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflow_actions" ON _dormant."workflow_actions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflow_actions" ON "_dormant"."workflow_actions" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1218$;
DO $d3_1219$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflow_executions"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflow_executions' AND policyname = 'dormant_deny_all_workflow_executions') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflow_executions" ON _dormant."workflow_executions"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflow_executions" ON "_dormant"."workflow_executions" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1219$;
DO $d3_1220$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflow_rules"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflow_rules' AND policyname = 'dormant_deny_all_workflow_rules') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflow_rules" ON _dormant."workflow_rules"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflow_rules" ON "_dormant"."workflow_rules" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1220$;
DO $d3_1221$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflow_triggers"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflow_triggers' AND policyname = 'dormant_deny_all_workflow_triggers') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflow_triggers" ON _dormant."workflow_triggers"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflow_triggers" ON "_dormant"."workflow_triggers" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1221$;
DO $d3_1222$ DECLARE sp text := current_setting('search_path'); BEGIN
  PERFORM set_config('search_path', 'public', true);
  IF to_regclass('_dormant."workflows"') IS NOT NULL AND (SELECT row(permissive, roles::text, cmd, qual, with_check)::text FROM pg_policies WHERE schemaname = '_dormant' AND tablename = 'workflows' AND policyname = 'dormant_deny_all_workflows') IS DISTINCT FROM '(PERMISSIVE,"{anon,authenticated}",ALL,false,false)' THEN
    EXECUTE $q0$DROP POLICY IF EXISTS "dormant_deny_all_workflows" ON _dormant."workflows"$q0$;
    EXECUTE $q0$CREATE POLICY "dormant_deny_all_workflows" ON "_dormant"."workflows" AS PERMISSIVE FOR ALL TO anon,authenticated USING (false) WITH CHECK (false)$q0$;
  END IF;
  PERFORM set_config('search_path', sp, true);
END $d3_1222$;
DO $d3_1223$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."health_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."health_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1223$;
DO $d3_1224$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."time_analysis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."time_analysis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1224$;
DO $d3_1225$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."cognitive_bias_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."cognitive_bias_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1225$;
DO $d3_1226$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."products"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."products" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1226$;
DO $d3_1227$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sales_goals"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sales_goals" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1227$;
DO $d3_1228$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."deals"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."deals" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1228$;
DO $d3_1229$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."entity_versions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."entity_versions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1229$;
DO $d3_1230$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."saved_filters"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."saved_filters" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1230$;
DO $d3_1231$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."whatsapp_instances"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."whatsapp_instances" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1231$;
DO $d3_1232$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."vak_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."vak_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1232$;
DO $d3_1233$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflow_actions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflow_actions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1233$;
DO $d3_1234$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."vak_analysis_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."vak_analysis_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1234$;
DO $d3_1235$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."client_values"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."client_values" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1235$;
DO $d3_1236$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."daily_metrics"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."daily_metrics" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1236$;
DO $d3_1237$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."eq_analysis_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."eq_analysis_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1237$;
DO $d3_1238$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."health_alert_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."health_alert_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1238$;
DO $d3_1239$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."stakeholder_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."stakeholder_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1239$;
DO $d3_1240$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."trigger_suggestions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."trigger_suggestions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1240$;
DO $d3_1241$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."automation_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."automation_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1241$;
DO $d3_1242$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_relatives"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_relatives" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1242$;
DO $d3_1243$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."objection_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."objection_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1243$;
DO $d3_1244$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."ip_whitelist"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."ip_whitelist" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1244$;
DO $d3_1245$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."lead_scores"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."lead_scores" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1245$;
DO $d3_1246$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."victory_feed"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."victory_feed" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1246$;
DO $d3_1247$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."playbook_items"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."playbook_items" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1247$;
DO $d3_1248$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."team_closers"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."team_closers" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1248$;
DO $d3_1249$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."teams"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."teams" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1249$;
DO $d3_1250$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."playbook_progress"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."playbook_progress" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1250$;
DO $d3_1251$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."weekly_report_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."weekly_report_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1251$;
DO $d3_1252$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."weekly_reports"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."weekly_reports" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1252$;
DO $d3_1253$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."playbooks"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."playbooks" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1253$;
DO $d3_1254$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rfm_calculations"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rfm_calculations" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1254$;
DO $d3_1255$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rfm_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rfm_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1255$;
DO $d3_1256$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."social_profiles"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."social_profiles" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1256$;
DO $d3_1257$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."activity_log"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."activity_log" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1257$;
DO $d3_1258$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."lux_intelligence"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."lux_intelligence" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1258$;
DO $d3_1259$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."alert_log"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."alert_log" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1259$;
DO $d3_1260$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."alertas_inativacao"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."alertas_inativacao" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1260$;
DO $d3_1261$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."cadences"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."cadences" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1261$;
DO $d3_1262$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."cadence_steps"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."cadence_steps" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1262$;
DO $d3_1263$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."api_usage_log"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."api_usage_log" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1263$;
DO $d3_1264$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."cognitive_biases"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."cognitive_biases" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1264$;
DO $d3_1265$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."communication_cadence"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."communication_cadence" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1265$;
DO $d3_1266$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."communication_preferences"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."communication_preferences" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1266$;
DO $d3_1267$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."collectible_badges"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."collectible_badges" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1267$;
DO $d3_1268$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_availability"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_availability" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1268$;
DO $d3_1269$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_compatibility"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_compatibility" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1269$;
DO $d3_1270$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."active_power_ups"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."active_power_ups" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1270$;
DO $d3_1271$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_metaprograms"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_metaprograms" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1271$;
DO $d3_1272$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_relationships"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_relationships" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1272$;
DO $d3_1273$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_rfm_scores"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_rfm_scores" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1273$;
DO $d3_1274$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."available_spins"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."available_spins" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1274$;
DO $d3_1275$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."battle_participants"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."battle_participants" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1275$;
DO $d3_1276$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."carrier_contacts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."carrier_contacts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1276$;
DO $d3_1277$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."dashboard_widgets"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."dashboard_widgets" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1277$;
DO $d3_1278$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."access_denied_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."access_denied_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1278$;
DO $d3_1279$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."decision_criteria"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."decision_criteria" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1279$;
DO $d3_1280$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_compatibility"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_compatibility" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1280$;
DO $d3_1281$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_interaction_signals"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_interaction_signals" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1281$;
DO $d3_1282$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_questions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_questions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1282$;
DO $d3_1283$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."emotional_anchors"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."emotional_anchors" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1283$;
DO $d3_1284$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."emotional_states"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."emotional_states" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1284$;
DO $d3_1285$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rfm_metrics"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rfm_metrics" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1285$;
DO $d3_1286$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."active_sessions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."active_sessions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1286$;
DO $d3_1287$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."influence_network"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."influence_network" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1287$;
DO $d3_1288$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."insights"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."insights" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1288$;
DO $d3_1289$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."bitrix24_sync_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."bitrix24_sync_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1289$;
DO $d3_1290$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."life_events"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."life_events" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1290$;
DO $d3_1291$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."notes"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."notes" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1291$;
DO $d3_1292$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."chat_conversations"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."chat_conversations" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1292$;
DO $d3_1293$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."offer_suggestions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."offer_suggestions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1293$;
DO $d3_1294$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."purchase_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."purchase_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1294$;
DO $d3_1295$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."chat_messages"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."chat_messages" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1295$;
DO $d3_1296$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."demand_forecasts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."demand_forecasts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1296$;
DO $d3_1297$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."favorite_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."favorite_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1297$;
DO $d3_1298$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."digital_signatures"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."digital_signatures" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1298$;
DO $d3_1299$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."trigger_usage_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."trigger_usage_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1299$;
DO $d3_1300$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."compatibility_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."compatibility_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1300$;
DO $d3_1301$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."metaprogram_analysis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."metaprogram_analysis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1301$;
DO $d3_1302$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."compatibility_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."compatibility_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1302$;
DO $d3_1303$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."emotional_states_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."emotional_states_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1303$;
DO $d3_1304$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."hidden_objections"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."hidden_objections" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1304$;
DO $d3_1305$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."document_signers"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."document_signers" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1305$;
DO $d3_1306$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."social_mentions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."social_mentions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1306$;
DO $d3_1307$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."feed_comments"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."feed_comments" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1307$;
DO $d3_1308$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_time_analysis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_time_analysis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1308$;
DO $d3_1309$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_cadence"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_cadence" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1309$;
DO $d3_1310$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_preferences"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_preferences" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1310$;
DO $d3_1311$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."score_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."score_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1311$;
DO $d3_1312$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."social_life_events"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."social_life_events" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1312$;
DO $d3_1313$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."interaction_participants"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."interaction_participants" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1313$;
DO $d3_1314$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."password_reset_requests"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."password_reset_requests" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1314$;
DO $d3_1315$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."social_behavior_analysis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."social_behavior_analysis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1315$;
DO $d3_1316$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."social_scraping_schedule"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."social_scraping_schedule" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1316$;
DO $d3_1317$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."user_companies_link"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."user_companies_link" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1317$;
DO $d3_1318$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_analysis_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_analysis_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1318$;
DO $d3_1319$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rfm_analysis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rfm_analysis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1319$;
DO $d3_1320$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_communication_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_communication_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1320$;
DO $d3_1321$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."disc_conversion_metrics"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."disc_conversion_metrics" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1321$;
DO $d3_1322$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."trigger_ab_tests"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."trigger_ab_tests" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1322$;
DO $d3_1323$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."trigger_intensity_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."trigger_intensity_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1323$;
DO $d3_1324$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."trigger_channel_effectiveness"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."trigger_channel_effectiveness" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1324$;
DO $d3_1325$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."whatsapp_messages"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."whatsapp_messages" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1325$;
DO $d3_1326$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."automation_rules"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."automation_rules" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1326$;
DO $d3_1327$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."whatsapp_kpis"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."whatsapp_kpis" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1327$;
DO $d3_1328$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."security_alert_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."security_alert_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1328$;
DO $d3_1329$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."company_tags"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."company_tags" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1329$;
DO $d3_1330$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."blocked_ips"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."blocked_ips" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1330$;
DO $d3_1331$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."cadence_tasks"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."cadence_tasks" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1331$;
DO $d3_1332$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."challenge_progress"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."challenge_progress" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1332$;
DO $d3_1333$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."circuit_breaker_events"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."circuit_breaker_events" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1333$;
DO $d3_1334$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."client_portfolio"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."client_portfolio" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1334$;
DO $d3_1335$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."competitive_chat_messages"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."competitive_chat_messages" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1335$;
DO $d3_1336$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."competitive_seasons"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."competitive_seasons" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1336$;
DO $d3_1337$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."contact_tags"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."contact_tags" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1337$;
DO $d3_1338$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."custom_field_values"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."custom_field_values" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1338$;
DO $d3_1339$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."custom_fields"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."custom_fields" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1339$;
DO $d3_1340$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."customer_contacts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."customer_contacts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1340$;
DO $d3_1341$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."daily_challenge_progress"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."daily_challenge_progress" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1341$;
DO $d3_1342$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."daily_streak_achievements"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."daily_streak_achievements" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1342$;
DO $d3_1343$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."dashboard_layouts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."dashboard_layouts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1343$;
DO $d3_1344$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."deal_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."deal_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1344$;
DO $d3_1345$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."deal_products"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."deal_products" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1345$;
DO $d3_1346$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."deal_products_catalog"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."deal_products_catalog" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1346$;
DO $d3_1347$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."email_tracking_events"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."email_tracking_events" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1347$;
DO $d3_1348$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."eq_pillar_details"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."eq_pillar_details" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1348$;
DO $d3_1349$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."feed_reactions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."feed_reactions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1349$;
DO $d3_1350$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."icp_data"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."icp_data" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1350$;
DO $d3_1351$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."inventory_levels"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."inventory_levels" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1351$;
DO $d3_1352$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."known_devices"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."known_devices" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1352$;
DO $d3_1353$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."kudos"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."kudos" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1353$;
DO $d3_1354$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."lead_routing_log"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."lead_routing_log" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1354$;
DO $d3_1355$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."login_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."login_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1355$;
DO $d3_1356$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."login_attempts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."login_attempts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1356$;
DO $d3_1357$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."metaprogram_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."metaprogram_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1357$;
DO $d3_1358$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."mfa_verification_attempts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."mfa_verification_attempts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1358$;
DO $d3_1359$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."notification_preferences"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."notification_preferences" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1359$;
DO $d3_1360$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."notifications"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."notifications" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1360$;
DO $d3_1361$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."objections_library"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."objections_library" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1361$;
DO $d3_1362$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."performance_bets"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."performance_bets" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1362$;
DO $d3_1363$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."personalized_message_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."personalized_message_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1363$;
DO $d3_1364$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."price_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."price_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1364$;
DO $d3_1365$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."price_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."price_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1365$;
DO $d3_1366$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."prize_wheel_spins"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."prize_wheel_spins" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1366$;
DO $d3_1367$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."progressive_goals"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."progressive_goals" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1367$;
DO $d3_1368$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."prospect_cadences"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."prospect_cadences" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1368$;
DO $d3_1369$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."push_subscriptions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."push_subscriptions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1369$;
DO $d3_1370$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."quote_sync_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."quote_sync_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1370$;
DO $d3_1371$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."quotes"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."quotes" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1371$;
DO $d3_1372$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rank_change_notifications"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rank_change_notifications" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1372$;
DO $d3_1373$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rate_limit_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rate_limit_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1373$;
DO $d3_1374$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."rate_limit_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."rate_limit_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1374$;
DO $d3_1375$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."reauthentication_requests"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."reauthentication_requests" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1375$;
DO $d3_1376$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sales_battles"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sales_battles" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1376$;
DO $d3_1377$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sales_streaks"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sales_streaks" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1377$;
DO $d3_1378$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sales_territories"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sales_territories" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1378$;
DO $d3_1379$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."salesperson_badges"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."salesperson_badges" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1379$;
DO $d3_1380$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."salesperson_leagues"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."salesperson_leagues" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1380$;
DO $d3_1381$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."script_usage_log"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."script_usage_log" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1381$;
DO $d3_1382$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."security_alert_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."security_alert_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1382$;
DO $d3_1383$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sla_configs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sla_configs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1383$;
DO $d3_1384$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."sms_verification_codes"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."sms_verification_codes" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1384$;
DO $d3_1385$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."stock_movements"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."stock_movements" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1385$;
DO $d3_1386$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."supplier_contacts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."supplier_contacts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1386$;
DO $d3_1387$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."supplier_order_items"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."supplier_order_items" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1387$;
DO $d3_1388$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."supplier_orders"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."supplier_orders" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1388$;
DO $d3_1389$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."supplier_products"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."supplier_products" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1389$;
DO $d3_1390$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."supplier_risk_assessments"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."supplier_risk_assessments" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1390$;
DO $d3_1391$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."tasks"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."tasks" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1391$;
DO $d3_1392$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."template_performance"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."template_performance" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1392$;
DO $d3_1393$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."territory_history"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."territory_history" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1393$;
DO $d3_1394$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."tournament_matches"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."tournament_matches" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1394$;
DO $d3_1395$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."tournament_participants"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."tournament_participants" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1395$;
DO $d3_1396$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."tournaments"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."tournaments" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1396$;
DO $d3_1397$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."user_favorite_templates"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."user_favorite_templates" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1397$;
DO $d3_1398$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."user_mfa_settings"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."user_mfa_settings" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1398$;
DO $d3_1399$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."user_roles"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."user_roles" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1399$;
DO $d3_1400$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."webauthn_challenges"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."webauthn_challenges" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1400$;
DO $d3_1401$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."webauthn_credentials"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."webauthn_credentials" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1401$;
DO $d3_1402$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."weekly_matchups"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."weekly_matchups" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1402$;
DO $d3_1403$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflow_action_logs"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflow_action_logs" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1403$;
DO $d3_1404$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflow_executions"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflow_executions" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1404$;
DO $d3_1405$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflow_rules"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflow_rules" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1405$;
DO $d3_1406$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflow_triggers"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflow_triggers" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1406$;
DO $d3_1407$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."workflows"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."workflows" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1407$;
DO $d3_1408$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_class c WHERE c.oid = to_regclass('_dormant."inactivity_alerts"') AND NOT c.relrowsecurity) THEN
    EXECUTE $q0$ALTER TABLE _dormant."inactivity_alerts" ENABLE ROW LEVEL SECURITY$q0$;
  END IF;
END $d3_1408$;
COMMIT;

-- DOWN MIGRATION (Rollback): na produção nada é alterado.
