-- Reconciliação repositório x produção, lote D1 (16/12/2026): PERMISSÕES.
-- 152 funções que no repositório ficam executáveis por anon (na produção não) e 397 pares
-- tabela/papel com privilégios diferentes. Cada bloco compara o estado atual com o da produção antes
-- de agir; na produção tudo já bate e nada é alterado.
BEGIN;
DO $f1$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_incomplete_companies' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f1$;
DO $f2$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_monthly_performance_report' AND pg_get_function_identity_arguments(p.oid) = 'p_month date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f2$;
DO $f3$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'export_companies_csv' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f3$;
DO $f4$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salesperson_achievements' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f4$;
DO $f5$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_duplicates' AND pg_get_function_identity_arguments(p.oid) = 'p_entity_type text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f5$;
DO $f6$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_unassigned_companies' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f6$;
DO $f7$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_weekly_agenda' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f7$;
DO $f8$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_company_notes' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f8$;
DO $f9$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'fuzzy_search_companies' AND pg_get_function_identity_arguments(p.oid) = 'p_query text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f9$;
DO $f10$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_whatsapp_stats' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f10$;
DO $f11$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_crosssell_opportunities' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f11$;
DO $f12$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_daily_summary_vendedor' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f12$;
DO $f13$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salesperson_agenda' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_start_date date, p_end_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f13$;
DO $f14$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'list_companies_by_value_range' AND pg_get_function_identity_arguments(p.oid) = 'p_min numeric, p_max numeric, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f14$;
DO $f15$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_company_360_view' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f15$;
DO $f16$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'export_contacts_csv_por_empresa' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f16$;
DO $f17$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interaction_counts_by_type' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f17$;
DO $f18$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_top_customers' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer, p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f18$;
DO $f19$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salespeople_ranking_v2' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f19$;
DO $f20$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_upsell_opportunities' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f20$;
DO $f21$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'sync_contact_fields_dynamic' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f21$;
DO $f22$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salesperson_mobile_summary' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f22$;
DO $f23$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interactions_report' AND pg_get_function_identity_arguments(p.oid) = 'p_start_date timestamp with time zone, p_end_date timestamp with time zone, p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f23$;
DO $f24$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_quick_counts' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f24$;
DO $f25$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'register_visit' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_vendedor_id integer, p_resumo text, p_data_followup timestamp with time zone';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f25$;
DO $f26$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'clone_company' AND pg_get_function_identity_arguments(p.oid) = 'p_source_company_id uuid, p_new_name text, p_clone_contacts boolean';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f26$;
DO $f27$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'search_companies_advanced' AND pg_get_function_identity_arguments(p.oid) = 'p_query text, p_uf text, p_cidade text, p_status text, p_vendedor_id integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f27$;
DO $f28$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_ticket_analysis' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f28$;
DO $f29$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'register_call' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_vendedor_id integer, p_resumo text, p_data_followup timestamp with time zone';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f29$;
DO $f30$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_portfolio_balance_suggestion' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f30$;
DO $f31$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_stats_by_uf' AND pg_get_function_identity_arguments(p.oid) = 'p_uf text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f31$;
DO $f32$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_response_time_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f32$;
DO $f33$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_team_efficiency' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f33$;
DO $f34$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'create_contact' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_full_name text, p_email text, p_telefone text, p_cargo text, p_whatsapp text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f34$;
DO $f35$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'update_company_partial' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_data jsonb';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f35$;
DO $f36$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_cold_leads_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f36$;
DO $f37$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'export_contacts_csv' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f37$;
DO $f38$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_company_full_report' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f38$;
DO $f39$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'list_companies_by_region' AND pg_get_function_identity_arguments(p.oid) = 'p_uf text, p_cidade text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f39$;
DO $f40$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'calculate_commission' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_start_date date, p_end_date date, p_taxa_comissao numeric';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f40$;
DO $f41$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'schedule_visit' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_vendedor_id integer, p_data_agendada timestamp with time zone, p_observacao text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f41$;
DO $f42$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_executive_summary' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f42$;
DO $f43$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_lost_opportunities_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f43$;
DO $f44$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'generate_auto_daily_report' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f44$;
DO $f45$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_urgent_next_actions' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f45$;
DO $f46$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'list_interactions_paginated' AND pg_get_function_identity_arguments(p.oid) = 'p_page integer, p_page_size integer, p_company_id uuid, p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f46$;
DO $f47$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interactions_by_salesperson' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f47$;
DO $f48$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_expansion_potential' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f48$;
DO $f49$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_tasks' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f49$;
DO $f50$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_data_quality_metrics' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f50$;
DO $f51$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'move_to_pipeline_stage' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_stage_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f51$;
DO $f52$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'save_custom_report' AND pg_get_function_identity_arguments(p.oid) = 'p_name text, p_description text, p_report_type text, p_query_config jsonb, p_columns jsonb, p_is_public boolean, p_user_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f52$;
DO $f53$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_latest_records' AND pg_get_function_identity_arguments(p.oid) = 'p_table text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f53$;
DO $f54$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'consolidate_daily_metrics' AND pg_get_function_identity_arguments(p.oid) = 'p_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f54$;
DO $f55$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_best_closing_moment' AND pg_get_function_identity_arguments(p.oid) = 'p_contact_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f55$;
DO $f56$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_efficiency_metrics' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f56$;
DO $f57$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_performance_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_period text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f57$;
DO $f58$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_team_ranking' AND pg_get_function_identity_arguments(p.oid) = 'p_period_start date, p_period_end date, p_metric text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f58$;
DO $f59$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_contacts_by_role' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f59$;
DO $f60$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'complete_followup' AND pg_get_function_identity_arguments(p.oid) = 'p_interaction_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f60$;
DO $f61$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_sales_leaderboard' AND pg_get_function_identity_arguments(p.oid) = 'p_period text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f61$;
DO $f62$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'export_companies_csv_filtros' AND pg_get_function_identity_arguments(p.oid) = 'p_filters jsonb';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f62$;
DO $f63$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interaction_history' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_tipo text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f63$;
DO $f64$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'complete_task' AND pg_get_function_identity_arguments(p.oid) = 'p_task_id uuid, p_notes text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f64$;
DO $f65$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_urgent_actions' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f65$;
DO $f66$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_birthday_contacts' AND pg_get_function_identity_arguments(p.oid) = 'p_days_ahead integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f66$;
DO $f67$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_company_stats' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f67$;
DO $f68$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_customer_ranking' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer, p_order_by text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f68$;
DO $f69$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_gamified_leaderboard' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f69$;
DO $f70$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_recent_activity' AND pg_get_function_identity_arguments(p.oid) = 'p_hours integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f70$;
DO $f71$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_realtime_metrics' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f71$;
DO $f72$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_customers_report' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f72$;
DO $f73$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'find_contacts_by_role' AND pg_get_function_identity_arguments(p.oid) = 'p_role_pattern text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f73$;
DO $f74$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'compare_salespeople_detailed' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f74$;
DO $f75$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'log_entity_change' AND pg_get_function_identity_arguments(p.oid) = 'p_entity_type text, p_entity_id uuid, p_action text, p_old_data jsonb, p_new_data jsonb, p_changed_fields text[], p_user_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f75$;
DO $f76$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_stats_by_city' AND pg_get_function_identity_arguments(p.oid) = 'p_cidade text, p_uf text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f76$;
DO $f77$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_next_recommended_action' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f77$;
DO $f78$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_activity_overview' AND pg_get_function_identity_arguments(p.oid) = 'p_from timestamp with time zone, p_to timestamp with time zone, p_bucket text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f78$;
DO $f79$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_at_risk_accounts' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f79$;
DO $f80$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'log_deal_status_change' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f80$;
DO $f81$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'crm_health_check' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f81$;
DO $f82$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_smart_suggestions' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f82$;
DO $f83$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_sla_monitoring' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f83$;
DO $f84$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_customer_summary' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f84$;
DO $f85$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_callbacks' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_include_overdue boolean';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f85$;
DO $f86$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_efficiency_report' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f86$;
DO $f87$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interactions_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f87$;
DO $f88$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_interaction_stats' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f88$;
DO $f89$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_followups' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f89$;
DO $f90$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_ltv_analysis' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f90$;
DO $f91$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_sales_forecasts' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_months integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f91$;
DO $f92$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'onboard_new_company' AND pg_get_function_identity_arguments(p.oid) = 'p_nome_crm text, p_cnpj text, p_email text, p_telefone text, p_cidade text, p_uf text, p_contato_nome text, p_contato_email text, p_contato_telefone text, p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f92$;
DO $f93$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'generate_weekly_report' AND pg_get_function_identity_arguments(p.oid) = 'p_week_start date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f93$;
DO $f94$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_portfolio_saturation' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f94$;
DO $f95$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_regional_coverage' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f95$;
DO $f96$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'upsert_company' AND pg_get_function_identity_arguments(p.oid) = 'p_cnpj text, p_nome_crm text, p_email text, p_telefone text, p_endereco text, p_cidade text, p_uf text, p_cep text';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f96$;
DO $f97$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_system_activity_summary' AND pg_get_function_identity_arguments(p.oid) = 'p_hours integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f97$;
DO $f98$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_heatmap_by_uf' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f98$;
DO $f99$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_company_timeline' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f99$;
DO $f100$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_commission_ranking' AND pg_get_function_identity_arguments(p.oid) = 'p_start_date date, p_end_date date, p_taxa_comissao numeric';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f100$;
DO $f101$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salespeople_activity' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f101$;
DO $f102$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'fn_get_product_ai_context' AND pg_get_function_identity_arguments(p.oid) = 'p_product_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f102$;
DO $f103$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_abc_analysis' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f103$;
DO $f104$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_system_snapshot' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f104$;
DO $f105$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salesperson_dashboard' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f105$;
DO $f106$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'find_companies_same_city' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f106$;
DO $f107$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_goals_tracking' AND pg_get_function_identity_arguments(p.oid) = 'p_meta_interacoes_dia integer, p_meta_clientes_mes integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f107$;
DO $f108$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'reschedule_followup' AND pg_get_function_identity_arguments(p.oid) = 'p_interaction_id uuid, p_new_date timestamp with time zone';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f108$;
DO $f109$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'register_email' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_vendedor_id integer, p_resumo text, p_data_followup timestamp with time zone';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f109$;
DO $f110$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_team_productivity_report' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f110$;
DO $f111$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_tasks' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_include_overdue boolean';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f111$;
DO $f112$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_related_companies' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f112$;
DO $f113$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pipeline_by_salesperson' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f113$;
DO $f114$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_pending_notifications' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f114$;
DO $f115$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'generate_daily_report' AND pg_get_function_identity_arguments(p.oid) = 'p_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f115$;
DO $f116$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'calculate_commission' AND pg_get_function_identity_arguments(p.oid) = 'p_deal_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f116$;
DO $f117$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_full_performance_report' AND pg_get_function_identity_arguments(p.oid) = 'p_start_date date, p_end_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f117$;
DO $f118$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'assign_territory' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_ufs text[]';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f118$;
DO $f119$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'resolve_alert' AND pg_get_function_identity_arguments(p.oid) = 'p_alert_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f119$;
DO $f120$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'create_quick_interaction' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid, p_tipo text, p_resumo text, p_vendedor_id integer, p_followup_dias integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f120$;
DO $f121$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_daily_productivity' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f121$;
DO $f122$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'create_reminder_vinculos' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_title text, p_reminder_date timestamp with time zone, p_company_id uuid, p_contact_id uuid, p_deal_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f122$;
DO $f123$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'search_contacts_fuzzy' AND pg_get_function_identity_arguments(p.oid) = 'search_term text, limit_results integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f123$;
DO $f124$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_conversion_funnel' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f124$;
DO $f125$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_sales_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_start_date date, p_end_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f125$;
DO $f126$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_best_contact_times' AND pg_get_function_identity_arguments(p.oid) = 'p_contact_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f126$;
DO $f127$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_overdue_tasks' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f127$;
DO $f128$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_churn_prediction_list' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f128$;
DO $f129$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_churn_risk_analysis' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f129$;
DO $f130$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'widget_alerts' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f130$;
DO $f131$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_response_rate_by_salesperson' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f131$;
DO $f132$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'advanced_company_search' AND pg_get_function_identity_arguments(p.oid) = 'p_query text, p_status text, p_uf text, p_cidade text, p_vendedor_id integer, p_has_interaction boolean, p_cliente_ativado boolean, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f132$;
DO $f133$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_recovery_list' AND pg_get_function_identity_arguments(p.oid) = 'p_days_inactive integer, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f133$;
DO $f134$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_realtime_performance' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f134$;
DO $f135$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salesperson_history' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_months integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f135$;
DO $f136$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'calculate_lead_score_full' AND pg_get_function_identity_arguments(p.oid) = 'p_company_id uuid';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f136$;
DO $f137$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_weekly_plan' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f137$;
DO $f138$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_hot_leads_ranked' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f138$;
DO $f139$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'compare_salespeople' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_ids integer[], p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f139$;
DO $f140$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_geographic_analysis' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f140$;
DO $f141$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_daily_productivity' AND pg_get_function_identity_arguments(p.oid) = 'p_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f141$;
DO $f142$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_active_conversations' AND pg_get_function_identity_arguments(p.oid) = 'p_user_id uuid, p_hours integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f142$;
DO $f143$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'export_companies_csv_v2' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_status text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f143$;
DO $f144$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'list_salespeople_with_metrics' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f144$;
DO $f145$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_channel_effectiveness' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f145$;
DO $f146$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_upsell_candidates' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f146$;
DO $f147$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_salespeople_ranking' AND pg_get_function_identity_arguments(p.oid) = 'p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f147$;
DO $f148$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'generate_smart_alerts' AND pg_get_function_identity_arguments(p.oid) = '';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f148$;
DO $f149$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_daily_agenda' AND pg_get_function_identity_arguments(p.oid) = 'p_vendedor_id integer, p_date date';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> false) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', f);
  END IF;
