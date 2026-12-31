-- Administrador sÃ³ apaga com o segundo fator (migration 20261231147000), nas tabelas da lista. Quem nÃ£o Ã© administrador segue
-- com a regra de cada tabela; a funÃ§Ã£o do banco e o servidor tambÃ©m.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'apagar.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'apagar.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_aal text, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint; v text;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true), set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text; EXCEPTION WHEN OTHERS THEN v := SQLERRM; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;

CREATE FUNCTION pg_temp.funcao_do_banco() RETURNS void LANGUAGE sql SECURITY DEFINER AS $$ DELETE FROM public.feature_flags WHERE name = 'apagar-prova' $$;

DO $prova$
DECLARE
  adm uuid := gen_random_uuid(); vend uuid := gen_random_uuid(); t text; v text;
  aviso constant text := 'Para apagar, o administrador precisa entrar com o segundo fator';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@apagar.example.invalid' FROM unnest(ARRAY[adm, vend]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@apagar.example.invalid', true FROM unnest(ARRAY[adm, vend]) u ON CONFLICT (id) DO UPDATE SET is_active = true;
  DELETE FROM public.user_roles WHERE user_id IN (adm, vend);
  INSERT INTO public.user_roles(user_id, role) VALUES (adm, 'admin'), (vend, 'salesperson');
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
    v := pg_temp.como(adm, 'aal1', format('DELETE FROM public.%I WHERE false', t));
    -- em produÃ§Ã£o algumas jÃ¡ recusam antes, porque ninguÃ©m logado tem permissÃ£o de apagar nelas
    IF v <> aviso AND v <> 'permission denied for table ' || t THEN RAISE EXCEPTION 'administrador sem segundo fator em %: %', t, v; END IF;
    v := pg_temp.como(adm, 'aal2', format('DELETE FROM public.%I WHERE false', t));
    IF v = aviso THEN RAISE EXCEPTION 'administrador com segundo fator barrado em %', t; END IF;
    v := pg_temp.como(vend, 'aal1', format('DELETE FROM public.%I WHERE false', t));
    IF v = aviso THEN RAISE EXCEPTION 'vendedor barrado em %', t; END IF;
  END LOOP;

  -- nenhuma tabela ficou de fora: onde a regra deixa o administrador apagar, ou ela mesma pede o segundo fator, ou hÃ¡ o aviso
  v := (SELECT string_agg(c.relname, ', ' ORDER BY c.relname) FROM pg_class c
         WHERE c.relnamespace = 'public'::regnamespace AND c.relkind IN ('r', 'p') AND NOT c.relispartition AND has_table_privilege('authenticated', c.oid, 'DELETE')
           AND EXISTS (SELECT 1 FROM pg_policies p WHERE p.schemaname = 'public' AND p.tablename = c.relname AND p.permissive = 'PERMISSIVE' AND p.cmd IN ('DELETE', 'ALL') AND p.qual ~ 'admin' AND p.qual !~ 'aal')
           AND NOT EXISTS (SELECT 1 FROM pg_policies p WHERE p.schemaname = 'public' AND p.tablename = c.relname AND p.permissive = 'RESTRICTIVE' AND p.cmd IN ('DELETE', 'ALL') AND p.qual ~ 'aal2')
           AND NOT EXISTS (SELECT 1 FROM pg_trigger g WHERE g.tgrelid = c.oid AND g.tgname = 'trg_apagar_exige_segundo_fator'));
  IF v IS NOT NULL THEN RAISE EXCEPTION 'administrador apaga sem segundo fator e sem aviso em: %', v; END IF;

  -- uma linha de verdade: sem o segundo fator fica, com ele sai
  INSERT INTO public.feature_flags(name) VALUES ('apagar-prova');
  v := pg_temp.como(adm, 'aal1', 'DELETE FROM public.feature_flags WHERE name = ''apagar-prova''');
  IF v <> aviso OR NOT EXISTS (SELECT 1 FROM public.feature_flags WHERE name = 'apagar-prova') THEN RAISE EXCEPTION 'apagou sem segundo fator: %', v; END IF;
  v := pg_temp.como(adm, 'aal2', 'DELETE FROM public.feature_flags WHERE name = ''apagar-prova''');
  IF v <> '1' THEN RAISE EXCEPTION 'com segundo fator devia apagar: %', v; END IF;
  -- o servidor e as funÃ§Ãµes do banco seguem iguais
  INSERT INTO public.feature_flags(name) VALUES ('apagar-prova');
  v := pg_temp.como(adm, 'aal1', 'SELECT pg_temp.funcao_do_banco()');
  IF v <> '1' OR EXISTS (SELECT 1 FROM public.feature_flags WHERE name = 'apagar-prova') THEN RAISE EXCEPTION 'a funÃ§Ã£o do banco parou de apagar: %', v; END IF;
END $prova$;
SELECT 'apagar_exige_segundo_fator: OK' AS result;
ROLLBACK;
