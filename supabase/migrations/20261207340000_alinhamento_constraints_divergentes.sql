-- Alinha constraints que existem nos dois bancos com definicoes divergentes.
--
-- O replay reconstroi o mesmo objeto em public, mas com dominio menor que o de
-- producao. Efeito real: dado que producao aceita e recusado por um banco
-- reconstruido pelas migrations -- proposta com status de producao, alerta
-- critico, mensagem de ferramenta da IA, ticket em espera, etc.
--
-- Medido contra producao por (tabela, tipo, definicao) depois da migration
-- 20261207330000: 46 objetos divergentes.
--   23 CHECK -> uniao dos valores aceitos (producao + repositorio). Nada que
--               producao aceita hoje passa a ser recusado.
--   17 FK    -> alvo e acao ON DELETE iguais aos de producao. Inclui
--               user_id -> profiles (o repo apontava para auth.users) e
--               deals.company_id ON DELETE CASCADE (producao apaga as
--               propostas junto com a empresa; mantido por paridade).
--
-- Fica de fora contact_sensitive_personal_data_religiao_origem_valida e a
-- ampliacao de contact_sensitive_personal_data_consentimento_obrigatorio:
-- ambas usam religiao_origem, coluna que entra pela PR #602.
-- Ficam de fora tambem 4 divergencias cosmeticas (mesmo conjunto de valores,
-- parenteses/casts/ordem diferentes) e 2 CHECK de repo superset.
--
-- Idempotente: DROP IF EXISTS antes de cada ADD; tabela ausente e registrada
-- por NOTICE e nao interrompe o replay.

DO $al$
DECLARE
  r record;