END $f149$;
DO $f150$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_first_purchase_analysis' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f150$;
DO $f151$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'get_new_customers_report' AND pg_get_function_identity_arguments(p.oid) = 'p_days integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f151$;
DO $f152$ DECLARE f regprocedure;
BEGIN
  SELECT p.oid::regprocedure INTO f FROM pg_proc p WHERE p.pronamespace = 'public'::regnamespace AND p.proname = 'autocomplete_companies' AND pg_get_function_identity_arguments(p.oid) = 'p_query text, p_limit integer';
  IF f IS NOT NULL AND (has_function_privilege('anon', f, 'execute') <> false OR has_function_privilege('authenticated', f, 'execute') <> true) THEN
    EXECUTE format('REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated', f);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', f);
  END IF;
END $f152$;
DO $t153$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."abm_account_plans"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."abm_account_plans" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."abm_account_plans" TO authenticated';
  END IF;
END $t153$;
DO $t154$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."abm_accounts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."abm_accounts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."abm_accounts" TO authenticated';
  END IF;
END $t154$;
DO $t155$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."abm_buying_committee"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."abm_buying_committee" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."abm_buying_committee" TO authenticated';
  END IF;
END $t155$;
DO $t156$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."abm_campaigns"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."abm_campaigns" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."abm_campaigns" TO authenticated';
  END IF;
END $t156$;
DO $t157$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."abm_whitespace_opportunities"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."abm_whitespace_opportunities" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."abm_whitespace_opportunities" TO authenticated';
  END IF;
END $t157$;
DO $t158$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."access_blocked_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."access_blocked_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."access_blocked_log" TO authenticated';
  END IF;
END $t158$;
DO $t159$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."access_security_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."access_security_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."access_security_settings" TO authenticated';
  END IF;
END $t159$;
DO $t160$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."achievements"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."achievements" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."achievements" TO authenticated';
  END IF;
END $t160$;
DO $t161$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."activities"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."activities" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."activities" TO authenticated';
  END IF;
END $t161$;
DO $t162$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."activity_feed"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."activity_feed" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."activity_feed" TO authenticated';
  END IF;
END $t162$;
DO $t163$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_chat_messages"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ai_chat_messages" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ai_chat_messages" TO authenticated';
  END IF;
END $t163$;
DO $t164$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_chat_threads"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ai_chat_threads" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ai_chat_threads" TO authenticated';
  END IF;
END $t164$;
DO $t165$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_gateway_metrics_2026_09"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."ai_gateway_metrics_2026_09" FROM authenticated';
  END IF;
END $t165$;
DO $t166$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_gateway_metrics_2026_10"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."ai_gateway_metrics_2026_10" FROM authenticated';
  END IF;
