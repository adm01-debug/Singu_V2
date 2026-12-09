-- Recupera triggers de producao que nunca entraram no repositorio.
--
-- Medido contra o banco de producao cruzando (tabela, momento, evento) e o
-- nome do trigger. O que faltava no repositorio:
--
-- 1. Regras de negocio que nunca disparavam no replay:
--      companies      -> auto_calculate_lead_score, companies_search_vector_update,
--                        trigger_create_deal_on_qualification
--      contacts       -> auto_preencher_nomes_contato, auto_atualizar_nomes_contato,
--                        auto_update_relationship_stage, update_contact_search_vector
--      contact_emails -> trg_normalizar_email
--      interactions   -> check_apelido_on_interaction, sync_interaction_fields,
--                        trigger_log_interaction_activity,
--                        trigger_update_score_on_interaction, set_created_at
--      profiles       -> handle_new_singu_profile, update_profiles_updated_at
--      customers / oauth_tokens / salespeople -> audit_trigger_func
--      deals / proposals -> track_changes
--      deals          -> trigger_log_deal_activity
--      customers      -> sync_company_type_flags (companies.is_customer)
--
-- 2. Manutencao de updated_at nas demais tabelas de negocio.
--
-- Todas as funcoes referenciadas ja existem no repositorio.
-- Idempotente: tabela ausente e trigger ja existente sao ignorados.