BEGIN
  -- 1. CHECK: uniao dos dominios (repo + producao)
  FOR r IN
    SELECT * FROM (VALUES
      ('activities', 'activities_type_check', 'CHECK ((type = ANY (ARRAY[''alert_actioned''::text,''alert_created''::text,''alert_dismissed''::text,''alert_triggered''::text,''call_made''::text,''company_created''::text,''company_deleted''::text,''company_updated''::text,''company_viewed''::text,''contact_created''::text,''contact_deleted''::text,''contact_merged''::text,''contact_updated''::text,''contact_viewed''::text,''disc_analyzed''::text,''email_sent''::text,''emotion_analyzed''::text,''export_data''::text,''import_data''::text,''insight_generated''::text,''interaction_added''::text,''interaction_created''::text,''interaction_deleted''::text,''interaction_updated''::text,''login''::text,''logout''::text,''meeting_scheduled''::text,''message_sent''::text,''note_added''::text,''profile_updated''::text,''sentiment_analyzed''::text,''settings_changed''::text,''tag_added''::text,''{contact_created,contact_updated,contact_deleted,contact_viewed,company_created,company_updated,company_deleted,company_viewed,interaction_created,interaction_updated,interaction_deleted,contact_merged,call_made,message_sent,email_sent,meeting_scheduled,note_added,disc_analyzed,sentiment_analyzed,emotion_analyzed,alert_created,alert_actioned,alert_dismissed,login,logout,settings_changed,export_data,import_data}''::text])))'),
      ('ai_chat_messages', 'ai_chat_messages_role_check', 'CHECK ((role = ANY (ARRAY[''assistant''::text,''function''::text,''system''::text,''tool''::text,''user''::text])))'),
      ('alerts', 'alerts_priority_check', 'CHECK ((priority = ANY (ARRAY[''critical''::text,''high''::text,''low''::text,''medium''::text])))'),
      ('campaign_recipients', 'campaign_recipients_status_check', 'CHECK ((status = ANY (ARRAY[''bounced''::text,''clicked''::text,''complained''::text,''delivered''::text,''failed''::text,''opened''::text,''pending''::text,''sent''::text,''unsubscribed''::text])))'),
      ('custom_fields', 'custom_fields_entity_type_check', 'CHECK ((entity_type = ANY (ARRAY[''company''::text,''contact''::text,''deal''::text,''proposal''::text])))'),
      ('custom_fields', 'custom_fields_field_type_check', 'CHECK ((field_type = ANY (ARRAY[''boolean''::text,''date''::text,''email''::text,''multiselect''::text,''number''::text,''phone''::text,''select''::text,''text''::text,''url''::text])))'),
      ('deals', 'deals_status_check', 'CHECK ((status = ANY (ARRAY[''aberto''::text,''arquivado''::text,''ganho''::text,''lost''::text,''negociando''::text,''on_hold''::text,''open''::text,''perdido''::text,''proposta''::text,''won''::text])))'),
      ('email_campaigns', 'email_campaigns_status_check', 'CHECK ((status = ANY (ARRAY[''cancelled''::text,''draft''::text,''failed''::text,''paused''::text,''scheduled''::text,''sending''::text,''sent''::text])))'),
      ('interactions', 'interactions_type_check', 'CHECK ((type = ANY (ARRAY[''call''::text,''commercial''::text,''email''::text,''meeting''::text,''note''::text,''sdr_alert''::text,''social''::text,''system''::text,''whatsapp''::text])))'),
      ('lead_assignments', 'lead_assignments_assignment_type_check', 'CHECK ((assignment_type = ANY (ARRAY[''auto_round_robin''::text,''auto_territory''::text,''auto_weighted''::text,''automatic''::text,''handoff''::text,''manual''::text,''reassignment''::text,''redistribution''::text])))'),
      ('lead_assignments', 'lead_assignments_status_check', 'CHECK ((status = ANY (ARRAY[''accepted''::text,''active''::text,''completed''::text,''expired''::text,''reassigned''::text,''rejected''::text])))'),
      ('lead_routing_rules', 'lead_routing_rules_rule_type_check', 'CHECK ((rule_type = ANY (ARRAY[''custom''::text,''industry''::text,''load_balanced''::text,''round_robin''::text,''source''::text,''specialization''::text,''territory''::text,''weighted''::text])))'),
      ('nurturing_enrollments', 'nurturing_enrollments_status_check', 'CHECK ((status = ANY (ARRAY[''active''::text,''cancelled''::text,''completed''::text,''failed''::text,''paused''::text])))'),
      ('nurturing_workflows', 'nurturing_workflows_trigger_type_check', 'CHECK ((trigger_type = ANY (ARRAY[''custom''::text,''event''::text,''inactivity''::text,''manual''::text,''score_above''::text,''score_below''::text,''score_change''::text,''segment_change''::text,''stage_changed''::text,''tag_added''::text])))'),
      ('redistribution_log', 'redistribution_log_reason_check', 'CHECK ((reason = ANY (ARRAY[''cap_exceeded''::text,''capacity''::text,''inactivity''::text,''load_balance''::text,''manual''::text,''other''::text,''performance''::text,''territory_change''::text,''vacation''::text])))'),
      ('sales_team_members', 'sales_team_members_role_check', 'CHECK ((role = ANY (ARRAY[''admin''::text,''closer''::text,''manager''::text,''sdr''::text])))'),
      ('sequence_enrollments', 'sequence_enrollments_status_check', 'CHECK ((status = ANY (ARRAY[''active''::text,''bounced''::text,''cancelled''::text,''completed''::text,''failed''::text,''meeting_booked''::text,''paused''::text,''replied''::text,''unsubscribed''::text])))'),
      ('sequence_steps', 'sequence_steps_channel_check', 'CHECK ((channel = ANY (ARRAY[''call''::text,''email''::text,''linkedin''::text,''sms''::text,''task''::text,''wait''::text,''whatsapp''::text])))'),
      ('sms_campaigns', 'sms_campaigns_status_check', 'CHECK ((status = ANY (ARRAY[''cancelled''::text,''draft''::text,''failed''::text,''paused''::text,''scheduled''::text,''sending''::text,''sent''::text])))'),
      ('support_tickets', 'support_tickets_category_check', 'CHECK ((category = ANY (ARRAY[''billing''::text,''bug''::text,''complaint''::text,''feature''::text,''feedback''::text,''general''::text,''onboarding''::text,''other''::text,''question''::text,''request''::text,''support''::text])))'),
      ('support_tickets', 'support_tickets_priority_check', 'CHECK ((priority = ANY (ARRAY[''critical''::text,''high''::text,''low''::text,''medium''::text,''urgent''::text])))'),
      ('support_tickets', 'support_tickets_status_check', 'CHECK ((status = ANY (ARRAY[''cancelled''::text,''closed''::text,''in_progress''::text,''open''::text,''resolved''::text,''waiting''::text,''waiting_customer''::text,''waiting_internal''::text])))')
    ) AS t(tabela, nome, definicao)
  LOOP
    IF to_regclass('public.' || r.tabela) IS NULL THEN
      RAISE NOTICE 'tabela % ausente, CHECK % ignorada', r.tabela, r.nome;
      CONTINUE;
    END IF;
    BEGIN
      EXECUTE format('ALTER TABLE public.%I DROP CONSTRAINT IF EXISTS %I', r.tabela, r.nome);
      EXECUTE format('ALTER TABLE public.%I ADD CONSTRAINT %I %s', r.tabela, r.nome, r.definicao);
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'CHECK %.% ignorada: %', r.tabela, r.nome, SQLERRM;
    END;
  END LOOP;

  -- 2. FK: alvo e acao ON DELETE iguais aos de producao
  FOR r IN
    SELECT * FROM (VALUES
      ('activities', 'activities_company_id_fkey', 'FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE SET NULL'),
      ('activities', 'activities_contact_id_fkey', 'FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE SET NULL'),
      ('activities', 'activities_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE'),
      ('alerts', 'alerts_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE'),
      ('automation_logs', 'automation_logs_rule_id_fkey', 'FOREIGN KEY (rule_id) REFERENCES automation_rules(id)'),
      ('cognitive_bias_history', 'cognitive_bias_history_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('deals', 'deals_company_id_fkey', 'FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE'),
      ('deals', 'deals_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE SET NULL'),
      ('disc_analysis_history', 'disc_analysis_history_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('disc_communication_logs', 'disc_communication_logs_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('documents', 'documents_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id)'),
      ('emotional_states_history', 'emotional_states_history_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('eq_analysis_history', 'eq_analysis_history_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('hidden_objections', 'hidden_objections_interaction_id_fkey', 'FOREIGN KEY (interaction_id) REFERENCES interactions(id)'),
      ('interactions', 'interactions_contact_id_fkey', 'FOREIGN KEY (contact_id) REFERENCES contacts(id) ON DELETE SET NULL'),
      ('notifications', 'notifications_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE'),
      ('tasks', 'tasks_user_id_fkey', 'FOREIGN KEY (user_id) REFERENCES profiles(id) ON DELETE CASCADE')
    ) AS t(tabela, nome, definicao)
  LOOP
    IF to_regclass('public.' || r.tabela) IS NULL THEN
      RAISE NOTICE 'tabela % ausente, FK % ignorada', r.tabela, r.nome;
      CONTINUE;
    END IF;
    BEGIN
      EXECUTE format('ALTER TABLE public.%I DROP CONSTRAINT IF EXISTS %I', r.tabela, r.nome);
      EXECUTE format('ALTER TABLE public.%I ADD CONSTRAINT %I %s', r.tabela, r.nome, r.definicao);
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'FK %.% ignorada: %', r.tabela, r.nome, SQLERRM;
    END;
  END LOOP;
END
$al$;