END $t166$;
DO $t167$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_gateway_metrics_2026_11"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."ai_gateway_metrics_2026_11" FROM authenticated';
  END IF;
END $t167$;
DO $t168$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_gateway_metrics_2026_12"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."ai_gateway_metrics_2026_12" FROM authenticated';
  END IF;
END $t168$;
DO $t169$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_gateway_metrics_2027_01"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."ai_gateway_metrics_2027_01" FROM authenticated';
  END IF;
END $t169$;
DO $t170$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_recommendation_audit_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ai_recommendation_audit_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ai_recommendation_audit_logs" TO authenticated';
  END IF;
END $t170$;
DO $t171$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_recommendation_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ai_recommendation_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ai_recommendation_logs" TO authenticated';
  END IF;
END $t171$;
DO $t172$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ai_tone_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ai_tone_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ai_tone_preferences" TO authenticated';
  END IF;
END $t172$;
DO $t173$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."alert_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."alert_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."alert_rules" TO authenticated';
  END IF;
END $t173$;
DO $t174$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."alerts" TO authenticated';
  END IF;
END $t174$;
DO $t175$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."applied_objection_responses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."applied_objection_responses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."applied_objection_responses" TO authenticated';
  END IF;
END $t175$;
DO $t176$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."asia_upload_mapping"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."asia_upload_mapping" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."asia_upload_mapping" TO authenticated';
  END IF;
END $t176$;
DO $t177$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."attribution_models_cache"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."attribution_models_cache" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."attribution_models_cache" TO authenticated';
  END IF;
END $t177$;
DO $t178$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."attribution_touchpoints"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."attribution_touchpoints" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."attribution_touchpoints" TO authenticated';
  END IF;
END $t178$;
DO $t179$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."automation_executions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."automation_executions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."automation_executions" TO authenticated';
  END IF;
END $t179$;
DO $t180$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."automation_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."automation_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."automation_logs" TO authenticated';
  END IF;
END $t180$;
DO $t181$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."automation_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."automation_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."automation_rules" TO authenticated';
  END IF;
END $t181$;
DO $t182$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."automations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."automations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."automations" TO authenticated';
  END IF;
END $t182$;
DO $t183$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."badges"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."badges" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."badges" TO authenticated';
  END IF;
END $t183$;
DO $t184$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."battle_cards"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."battle_cards" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."battle_cards" TO authenticated';
  END IF;
END $t184$;
DO $t185$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."behavioral_insight_feedback"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."behavioral_insight_feedback" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."behavioral_insight_feedback" TO authenticated';
  END IF;
END $t185$;
DO $t186$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."behavioral_profile_regen_queue"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."behavioral_profile_regen_queue" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT ON public."behavioral_profile_regen_queue" TO authenticated';
  END IF;
END $t186$;
DO $t187$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."brain_dominance_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."brain_dominance_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."brain_dominance_analysis" TO authenticated';
  END IF;
END $t187$;
DO $t188$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cadence_enrollments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cadence_enrollments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cadence_enrollments" TO authenticated';
  END IF;
END $t188$;
DO $t189$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."calendar_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."calendar_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."calendar_events" TO authenticated';
  END IF;
END $t189$;
DO $t190$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."call_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."call_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."call_logs" TO authenticated';
  END IF;
END $t190$;
DO $t191$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."campaign_members"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."campaign_members" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."campaign_members" TO authenticated';
  END IF;
END $t191$;
DO $t192$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."campaign_recipients"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."campaign_recipients" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."campaign_recipients" TO authenticated';
  END IF;
END $t192$;
DO $t193$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."campaigns"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."campaigns" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."campaigns" TO authenticated';
  END IF;
END $t193$;
DO $t194$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."canned_responses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."canned_responses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."canned_responses" TO authenticated';
  END IF;
END $t194$;
DO $t195$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carrier_evaluations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carrier_evaluations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carrier_evaluations" TO authenticated';
  END IF;
END $t195$;
DO $t196$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carrier_homologations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carrier_homologations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carrier_homologations" TO authenticated';
  END IF;
END $t196$;
DO $t197$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carrier_qualification_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carrier_qualification_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carrier_qualification_config" TO authenticated';
  END IF;
END $t197$;
DO $t198$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carrier_score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carrier_score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carrier_score_history" TO authenticated';
  END IF;
END $t198$;
DO $t199$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carrier_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carrier_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carrier_scores" TO authenticated';
  END IF;
END $t199$;
DO $t200$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."carriers"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."carriers" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."carriers" TO authenticated';
  END IF;
END $t200$;
DO $t201$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."churn_predictions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."churn_predictions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."churn_predictions" TO authenticated';
  END IF;
END $t201$;
DO $t202$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."churn_risk_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."churn_risk_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."churn_risk_scores" TO authenticated';
  END IF;
END $t202$;
DO $t203$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cidades"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cidades" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cidades" TO authenticated';
  END IF;
END $t203$;
DO $t204$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."city_whitelist"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."city_whitelist" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."city_whitelist" TO authenticated';
  END IF;
END $t204$;
DO $t205$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."client_values"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."client_values" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."client_values" TO authenticated';
  END IF;
END $t205$;
DO $t206$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."clients"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."clients" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."clients" TO authenticated';
  END IF;
END $t206$;
DO $t207$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."closing_moment_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."closing_moment_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."closing_moment_analysis" TO authenticated';
  END IF;
END $t207$;
DO $t208$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cnaes"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cnaes" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cnaes" TO authenticated';
  END IF;
END $t208$;
DO $t209$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."coaching_scorecards"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."coaching_scorecards" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."coaching_scorecards" TO authenticated';
  END IF;
END $t209$;
DO $t210$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cognitive_bias_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cognitive_bias_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cognitive_bias_history" TO authenticated';
  END IF;
END $t210$;
DO $t211$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."commission_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."commission_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."commission_rules" TO authenticated';
  END IF;
END $t211$;
DO $t212$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."commissions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."commissions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."commissions" TO authenticated';
  END IF;
END $t212$;
DO $t213$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."communication_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."communication_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."communication_preferences" TO authenticated';
  END IF;
END $t213$;
DO $t214$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."companies"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."companies" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."companies" TO authenticated';
  END IF;
END $t214$;
DO $t215$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_addresses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_addresses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_addresses" TO authenticated';
  END IF;
END $t215$;
DO $t216$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_cadences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_cadences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_cadences" TO authenticated';
  END IF;
END $t216$;
DO $t217$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_cnaes"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_cnaes" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_cnaes" TO authenticated';
  END IF;
END $t217$;
DO $t218$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_emails"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_emails" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_emails" TO authenticated';
  END IF;
END $t218$;
DO $t219$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_phones"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_phones" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_phones" TO authenticated';
  END IF;
END $t219$;
DO $t220$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_rfm_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_rfm_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_rfm_scores" TO authenticated';
  END IF;
END $t220$;
DO $t221$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_social_media"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_social_media" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_social_media" TO authenticated';
  END IF;
END $t221$;
DO $t222$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."company_stakeholder_map"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."company_stakeholder_map" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."company_stakeholder_map" TO authenticated';
  END IF;
END $t222$;
DO $t223$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."compatibility_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."compatibility_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."compatibility_alerts" TO authenticated';
  END IF;
END $t223$;
DO $t224$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."compatibility_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."compatibility_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."compatibility_settings" TO authenticated';
  END IF;
END $t224$;
DO $t225$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."competitors"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."competitors" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."competitors" TO authenticated';
  END IF;
END $t225$;
DO $t226$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."config_regras_negocio"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."config_regras_negocio" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."config_regras_negocio" TO authenticated';
  END IF;
END $t226$;
DO $t227$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."connection_anomalies"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."connection_anomalies" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."connection_anomalies" TO authenticated';
  END IF;
END $t227$;
DO $t228$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."connection_configs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."connection_configs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."connection_configs" TO authenticated';
  END IF;
END $t228$;
DO $t229$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."connection_quotas"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."connection_quotas" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."connection_quotas" TO authenticated';
  END IF;
END $t229$;
DO $t230$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."connection_test_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."connection_test_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."connection_test_logs" TO authenticated';
  END IF;
END $t230$;
DO $t231$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."connector_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."connector_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."connector_log" TO authenticated';
  END IF;
END $t231$;
DO $t232$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_addresses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_addresses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_addresses" TO authenticated';
  END IF;