DO $trg$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      ('alert_rules', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.alert_rules FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('churn_predictions', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.churn_predictions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('churn_predictions', 'update_churn_predictions_updated_at', 'CREATE TRIGGER update_churn_predictions_updated_at BEFORE UPDATE ON public.churn_predictions FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();'),
      ('clients', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.clients FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('companies', 'companies_search_vector_trigger', 'CREATE TRIGGER companies_search_vector_trigger BEFORE INSERT OR UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION public.companies_search_vector_update();'),
      ('companies', 'trg_auto_lead_score', 'CREATE TRIGGER trg_auto_lead_score BEFORE INSERT OR UPDATE ON public.companies FOR EACH ROW EXECUTE FUNCTION public.auto_calculate_lead_score();'),
      ('companies', 'trg_create_deal_on_qualification', 'CREATE TRIGGER trg_create_deal_on_qualification AFTER UPDATE ON public.companies FOR EACH ROW WHEN ((old.status IS DISTINCT FROM new.status)) EXECUTE FUNCTION public.trigger_create_deal_on_qualification();'),
      ('company_cnaes', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_cnaes FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('company_cnaes', 'tr_company_cnaes_updated_at', 'CREATE TRIGGER tr_company_cnaes_updated_at BEFORE UPDATE ON public.company_cnaes FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();'),
      ('company_rfm_scores', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_rfm_scores FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('company_social_media', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_social_media FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('company_social_media', 'trg_company_social_media_updated', 'CREATE TRIGGER trg_company_social_media_updated BEFORE UPDATE ON public.company_social_media FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();'),
      ('company_stakeholder_map', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.company_stakeholder_map FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('config_regras_negocio', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.config_regras_negocio FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_addresses', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_addresses FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_addresses', 'trg_contact_addresses_updated_at', 'CREATE TRIGGER trg_contact_addresses_updated_at BEFORE UPDATE ON public.contact_addresses FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_addresses', 'trg_set_updated_at', 'CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_addresses FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_emails', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_emails FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_emails', 'trg_contact_emails_normalizar', 'CREATE TRIGGER trg_contact_emails_normalizar BEFORE INSERT OR UPDATE OF email ON public.contact_emails FOR EACH ROW EXECUTE FUNCTION public.trg_normalizar_email();'),
      ('contact_emails', 'trg_set_updated_at', 'CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_emails FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_phones', 'trg_set_updated_at', 'CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.contact_phones FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_social_media', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.contact_social_media FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('contact_social_media', 'trg_contact_social_media_updated', 'CREATE TRIGGER trg_contact_social_media_updated BEFORE UPDATE ON public.contact_social_media FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();'),
      ('contacts', 'tr_contacts_auto_nomes', 'CREATE TRIGGER tr_contacts_auto_nomes BEFORE INSERT ON public.contacts FOR EACH ROW EXECUTE FUNCTION public.auto_preencher_nomes_contato();'),
      ('contacts', 'tr_contacts_search_vector', 'CREATE TRIGGER tr_contacts_search_vector BEFORE INSERT OR UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION public.update_contact_search_vector();'),
      ('contacts', 'tr_contacts_update_nomes', 'CREATE TRIGGER tr_contacts_update_nomes BEFORE UPDATE ON public.contacts FOR EACH ROW EXECUTE FUNCTION public.auto_atualizar_nomes_contato();'),
      ('contacts', 'trg_auto_relationship_stage', 'CREATE TRIGGER trg_auto_relationship_stage BEFORE UPDATE OF relationship_score ON public.contacts FOR EACH ROW WHEN ((new.relationship_score IS DISTINCT FROM old.relationship_score)) EXECUTE FUNCTION public.auto_update_relationship_stage();'),
      ('coop_sistemas', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.coop_sistemas FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('coop_sistemas', 'trg_coop_sistemas_upd', 'CREATE TRIGGER trg_coop_sistemas_upd BEFORE UPDATE ON public.coop_sistemas FOR EACH ROW EXECUTE FUNCTION public.update_coop_updated_at();'),
      ('customer_ownership_history', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.customer_ownership_history FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('customer_sdr_history', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.customer_sdr_history FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('customers', 'audit_customers', 'CREATE TRIGGER audit_customers AFTER INSERT OR DELETE OR UPDATE ON public.customers FOR EACH ROW EXECUTE FUNCTION public.audit_trigger_func();'),
      ('customers', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.customers FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('customers', 'sync_customers_flag', 'CREATE TRIGGER sync_customers_flag AFTER INSERT OR DELETE ON public.customers FOR EACH ROW EXECUTE FUNCTION public.sync_company_type_flags();'),
      ('daily_challenges', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.daily_challenges FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('data_quality_audits', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.data_quality_audits FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('deal_velocity_analysis', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.deal_velocity_analysis FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('deal_velocity_analysis', 'update_deal_velocity_analysis_updated_at', 'CREATE TRIGGER update_deal_velocity_analysis_updated_at BEFORE UPDATE ON public.deal_velocity_analysis FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();'),
      ('deals', 'trg_audit_deals', 'CREATE TRIGGER trg_audit_deals AFTER INSERT OR DELETE OR UPDATE ON public.deals FOR EACH ROW EXECUTE FUNCTION public.track_changes();'),
      ('deals', 'trg_deal_status_change', 'CREATE TRIGGER trg_deal_status_change AFTER UPDATE ON public.deals FOR EACH ROW EXECUTE FUNCTION public.log_deal_status_change();'),
      ('deals', 'trg_log_deal_activity', 'CREATE TRIGGER trg_log_deal_activity AFTER INSERT OR UPDATE ON public.deals FOR EACH ROW EXECUTE FUNCTION public.trigger_log_deal_activity();'),
      ('deals', 'trg_mark_customer', 'CREATE TRIGGER trg_mark_customer AFTER UPDATE ON public.deals FOR EACH ROW EXECUTE FUNCTION public.mark_customer_on_deal_won();'),
      ('deals', 'trg_notify_deal_changes', 'CREATE TRIGGER trg_notify_deal_changes AFTER UPDATE ON public.deals FOR EACH ROW WHEN ((old.status IS DISTINCT FROM new.status)) EXECUTE FUNCTION public.trigger_notify_deal_changes();'),
      ('disc_templates', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.disc_templates FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('disc_templates', 'update_disc_templates_updated_at', 'CREATE TRIGGER update_disc_templates_updated_at BEFORE UPDATE ON public.disc_templates FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();'),
      ('embedding_configs', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.embedding_configs FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('grupos_economicos', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.grupos_economicos FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('interactions', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('interactions', 'tr_interaction_check_apelido', 'CREATE TRIGGER tr_interaction_check_apelido BEFORE INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.check_apelido_on_interaction();'),
      ('interactions', 'tr_interaction_update_score', 'CREATE TRIGGER tr_interaction_update_score AFTER INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.trigger_update_score_on_interaction();'),
      ('interactions', 'tr_sync_interaction_fields', 'CREATE TRIGGER tr_sync_interaction_fields BEFORE INSERT OR UPDATE ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.sync_interaction_fields();'),
      ('interactions', 'trg_interactions_set_created_at', 'CREATE TRIGGER trg_interactions_set_created_at BEFORE INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.set_created_at();'),
      ('interactions', 'trg_log_interaction_activity', 'CREATE TRIGGER trg_log_interaction_activity AFTER INSERT ON public.interactions FOR EACH ROW EXECUTE FUNCTION public.trigger_log_interaction_activity();'),
      ('oauth_tokens', 'audit_oauth_tokens', 'CREATE TRIGGER audit_oauth_tokens AFTER INSERT OR DELETE OR UPDATE ON public.oauth_tokens FOR EACH ROW EXECUTE FUNCTION public.audit_trigger_func();'),
      ('oauth_tokens', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.oauth_tokens FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('offer_suggestions', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.offer_suggestions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('offer_suggestions', 'trg_set_updated_at', 'CREATE TRIGGER trg_set_updated_at BEFORE UPDATE ON public.offer_suggestions FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('portfolio_settings', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.portfolio_settings FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('profiles', 'on_profile_created_singu', 'CREATE TRIGGER on_profile_created_singu AFTER INSERT ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.handle_new_singu_profile();'),
      ('profiles', 'tr_profiles_updated_at', 'CREATE TRIGGER tr_profiles_updated_at BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.update_profiles_updated_at();'),
      ('proposals', 'trg_audit_proposals', 'CREATE TRIGGER trg_audit_proposals AFTER INSERT OR DELETE OR UPDATE ON public.proposals FOR EACH ROW EXECUTE FUNCTION public.track_changes();'),
      ('proposals', 'trg_update_deal_on_proposal', 'CREATE TRIGGER trg_update_deal_on_proposal AFTER UPDATE ON public.proposals FOR EACH ROW WHEN ((old.status IS DISTINCT FROM new.status)) EXECUTE FUNCTION public.trigger_update_deal_on_proposal();'),
      ('sales_tasks', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.sales_tasks FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('salespeople', 'audit_salespeople', 'CREATE TRIGGER audit_salespeople AFTER INSERT OR DELETE OR UPDATE ON public.salespeople FOR EACH ROW EXECUTE FUNCTION public.audit_trigger_func();'),
      ('salespeople', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.salespeople FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('sdr_closer_assignments', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.sdr_closer_assignments FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('users', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('weekly_challenges', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.weekly_challenges FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('workspace_accounts', 'set_updated_at', 'CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.workspace_accounts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();'),
      ('workspace_accounts', 'tr_workspace_accounts_updated', 'CREATE TRIGGER tr_workspace_accounts_updated BEFORE UPDATE ON public.workspace_accounts FOR EACH ROW EXECUTE FUNCTION public.update_workspace_accounts_updated_at();')
    ) AS t(tabela, trigger_nome, ddl)
  LOOP
    IF to_regclass('public.' || r.tabela) IS NULL THEN
      RAISE NOTICE 'trigger %.%: tabela ausente, ignorando', r.tabela, r.trigger_nome;
      CONTINUE;
    END IF;
    IF EXISTS (
      SELECT 1 FROM pg_trigger tg JOIN pg_class c ON c.oid = tg.tgrelid
      WHERE c.relname = r.tabela AND tg.tgname = r.trigger_nome
    ) THEN
      CONTINUE;
    END IF;
    EXECUTE r.ddl;
  END LOOP;
END
$trg$;