END $t232$;
DO $t233$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_analytical_profile_versions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_analytical_profile_versions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_analytical_profile_versions" TO authenticated';
  END IF;
END $t233$;
DO $t234$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_analytical_profiles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_analytical_profiles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_analytical_profiles" TO authenticated';
  END IF;
END $t234$;
DO $t235$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_automation_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_automation_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_automation_settings" TO authenticated';
  END IF;
END $t235$;
DO $t236$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_behavior"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_behavior" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_behavior" TO authenticated';
  END IF;
END $t236$;
DO $t237$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_business_context"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_business_context" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_business_context" TO authenticated';
  END IF;
END $t237$;
DO $t238$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_cadence"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_cadence" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_cadence" TO authenticated';
  END IF;
END $t238$;
DO $t239$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_cadence_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_cadence_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_cadence_audit" TO authenticated';
  END IF;
END $t239$;
DO $t240$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_communication_style"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_communication_style" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."contact_communication_style" TO authenticated';
  END IF;
END $t240$;
DO $t241$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_decision_making"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_decision_making" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_decision_making" TO authenticated';
  END IF;
END $t241$;
DO $t242$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_emails"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_emails" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_emails" TO authenticated';
  END IF;
END $t242$;
DO $t243$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_eq_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_eq_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."contact_eq_scores" TO authenticated';
  END IF;
END $t243$;
DO $t244$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_family_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_family_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_family_history" TO authenticated';
  END IF;
END $t244$;
DO $t245$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_influence"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_influence" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_influence" TO authenticated';
  END IF;
END $t245$;
DO $t246$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_metaprograms"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_metaprograms" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_metaprograms" TO authenticated';
  END IF;
END $t246$;
DO $t247$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_next_actions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_next_actions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_next_actions" TO authenticated';
  END IF;
END $t247$;
DO $t248$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_notes"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_notes" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_notes" TO authenticated';
  END IF;
END $t248$;
DO $t249$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_objection_scripts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_objection_scripts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_objection_scripts" TO authenticated';
  END IF;
END $t249$;
DO $t250$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_personality"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_personality" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_personality" TO authenticated';
  END IF;
END $t250$;
DO $t251$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_phones"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_phones" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_phones" TO authenticated';
  END IF;
END $t251$;
DO $t252$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_predictive_roadmap"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_predictive_roadmap" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_predictive_roadmap" TO authenticated';
  END IF;
END $t252$;
DO $t253$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_preferences" TO authenticated';
  END IF;
END $t253$;
DO $t254$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_preferences_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_preferences_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_preferences_audit" TO authenticated';
  END IF;
END $t254$;
DO $t255$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_rapport_strategy"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_rapport_strategy" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_rapport_strategy" TO authenticated';
  END IF;
END $t255$;
DO $t256$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_relatives"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_relatives" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_relatives" TO authenticated';
  END IF;
END $t256$;
DO $t257$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_relatives_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_relatives_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_relatives_audit" TO authenticated';
  END IF;
END $t257$;
DO $t258$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_report_overrides"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_report_overrides" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_report_overrides" TO authenticated';
  END IF;
END $t258$;
DO $t259$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_social_media"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_social_media" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_social_media" TO authenticated';
  END IF;
END $t259$;
DO $t260$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_time_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_time_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_time_analysis" TO authenticated';
  END IF;
END $t260$;
DO $t261$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_time_analysis_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_time_analysis_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contact_time_analysis_audit" TO authenticated';
  END IF;
END $t261$;
DO $t262$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_trigger_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_trigger_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."contact_trigger_preferences" TO authenticated';
  END IF;
END $t262$;
DO $t263$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contact_values"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contact_values" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."contact_values" TO authenticated';
  END IF;
END $t263$;
DO $t264$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."contacts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."contacts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."contacts" TO authenticated';
  END IF;
END $t264$;
DO $t265$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."conversation_analyses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."conversation_analyses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."conversation_analyses" TO authenticated';
  END IF;
END $t265$;
DO $t266$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."conversation_topics_catalog"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."conversation_topics_catalog" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."conversation_topics_catalog" TO authenticated';
  END IF;
END $t266$;
DO $t267$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."conversational_search_cache"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."conversational_search_cache" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."conversational_search_cache" TO authenticated';
  END IF;
END $t267$;
DO $t268$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."coop_sistemas"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."coop_sistemas" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."coop_sistemas" TO authenticated';
  END IF;
END $t268$;
DO $t269$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_alerts" TO authenticated';
  END IF;
END $t269$;
DO $t270$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_automation_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_automation_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_automation_logs" TO authenticated';
  END IF;
END $t270$;
DO $t271$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_automation_reprocess_queue"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_automation_reprocess_queue" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_automation_reprocess_queue" TO authenticated';
  END IF;
END $t271$;
DO $t272$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_cadence_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_cadence_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_cadence_rules" TO authenticated';
  END IF;
END $t272$;
DO $t273$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_consent_audit_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_consent_audit_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_consent_audit_logs" TO authenticated';
  END IF;
END $t273$;
DO $t274$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_metric_overrides"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_metric_overrides" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_metric_overrides" TO authenticated';
  END IF;
END $t274$;
DO $t275$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_objection_intelligence"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_objection_intelligence" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_objection_intelligence" TO authenticated';
  END IF;
END $t275$;
DO $t276$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."crm_relationship_audit_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."crm_relationship_audit_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."crm_relationship_audit_logs" TO authenticated';
  END IF;
END $t276$;
DO $t277$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cs_accounts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cs_accounts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cs_accounts" TO authenticated';
  END IF;
END $t277$;
DO $t278$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cs_health_signals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cs_health_signals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cs_health_signals" TO authenticated';
  END IF;
END $t278$;
DO $t279$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cs_nps_responses"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cs_nps_responses" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cs_nps_responses" TO authenticated';
  END IF;
END $t279$;
DO $t280$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cs_qbrs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cs_qbrs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cs_qbrs" TO authenticated';
  END IF;
END $t280$;
DO $t281$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."cs_renewals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."cs_renewals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."cs_renewals" TO authenticated';
  END IF;
END $t281$;
DO $t282$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."csat_surveys"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."csat_surveys" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."csat_surveys" TO authenticated';
  END IF;
END $t282$;
DO $t283$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."custom_field_values"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."custom_field_values" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."custom_field_values" TO authenticated';
  END IF;
END $t283$;
DO $t284$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."custom_fields"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."custom_fields" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."custom_fields" TO authenticated';
  END IF;
END $t284$;
DO $t285$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."customer_ownership_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."customer_ownership_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."customer_ownership_history" TO authenticated';
  END IF;
END $t285$;
DO $t286$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."customer_sdr_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."customer_sdr_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."customer_sdr_history" TO authenticated';
  END IF;
END $t286$;
DO $t287$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."customers"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."customers" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."customers" TO authenticated';
  END IF;
END $t287$;
DO $t288$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."daily_challenges"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."daily_challenges" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."daily_challenges" TO authenticated';
  END IF;
END $t288$;
DO $t289$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."dashboard_layouts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."dashboard_layouts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."dashboard_layouts" TO authenticated';
  END IF;
END $t289$;
DO $t290$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."data_quality_audits"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."data_quality_audits" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."data_quality_audits" TO authenticated';
  END IF;
END $t290$;
DO $t291$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."data_retention_policies"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."data_retention_policies" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."data_retention_policies" TO authenticated';
  END IF;
END $t291$;
DO $t292$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_competitors"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_competitors" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_competitors" TO authenticated';
  END IF;
END $t292$;
DO $t293$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_forecasts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_forecasts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_forecasts" TO authenticated';
  END IF;
END $t293$;
DO $t294$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_room_activities"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_room_activities" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_room_activities" TO authenticated';
  END IF;
END $t294$;
DO $t295$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_room_comments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_room_comments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_room_comments" TO authenticated';
  END IF;
END $t295$;
DO $t296$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_room_documents"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_room_documents" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_room_documents" TO authenticated';
  END IF;
END $t296$;
DO $t297$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_room_milestones"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_room_milestones" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_room_milestones" TO authenticated';
  END IF;
END $t297$;
DO $t298$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_room_stakeholders"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_room_stakeholders" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_room_stakeholders" TO authenticated';
  END IF;
END $t298$;
DO $t299$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_rooms"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_rooms" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_rooms" TO authenticated';
  END IF;
END $t299$;
DO $t300$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deal_velocity_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deal_velocity_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deal_velocity_analysis" TO authenticated';
  END IF;
END $t300$;
DO $t301$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."deals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."deals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."deals" TO authenticated';
  END IF;
END $t301$;
DO $t302$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."decision_criteria"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."decision_criteria" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."decision_criteria" TO authenticated';
  END IF;
END $t302$;
DO $t303$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."device_login_notifications"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."device_login_notifications" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."device_login_notifications" TO authenticated';
  END IF;
END $t303$;
DO $t304$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."digest_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."digest_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."digest_history" TO authenticated';
  END IF;
END $t304$;
DO $t305$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_analysis_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_analysis_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_analysis_history" TO authenticated';
  END IF;
END $t305$;
DO $t306$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_analysis_history_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_analysis_history_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_analysis_history_audit" TO authenticated';
  END IF;
END $t306$;
DO $t307$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_assessments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_assessments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."disc_assessments" TO authenticated';
  END IF;
END $t307$;
DO $t308$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_communication_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_communication_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_communication_logs" TO authenticated';
  END IF;
END $t308$;
DO $t309$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_conversion_metrics"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_conversion_metrics" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_conversion_metrics" TO authenticated';
  END IF;
END $t309$;
DO $t310$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_profile_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_profile_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_profile_config" TO authenticated';
  END IF;
END $t310$;
DO $t311$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."disc_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."disc_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."disc_templates" TO authenticated';
  END IF;
END $t311$;
DO $t312$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."document_signatures"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."document_signatures" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."document_signatures" TO authenticated';
  END IF;
END $t312$;
DO $t313$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."document_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."document_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."document_templates" TO authenticated';
  END IF;
END $t313$;
DO $t314$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."document_views"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."document_views" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."document_views" TO authenticated';
  END IF;
END $t314$;
DO $t315$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."documents"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."documents" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."documents" TO authenticated';
  END IF;
END $t315$;
DO $t316$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."economic_group_members"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."economic_group_members" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."economic_group_members" TO authenticated';
  END IF;
END $t316$;
DO $t317$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."economic_groups"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."economic_groups" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."economic_groups" TO authenticated';
  END IF;
END $t317$;
DO $t318$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."email_campaigns"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."email_campaigns" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."email_campaigns" TO authenticated';
  END IF;
END $t318$;
DO $t319$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."email_finder_results"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."email_finder_results" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."email_finder_results" TO authenticated';
  END IF;
END $t319$;
DO $t320$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."email_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."email_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."email_logs" TO authenticated';
  END IF;
END $t320$;
DO $t321$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."email_thread_summaries"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."email_thread_summaries" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."email_thread_summaries" TO authenticated';
  END IF;
END $t321$;
DO $t322$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."email_verifications"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."email_verifications" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."email_verifications" TO authenticated';
  END IF;
END $t322$;
DO $t323$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."embedding_configs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."embedding_configs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."embedding_configs" TO authenticated';
  END IF;
END $t323$;
DO $t324$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."emotional_anchors"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."emotional_anchors" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."emotional_anchors" TO authenticated';
  END IF;
END $t324$;
DO $t325$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."emotional_states_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."emotional_states_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."emotional_states_history" TO authenticated';
  END IF;
END $t325$;
DO $t326$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."emotional_trend_snapshots"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."emotional_trend_snapshots" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."emotional_trend_snapshots" TO authenticated';
  END IF;
END $t326$;
DO $t327$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."entity_relationships"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."entity_relationships" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."entity_relationships" TO authenticated';
  END IF;
END $t327$;
DO $t328$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."eq_analysis_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."eq_analysis_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."eq_analysis_history" TO authenticated';
  END IF;
END $t328$;
DO $t329$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."error_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."error_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."error_logs" TO authenticated';
  END IF;
END $t329$;
DO $t330$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."estados"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."estados" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."estados" TO authenticated';
  END IF;
END $t330$;
DO $t331$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."favorite_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."favorite_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."favorite_templates" TO authenticated';
  END IF;
END $t331$;
DO $t332$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."favorites"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."favorites" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."favorites" TO authenticated';
  END IF;
END $t332$;
DO $t333$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."feature_flags"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."feature_flags" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."feature_flags" TO authenticated';
  END IF;
END $t333$;
DO $t334$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ficha360_conversation_summaries"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ficha360_conversation_summaries" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ficha360_conversation_summaries" TO authenticated';
  END IF;
END $t334$;
DO $t335$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."follow_up_approvals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."follow_up_approvals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."follow_up_approvals" TO authenticated';
  END IF;
END $t335$;
DO $t336$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."follow_up_approvals_v2"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."follow_up_approvals_v2" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."follow_up_approvals_v2" TO authenticated';
  END IF;
END $t336$;
DO $t337$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."forecast_categories_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."forecast_categories_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."forecast_categories_history" TO authenticated';
  END IF;
END $t337$;
DO $t338$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."forecast_periods"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."forecast_periods" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."forecast_periods" TO authenticated';
  END IF;
END $t338$;
DO $t339$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."forecast_quota_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."forecast_quota_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."forecast_quota_settings" TO authenticated';
  END IF;
END $t339$;
DO $t340$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."forecast_snapshots"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."forecast_snapshots" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."forecast_snapshots" TO authenticated';
  END IF;
END $t340$;
DO $t341$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."form_submissions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."form_submissions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."form_submissions" TO authenticated';
  END IF;
END $t341$;
DO $t342$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."forms"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."forms" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."forms" TO authenticated';
  END IF;
END $t342$;
DO $t343$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."geo_allowed_countries"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."geo_allowed_countries" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."geo_allowed_countries" TO authenticated';
  END IF;
END $t343$;
DO $t344$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."grupos_economicos"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."grupos_economicos" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."grupos_economicos" TO authenticated';
  END IF;
END $t344$;
DO $t345$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."guardrail_ml_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."guardrail_ml_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."guardrail_ml_logs" TO authenticated';
  END IF;
END $t345$;
DO $t346$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."handoff_requests"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."handoff_requests" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."handoff_requests" TO authenticated';
  END IF;
END $t346$;
DO $t347$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."health_alert_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."health_alert_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."health_alert_settings" TO authenticated';
  END IF;
END $t347$;
DO $t348$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."health_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."health_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."health_alerts" TO authenticated';
  END IF;
END $t348$;
DO $t349$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."hidden_objections"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."hidden_objections" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."hidden_objections" TO authenticated';
  END IF;
END $t349$;
DO $t350$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."inactivity_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."inactivity_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."inactivity_alerts" TO authenticated';
  END IF;
END $t350$;
DO $t351$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."incoming_webhook_dlq"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."incoming_webhook_dlq" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."incoming_webhook_dlq" TO authenticated';
  END IF;
END $t351$;
DO $t352$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."incoming_webhook_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."incoming_webhook_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."incoming_webhook_logs" TO authenticated';
  END IF;
END $t352$;
DO $t353$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."incoming_webhooks"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."incoming_webhooks" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."incoming_webhooks" TO authenticated';
  END IF;
END $t353$;
DO $t354$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."insights"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."insights" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."insights" TO authenticated';
  END IF;
END $t354$;
DO $t355$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."integrations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."integrations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."integrations" TO authenticated';
  END IF;
END $t355$;
DO $t356$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."intent_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."intent_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."intent_scores" TO authenticated';
  END IF;
END $t356$;
DO $t357$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."intent_signals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."intent_signals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."intent_signals" TO authenticated';
  END IF;
END $t357$;
DO $t358$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."intent_tracking_pixels"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."intent_tracking_pixels" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."intent_tracking_pixels" TO authenticated';
  END IF;
END $t358$;
DO $t359$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."interaction_summaries"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."interaction_summaries" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."interaction_summaries" TO authenticated';
  END IF;
END $t359$;
DO $t360$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."interaction_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."interaction_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."interaction_templates" TO authenticated';
  END IF;
END $t360$;
DO $t361$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."interactions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."interactions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."interactions" TO authenticated';
  END IF;
END $t361$;
DO $t362$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."interactions_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."interactions_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."interactions_audit" TO authenticated';
  END IF;
END $t362$;
DO $t363$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ip_whitelist"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ip_whitelist" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ip_whitelist" TO authenticated';
  END IF;
END $t363$;
DO $t364$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."knowledge_base_articles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."knowledge_base_articles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."knowledge_base_articles" TO authenticated';
  END IF;
END $t364$;
DO $t365$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."landing_page_submissions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."landing_page_submissions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."landing_page_submissions" TO authenticated';
  END IF;
END $t365$;
DO $t366$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."landing_pages"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."landing_pages" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."landing_pages" TO authenticated';
  END IF;
END $t366$;
DO $t367$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_assignments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_assignments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_assignments" TO authenticated';
  END IF;
END $t367$;
DO $t368$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_magnet_downloads"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_magnet_downloads" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_magnet_downloads" TO authenticated';
  END IF;
END $t368$;
DO $t369$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_magnets"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_magnets" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_magnets" TO authenticated';
  END IF;
END $t369$;
DO $t370$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_routing_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_routing_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_routing_rules" TO authenticated';
  END IF;
END $t370$;
DO $t371$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_config" TO authenticated';
  END IF;
END $t371$;
DO $t372$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_history" TO authenticated';
  END IF;
END $t372$;
DO $t373$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_recompute_queue"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_recompute_queue" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_recompute_queue" TO authenticated';
  END IF;
END $t373$;
DO $t374$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_rules" TO authenticated';
  END IF;
END $t374$;
DO $t375$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_threshold_automations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_threshold_automations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_threshold_automations" TO authenticated';
  END IF;
END $t375$;
DO $t376$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_threshold_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_threshold_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_threshold_log" TO authenticated';
  END IF;
END $t376$;
DO $t377$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_score_thresholds"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_score_thresholds" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_score_thresholds" TO authenticated';
  END IF;
END $t377$;
DO $t378$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_scores" TO authenticated';
  END IF;
END $t378$;
DO $t379$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lead_sources"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lead_sources" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lead_sources" TO authenticated';
  END IF;
END $t379$;
DO $t380$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."leads"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."leads" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."leads" TO authenticated';
  END IF;
END $t380$;
DO $t381$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."life_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."life_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."life_events" TO authenticated';
  END IF;
END $t381$;
DO $t382$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."life_events_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."life_events_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."life_events_history" TO authenticated';
  END IF;
END $t382$;
DO $t383$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."login_attempts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."login_attempts" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."login_attempts" TO authenticated';
  END IF;
END $t383$;
DO $t384$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."loss_reasons"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."loss_reasons" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."loss_reasons" TO authenticated';
  END IF;
END $t384$;
DO $t385$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lux_intelligence"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lux_intelligence" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lux_intelligence" TO authenticated';
  END IF;
END $t385$;
DO $t386$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."lux_webhook_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."lux_webhook_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."lux_webhook_config" TO authenticated';
  END IF;
END $t386$;
DO $t387$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."marketing_campaign_stats"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."marketing_campaign_stats" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."marketing_campaign_stats" TO authenticated';
  END IF;
END $t387$;
DO $t388$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."marketing_roi_data"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."marketing_roi_data" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."marketing_roi_data" TO authenticated';
  END IF;
END $t388$;
DO $t389$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."mcp_tool_calls"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."mcp_tool_calls" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."mcp_tool_calls" TO authenticated';
  END IF;
END $t389$;
DO $t390$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."meeting_summaries"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."meeting_summaries" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."meeting_summaries" TO authenticated';
  END IF;
END $t390$;
DO $t391$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."meetings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."meetings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."meetings" TO authenticated';
  END IF;
END $t391$;
DO $t392$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."message_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."message_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."message_templates" TO authenticated';
  END IF;
END $t392$;
DO $t393$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."metaprogram_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."metaprogram_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."metaprogram_analysis" TO authenticated';
  END IF;
END $t393$;
DO $t394$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."model_pricing_v2"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."model_pricing_v2" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."model_pricing_v2" TO authenticated';
  END IF;
END $t394$;
DO $t395$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."mql_classifications"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."mql_classifications" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."mql_classifications" TO authenticated';
  END IF;
END $t395$;
DO $t396$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."mql_criteria"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."mql_criteria" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."mql_criteria" TO authenticated';
  END IF;
END $t396$;
DO $t397$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."mv_daily_kpis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> '' THEN
    EXECUTE 'REVOKE ALL ON public."mv_daily_kpis" FROM authenticated';
  END IF;
END $t397$;
DO $t398$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."neuro_behavioral_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."neuro_behavioral_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."neuro_behavioral_history" TO authenticated';
  END IF;
END $t398$;
DO $t399$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."neuro_pnl_sessions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."neuro_pnl_sessions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."neuro_pnl_sessions" TO authenticated';
  END IF;
END $t399$;
DO $t400$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."nlp_extractions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."nlp_extractions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."nlp_extractions" TO authenticated';
  END IF;
END $t400$;
DO $t401$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."nlp_feedback"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."nlp_feedback" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."nlp_feedback" TO authenticated';
  END IF;
END $t401$;
DO $t402$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."notification_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."notification_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."notification_logs" TO authenticated';
  END IF;
END $t402$;
DO $t403$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."notification_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."notification_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."notification_preferences" TO authenticated';
  END IF;
END $t403$;
DO $t404$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."notification_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."notification_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."notification_settings" TO authenticated';
  END IF;
END $t404$;
DO $t405$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."notifications"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."notifications" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."notifications" TO authenticated';
  END IF;
END $t405$;
DO $t406$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."nurturing_enrollments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."nurturing_enrollments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."nurturing_enrollments" TO authenticated';
  END IF;
END $t406$;
DO $t407$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."nurturing_executions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."nurturing_executions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."nurturing_executions" TO authenticated';
  END IF;
END $t407$;
DO $t408$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."nurturing_workflows"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."nurturing_workflows" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."nurturing_workflows" TO authenticated';
  END IF;
END $t408$;
DO $t409$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."oauth_tokens"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."oauth_tokens" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."oauth_tokens" TO authenticated';
  END IF;
END $t409$;
DO $t410$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."objection_example_feedback"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."objection_example_feedback" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."objection_example_feedback" TO authenticated';
  END IF;
END $t410$;
DO $t411$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."objections"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."objections" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."objections" TO authenticated';
  END IF;
END $t411$;
DO $t412$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."offer_suggestions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."offer_suggestions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."offer_suggestions" TO authenticated';
  END IF;
END $t412$;
DO $t413$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."password_reset_requests"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."password_reset_requests" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."password_reset_requests" TO authenticated';
  END IF;
END $t413$;
DO $t414$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."people_intelligence_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."people_intelligence_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."people_intelligence_events" TO authenticated';
  END IF;
END $t414$;
DO $t415$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."permissions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."permissions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."permissions" TO authenticated';
  END IF;
END $t415$;
DO $t416$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."phone_validations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."phone_validations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."phone_validations" TO authenticated';
  END IF;
END $t416$;
DO $t417$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."pipeline_stage_transitions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."pipeline_stage_transitions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."pipeline_stage_transitions" TO authenticated';
  END IF;
END $t417$;
DO $t418$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."pipeline_stages"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."pipeline_stages" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."pipeline_stages" TO authenticated';
  END IF;
END $t418$;
DO $t419$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."pipelines"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."pipelines" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."pipelines" TO authenticated';
  END IF;
END $t419$;
DO $t420$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."playbook_usage_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."playbook_usage_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."playbook_usage_log" TO authenticated';
  END IF;
END $t420$;
DO $t421$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."portfolio_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."portfolio_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."portfolio_settings" TO authenticated';
  END IF;
END $t421$;
DO $t422$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."pre_contact_briefings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."pre_contact_briefings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."pre_contact_briefings" TO authenticated';
  END IF;
END $t422$;
DO $t423$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."product_novelties"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."product_novelties" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."product_novelties" TO authenticated';
  END IF;
END $t423$;
DO $t424$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."products"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."products" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."products" TO authenticated';
  END IF;
END $t424$;
DO $t425$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."profiles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."profiles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."profiles" TO authenticated';
  END IF;
END $t425$;
DO $t426$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."proposals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."proposals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."proposals" TO authenticated';
  END IF;
END $t426$;
DO $t427$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."proximo_passo_feedback"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."proximo_passo_feedback" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."proximo_passo_feedback" TO authenticated';
  END IF;
END $t427$;
DO $t428$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."psychographic_audit_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."psychographic_audit_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."psychographic_audit_log" TO authenticated';
  END IF;
END $t428$;
DO $t429$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."purchase_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."purchase_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."purchase_history" TO authenticated';
  END IF;
END $t429$;
DO $t430$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."push_subscriptions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."push_subscriptions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."push_subscriptions" TO authenticated';
  END IF;
END $t430$;
DO $t431$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."query_telemetry"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."query_telemetry" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."query_telemetry" TO authenticated';
  END IF;
END $t431$;
DO $t432$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."quick_notes"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."quick_notes" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."quick_notes" TO authenticated';
  END IF;
END $t432$;
DO $t433$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ragas_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ragas_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ragas_scores" TO authenticated';
  END IF;
END $t433$;
DO $t434$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."rapport_score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."rapport_score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."rapport_score_history" TO authenticated';
  END IF;
END $t434$;
DO $t435$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."redistribution_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."redistribution_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."redistribution_log" TO authenticated';
  END IF;
END $t435$;
DO $t436$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."reframing_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."reframing_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."reframing_analysis" TO authenticated';
  END IF;
END $t436$;
DO $t437$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."reframing_analysis_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."reframing_analysis_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."reframing_analysis_audit" TO authenticated';
  END IF;
END $t437$;
DO $t438$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."relationship_score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."relationship_score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."relationship_score_history" TO authenticated';
  END IF;
END $t438$;
DO $t439$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."reminders"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."reminders" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."reminders" TO authenticated';
  END IF;
END $t439$;
DO $t440$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."revops_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."revops_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."revops_alerts" TO authenticated';
  END IF;
END $t440$;
DO $t441$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."revops_benchmarks"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."revops_benchmarks" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."revops_benchmarks" TO authenticated';
  END IF;
END $t441$;
DO $t442$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."revops_snapshots"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."revops_snapshots" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."revops_snapshots" TO authenticated';
  END IF;
END $t442$;
DO $t443$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."rfm_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."rfm_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."rfm_analysis" TO authenticated';
  END IF;
END $t443$;
DO $t444$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."rfm_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."rfm_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."rfm_history" TO authenticated';
  END IF;
END $t444$;
DO $t445$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."rfm_metrics"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."rfm_metrics" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."rfm_metrics" TO authenticated';
  END IF;
END $t445$;
DO $t446$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."rfm_segment_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."rfm_segment_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."rfm_segment_config" TO authenticated';
  END IF;
END $t446$;
DO $t447$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."role_permissions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."role_permissions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."role_permissions" TO authenticated';
  END IF;
END $t447$;
DO $t448$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_cadences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_cadences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_cadences" TO authenticated';
  END IF;
END $t448$;
DO $t449$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_forecasts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_forecasts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_forecasts" TO authenticated';
  END IF;
END $t449$;
DO $t450$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_goals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_goals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_goals" TO authenticated';
  END IF;
END $t450$;
DO $t451$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_opportunities"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_opportunities" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_opportunities" TO authenticated';
  END IF;
END $t451$;
DO $t452$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_playbooks"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_playbooks" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_playbooks" TO authenticated';
  END IF;
END $t452$;
DO $t453$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_tasks"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_tasks" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_tasks" TO authenticated';
  END IF;
END $t453$;
DO $t454$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sales_team_members"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sales_team_members" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sales_team_members" TO authenticated';
  END IF;
END $t454$;
DO $t455$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."satisfaction_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."satisfaction_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."satisfaction_scores" TO authenticated';
  END IF;
END $t455$;
DO $t456$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."scheduled_visits"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."scheduled_visits" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."scheduled_visits" TO authenticated';
  END IF;
END $t456$;
DO $t457$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."schema_drift_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."schema_drift_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."schema_drift_alerts" TO authenticated';
  END IF;
END $t457$;
DO $t458$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."score_history" TO authenticated';
  END IF;
END $t458$;
DO $t459$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sdr_alert_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sdr_alert_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sdr_alert_history" TO authenticated';
  END IF;
END $t459$;
DO $t460$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sdr_closer_assignments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sdr_closer_assignments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sdr_closer_assignments" TO authenticated';
  END IF;
END $t460$;
DO $t461$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."search_products_cache"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."search_products_cache" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."search_products_cache" TO authenticated';
  END IF;
END $t461$;
DO $t462$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."secret_rotation_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."secret_rotation_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."secret_rotation_log" TO authenticated';
  END IF;
END $t462$;
DO $t463$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."seller_daily_metrics"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."seller_daily_metrics" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."seller_daily_metrics" TO authenticated';
  END IF;
END $t463$;
DO $t464$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."semantic_search_cache"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."semantic_search_cache" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."semantic_search_cache" TO authenticated';
  END IF;
END $t464$;
DO $t465$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sentiment_annotations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sentiment_annotations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sentiment_annotations" TO authenticated';
  END IF;
END $t465$;
DO $t466$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sequence_enrollments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sequence_enrollments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sequence_enrollments" TO authenticated';
  END IF;
END $t466$;
DO $t467$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sequence_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sequence_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sequence_events" TO authenticated';
  END IF;
END $t467$;
DO $t468$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sequence_send_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sequence_send_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sequence_send_log" TO authenticated';
  END IF;
END $t468$;
DO $t469$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sequence_steps"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sequence_steps" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sequence_steps" TO authenticated';
  END IF;
END $t469$;
DO $t470$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sequences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sequences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sequences" TO authenticated';
  END IF;
END $t470$;
DO $t471$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."shared_interests"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."shared_interests" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."shared_interests" TO authenticated';
  END IF;
END $t471$;
DO $t472$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sla_rules"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sla_rules" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sla_rules" TO authenticated';
  END IF;
END $t472$;
DO $t473$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sla_violations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sla_violations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sla_violations" TO authenticated';
  END IF;
END $t473$;
DO $t474$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sm_upload_mapping"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sm_upload_mapping" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sm_upload_mapping" TO authenticated';
  END IF;
END $t474$;
DO $t475$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."smart_notifications"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."smart_notifications" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."smart_notifications" TO authenticated';
  END IF;
END $t475$;
DO $t476$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."smart_reminders"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."smart_reminders" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."smart_reminders" TO authenticated';
  END IF;
END $t476$;
DO $t477$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."smart_segments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."smart_segments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."smart_segments" TO authenticated';
  END IF;
END $t477$;
DO $t478$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sms_campaign_recipients"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sms_campaign_recipients" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sms_campaign_recipients" TO authenticated';
  END IF;
END $t478$;
DO $t479$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sms_campaigns"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sms_campaigns" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sms_campaigns" TO authenticated';
  END IF;
END $t479$;
DO $t480$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sms_opt_outs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sms_opt_outs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sms_opt_outs" TO authenticated';
  END IF;
END $t480$;
DO $t481$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sms_templates"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sms_templates" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sms_templates" TO authenticated';
  END IF;
END $t481$;
DO $t482$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_behavior_analysis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_behavior_analysis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_behavior_analysis" TO authenticated';
  END IF;
END $t482$;
DO $t483$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_consent_audit"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_consent_audit" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_consent_audit" TO authenticated';
  END IF;
END $t483$;
DO $t484$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_insights"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_insights" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_insights" TO authenticated';
  END IF;
END $t484$;
DO $t485$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_life_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_life_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_life_events" TO authenticated';
  END IF;
END $t485$;
DO $t486$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_profiles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_profiles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_profiles" TO authenticated';
  END IF;
END $t486$;
DO $t487$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_scraping_schedule"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_scraping_schedule" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_scraping_schedule" TO authenticated';
  END IF;
END $t487$;
DO $t488$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."social_sync_queue"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."social_sync_queue" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."social_sync_queue" TO authenticated';
  END IF;
END $t488$;
DO $t489$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."staging_portal_sicoob"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."staging_portal_sicoob" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."staging_portal_sicoob" TO authenticated';
  END IF;
END $t489$;
DO $t490$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."stakeholder_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."stakeholder_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."stakeholder_alerts" TO authenticated';
  END IF;
END $t490$;
DO $t491$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."suggested_life_events"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."suggested_life_events" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."suggested_life_events" TO authenticated';
  END IF;
END $t491$;
DO $t492$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."suggested_rapport_intel"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."suggested_rapport_intel" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."suggested_rapport_intel" TO authenticated';
  END IF;
END $t492$;
DO $t493$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."supplier_evaluations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."supplier_evaluations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."supplier_evaluations" TO authenticated';
  END IF;
END $t493$;
DO $t494$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."supplier_homologations"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."supplier_homologations" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."supplier_homologations" TO authenticated';
  END IF;
END $t494$;
DO $t495$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."supplier_qualification_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."supplier_qualification_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."supplier_qualification_config" TO authenticated';
  END IF;
END $t495$;
DO $t496$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."supplier_score_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."supplier_score_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."supplier_score_history" TO authenticated';
  END IF;
END $t496$;
DO $t497$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."supplier_scores"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."supplier_scores" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."supplier_scores" TO authenticated';
  END IF;
END $t497$;
DO $t498$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."suppliers"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."suppliers" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."suppliers" TO authenticated';
  END IF;
END $t498$;
DO $t499$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."support_tickets"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."support_tickets" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."support_tickets" TO authenticated';
  END IF;
END $t499$;
DO $t500$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."sync_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."sync_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."sync_log" TO authenticated';
  END IF;
END $t500$;
DO $t501$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."system_alerts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."system_alerts" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."system_alerts" TO authenticated';
  END IF;
END $t501$;
DO $t502$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."system_config"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."system_config" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."system_config" TO authenticated';
  END IF;
END $t502$;
DO $t503$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."system_health_snapshots"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."system_health_snapshots" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."system_health_snapshots" TO authenticated';
  END IF;
END $t503$;
DO $t504$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."tasks"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."tasks" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."tasks" TO authenticated';
  END IF;
END $t504$;
DO $t505$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."territories"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."territories" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."territories" TO authenticated';
  END IF;
END $t505$;
DO $t506$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."territory_assignments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."territory_assignments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."territory_assignments" TO authenticated';
  END IF;
END $t506$;
DO $t507$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."ticket_comments"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."ticket_comments" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."ticket_comments" TO authenticated';
  END IF;
END $t507$;
DO $t508$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_ab_tests"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_ab_tests" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."trigger_ab_tests" TO authenticated';
  END IF;
END $t508$;
DO $t509$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_bundles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_bundles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."trigger_bundles" TO authenticated';
  END IF;
END $t509$;
DO $t510$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_channel_effectiveness"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_channel_effectiveness" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."trigger_channel_effectiveness" TO authenticated';
  END IF;
END $t510$;
DO $t511$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_intensity_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_intensity_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."trigger_intensity_history" TO authenticated';
  END IF;
END $t511$;
DO $t512$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_usage_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_usage_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."trigger_usage_history" TO authenticated';
  END IF;
END $t512$;
DO $t513$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."trigger_usage_log"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."trigger_usage_log" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."trigger_usage_log" TO authenticated';
  END IF;
END $t513$;
DO $t514$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."uapi_sessions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."uapi_sessions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."uapi_sessions" TO authenticated';
  END IF;
END $t514$;
DO $t515$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_badges"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_badges" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."user_badges" TO authenticated';
  END IF;
END $t515$;
DO $t516$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_contacts_link"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_contacts_link" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."user_contacts_link" TO authenticated';
  END IF;
END $t516$;
DO $t517$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_disc_profile"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_disc_profile" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."user_disc_profile" TO authenticated';
  END IF;
END $t517$;
DO $t518$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_goals"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_goals" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."user_goals" TO authenticated';
  END IF;
END $t518$;
DO $t519$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_known_devices"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_known_devices" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."user_known_devices" TO authenticated';
  END IF;
END $t519$;
DO $t520$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_roles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_roles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."user_roles" TO authenticated';
  END IF;
END $t520$;
DO $t521$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."user_ui_preferences"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."user_ui_preferences" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."user_ui_preferences" TO authenticated';
  END IF;
END $t521$;
DO $t522$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."users"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."users" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."users" TO authenticated';
  END IF;
END $t522$;
DO $t523$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vak_analysis_history"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."vak_analysis_history" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."vak_analysis_history" TO authenticated';
  END IF;
END $t523$;
DO $t524$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vak_profiles"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."vak_profiles" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, SELECT, UPDATE ON public."vak_profiles" TO authenticated';
  END IF;
END $t524$;
DO $t525$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."validation_queue"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."validation_queue" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT ON public."validation_queue" TO authenticated';
  END IF;
END $t525$;
DO $t526$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."visit_checkins"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."visit_checkins" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."visit_checkins" TO authenticated';
  END IF;
END $t526$;
DO $t527$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_cliente_completo"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_cliente_completo" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_cliente_completo" TO authenticated';
  END IF;
END $t527$;
DO $t528$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_cooperativas_estrutura"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_cooperativas_estrutura" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_cooperativas_estrutura" TO authenticated';
  END IF;
END $t528$;
DO $t529$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_empresa_historico_completo"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_empresa_historico_completo" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_empresa_historico_completo" TO authenticated';
  END IF;
END $t529$;
DO $t530$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_empresas_hierarquia"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_empresas_hierarquia" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_empresas_hierarquia" TO authenticated';
  END IF;
END $t530$;
DO $t531$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_recommended_scripts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_recommended_scripts" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_recommended_scripts" TO authenticated';
  END IF;
END $t531$;
DO $t532$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_reframe_suggestions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_reframe_suggestions" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_reframe_suggestions" TO authenticated';
  END IF;
END $t532$;
DO $t533$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_singu_data_health"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."vw_singu_data_health" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."vw_singu_data_health" TO authenticated';
  END IF;
END $t533$;
DO $t534$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_status_clientes"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_status_clientes" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_status_clientes" TO authenticated';
  END IF;
END $t534$;
DO $t535$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."vw_workspace_overview"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."vw_workspace_overview" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."vw_workspace_overview" TO authenticated';
  END IF;
END $t535$;
DO $t536$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."webauthn_credentials"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."webauthn_credentials" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."webauthn_credentials" TO authenticated';
  END IF;
END $t536$;
DO $t537$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."weekly_challenges"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."weekly_challenges" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."weekly_challenges" TO authenticated';
  END IF;
END $t537$;
DO $t538$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."weekly_report_settings"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."weekly_report_settings" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."weekly_report_settings" TO authenticated';
  END IF;
END $t538$;
DO $t539$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."weekly_reports"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."weekly_reports" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."weekly_reports" TO authenticated';
  END IF;
END $t539$;
DO $t540$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_ingestion_logs"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_ingestion_logs" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_ingestion_logs" TO authenticated';
  END IF;
END $t540$;
DO $t541$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_instances"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_instances" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_instances" TO authenticated';
  END IF;
END $t541$;
DO $t542$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_kpis"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_kpis" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_kpis" TO authenticated';
  END IF;
END $t542$;
DO $t543$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_messages"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_messages" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_messages" TO authenticated';
  END IF;
END $t543$;
DO $t544$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_messages_index"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_messages_index" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_messages_index" TO authenticated';
  END IF;
END $t544$;
DO $t545$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."whatsapp_transcriptions"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."whatsapp_transcriptions" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."whatsapp_transcriptions" TO authenticated';
  END IF;
END $t545$;
DO $t546$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."win_loss_insights"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."win_loss_insights" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."win_loss_insights" TO authenticated';
  END IF;
END $t546$;
DO $t547$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."win_loss_reasons"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."win_loss_reasons" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."win_loss_reasons" TO authenticated';
  END IF;
END $t547$;
DO $t548$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."win_loss_records"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."win_loss_records" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."win_loss_records" TO authenticated';
  END IF;
END $t548$;
DO $t549$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."workspace_accounts"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'MAINTAIN,SELECT' THEN
    EXECUTE 'REVOKE ALL ON public."workspace_accounts" FROM authenticated';
    EXECUTE 'GRANT MAINTAIN, SELECT ON public."workspace_accounts" TO authenticated';
  END IF;
END $t549$;
DO $t550$ BEGIN
  IF coalesce((SELECT string_agg(a.privilege_type, ',' ORDER BY a.privilege_type) FROM pg_class c, aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) a
               WHERE c.oid = 'public."xbz_upload_mapping"'::regclass AND a.grantee = 'authenticated'::regrole), '') <> 'DELETE,INSERT,MAINTAIN,SELECT,UPDATE' THEN
    EXECUTE 'REVOKE ALL ON public."xbz_upload_mapping" FROM authenticated';
    EXECUTE 'GRANT DELETE, INSERT, MAINTAIN, SELECT, UPDATE ON public."xbz_upload_mapping" TO authenticated';
  END IF;
END $t550$;
COMMIT;

-- DOWN MIGRATION (Rollback): na produção nada é alterado.
