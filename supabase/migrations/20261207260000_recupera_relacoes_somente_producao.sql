-- Recupera tipos, sequencias, tabelas, indices e constraints de public que
-- existem em producao e nao nascem de nenhuma migration do repo.
--
-- Medicao de 2026-12-08 em pgxfvjmuubtbowutlide contra o replay completo das
-- migrations:
--   * 37 tipos enum de public (lead_status, deal_status, company_status,
--     cor_grupo, contact_role, task_status, workflow_action_type, ...);
--   * 36 tabelas de public + as 4 tabelas de _dormant consultadas por views de
--     public (o resto do _dormant fica de fora: quarentena sem uso da aplicacao);
--   * indices, PK/UNIQUE/CHECK, FKs e RLS dessas tabelas.
--
-- 112 das 36 tabelas ja estao declaradas em src/integrations/supabase/types.ts
-- (audit_log, tags, leads, webhooks, nps_surveys, vak_keywords, ...), ou seja: o
-- app consulta tabelas que um ambiente provisionado so pelo repo nao criava. Sem
-- os enums, as proprias tabelas nao sobem.
--
-- DDL de producao (pg_dump 17.11 --schema-only --no-owner) convertido para forma
-- idempotente: CREATE TYPE em DO com duplicate_object, CREATE TABLE/INDEX IF NOT
-- EXISTS, constraints em DO com duplicate_object. Em producao a migration e no-op.
--
-- Ordem: enums -> tabelas ordenadas por dependencia de FK (pai antes do filho) ->
-- indices -> PK/UNIQUE/CHECK -> FK -> RLS -> as 4 tabelas de _dormant (referenciam
-- customers/leads, entram no fim) -> constraints delas.
--
-- Views, materialized views, policies, triggers e grants ficam em
-- 20261207262000, depois das funcoes (policies e triggers as chamam).
--
-- Fonte: pgxfvjmuubtbowutlide em 2026-12-08.
DO $do$ BEGIN CREATE TYPE public.activity_outcome AS ENUM ('connected', 'no_answer', 'scheduled', 'voicemail', 'busy', 'callback', 'not_interested', 'qualified'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.activity_type AS ENUM ('call', 'email', 'meeting', 'linkedin', 'whatsapp', 'other'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.app_role AS ENUM ('admin', 'manager', 'salesperson', 'moderator', 'user', 'inteligencia_comercial', 'compras', 'financeiro'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.carrier_homologation_status AS ENUM ('pendente', 'em_analise', 'homologado', 'reprovado', 'suspenso', 'vencido'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.channel_type AS ENUM ('whatsapp', 'email', 'telefone', 'sms', 'reuniao_presencial', 'reuniao_online', 'chat_site', 'redes_sociais', 'bitrix_chat'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.company_size AS ENUM ('mei', 'micro', 'pequena', 'media', 'grande', 'enterprise'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.company_status AS ENUM ('ativo', 'inativo', 'suspenso'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.company_type AS ENUM ('cliente', 'fornecedor', 'parceiro', 'transportadora', 'grafica', 'prospect', 'inativo'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.contact_role AS ENUM ('decisor', 'comprador', 'financeiro', 'operacional', 'marketing', 'ti', 'juridico', 'recepcao', 'outros'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.cor_grupo AS ENUM ('branco', 'preto', 'cinza', 'prata', 'dourado', 'vermelho', 'laranja', 'amarelo', 'verde', 'azul', 'azul_marinho', 'roxo', 'rosa', 'marrom', 'bege', 'transparente', 'multicolor'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.data_source AS ENUM ('CRM', 'SPA_CLIENTE', 'SPA_FORNECEDOR', 'SPA_TRANSPORTADORA', 'MERGED', 'MANUAL', 'LINKEDIN', 'LUSHA', 'LEADCONTACT', 'WHATSAPP'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.deal_status AS ENUM ('aberto', 'ganho', 'perdido', 'cancelado', 'suspenso'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.email_type AS ENUM ('corporativo', 'pessoal', 'financeiro', 'nfe', 'marketing', 'comercial', 'compras'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.entity_relationship_role AS ENUM ('buyer', 'manager', 'owner', 'decision_maker', 'influencer', 'user', 'sponsor', 'partner', 'supplier', 'subsidiary', 'parent', 'employee_of', 'other'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.entity_type AS ENUM ('company', 'contact'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.error_severity AS ENUM ('info', 'warning', 'error', 'critical'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.evento_tipo AS ENUM ('CADASTRO', 'ATIVACAO', 'INATIVACAO', 'REATIVACAO', 'PRIMEIRA_COMPRA', 'COMPRA', 'TRANSFERENCIA', 'RODIZIO', 'ATRIBUIDO_SDR', 'QUALIFICADO_SDR', 'TENTATIVA_CONTATO'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.gender AS ENUM ('masculino', 'feminino', 'outro', 'nao_informado'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.interaction_direction AS ENUM ('inbound', 'outbound'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.interaction_status AS ENUM ('pendente', 'em_andamento', 'concluido', 'cancelado', 'sem_resposta', 'agendado'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.lead_status AS ENUM ('novo', 'contatado', 'qualificando', 'qualificado', 'desqualificado', 'convertido'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.motivo_carteira AS ENUM ('NOVO_CLIENTE', 'RODIZIO_ANUAL', 'TRANSFERENCIA', 'REATIVACAO', 'IMPORTACAO_INICIAL'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.passo_outcome AS ENUM ('respondeu_positivo', 'respondeu_neutro', 'nao_respondeu', 'nao_atendeu', 'pulou'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.phone_type AS ENUM ('celular_corporativo', 'fixo_comercial', 'celular_pessoal', 'invalido'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.priority_level AS ENUM ('baixa', 'media', 'alta', 'urgente'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.salesperson_role AS ENUM ('sdr', 'closer', 'hybrid'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.social_media_platform AS ENUM ('linkedin', 'instagram', 'facebook', 'x', 'youtube', 'tiktok', 'whatsapp', 'google_business', 'website'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.supplier_alert_severity AS ENUM ('info', 'atencao', 'critico'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.supplier_homologation_status AS ENUM ('pendente', 'em_analise', 'homologado', 'reprovado', 'suspenso', 'vencido'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.task_priority AS ENUM ('high', 'medium', 'low'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.task_status AS ENUM ('pending', 'in_progress', 'completed', 'cancelled'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.task_type AS ENUM ('call', 'meeting', 'follow_up', 'email', 'proposal', 'other'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.validation_kind AS ENUM ('email', 'phone'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.validation_queue_status AS ENUM ('pending', 'processing', 'done', 'error'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.workflow_action_type AS ENUM ('send_email', 'send_whatsapp', 'create_task', 'change_stage', 'change_owner', 'add_tag', 'webhook', 'notify_user', 'create_activity'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.workflow_trigger_type AS ENUM ('lead_created', 'lead_stage_changed', 'lead_status_changed', 'deal_created', 'deal_stage_changed', 'deal_status_changed', 'deal_value_changed', 'sla_warning', 'sla_expired', 'scheduled'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;
DO $do$ BEGIN CREATE TYPE public.workspace_account_type AS ENUM ('user', 'group', 'alias', 'shared_mailbox', 'service_account'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

CREATE TABLE IF NOT EXISTS public.churn_risk_factors (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    factor_name character varying(100) NOT NULL,
    factor_description text,
    factor_type character varying(50) NOT NULL,
    weight numeric(5,2) DEFAULT 1.0 NOT NULL,
    threshold_low numeric(10,2),
    threshold_medium numeric(10,2),
    threshold_high numeric(10,2),
    calculation_query text,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.closing_moment_analysis (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    recommended_timing character varying(50),
    timing_score integer,
    emotional_readiness integer,
    engagement_level integer,
    buying_signals_count integer,
    objections_resolved_pct numeric(5,2),
    positive_signals jsonb,
    warning_signals jsonb,
    risk_of_losing character varying(20),
    risk_factors text[],
    opportunity_window_start timestamp with time zone,
    opportunity_window_end timestamp with time zone,
    window_confidence numeric(5,2),
    recommended_approach text,
    key_talking_points text[],
    avoid_topics text[],
    best_days character varying(50)[],
    best_time_ranges character varying(50)[],
    analyzed_at timestamp with time zone DEFAULT now(),
    valid_until timestamp with time zone DEFAULT (now() + '7 days'::interval),
    is_current boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT closing_moment_analysis_timing_score_check CHECK (((timing_score >= 0) AND (timing_score <= 100)))
);
CREATE TABLE IF NOT EXISTS public.closing_score_config (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    factor_name character varying(100) NOT NULL,
    factor_description text,
    weight numeric(5,2) DEFAULT 1.0 NOT NULL,
    min_value numeric(10,2) DEFAULT 0,
    max_value numeric(10,2) DEFAULT 100,
    calculation_formula text,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.cnpj_cache (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    cnpj text NOT NULL,
    razao_social text,
    nome_fantasia text,
    logradouro text,
    numero text,
    complemento text,
    bairro text,
    municipio text,
    uf text,
    cep text,
    telefone text,
    email text,
    cnae_principal text,
    cnae_descricao text,
    situacao text,
    data_abertura date,
    capital_social numeric,
    porte text,
    natureza_juridica text,
    consulted_at timestamp with time zone DEFAULT now(),
    raw_data jsonb
);
CREATE TABLE IF NOT EXISTS public.company_territories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    territory_id uuid NOT NULL,
    assigned_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.competitive_losses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deal_id uuid,
    company_id uuid,
    competitor_id uuid,
    competitor_name text,
    loss_reason text,
    price_difference numeric,
    notes text,
    reported_by uuid,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.contact_trigger_preferences (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    contact_id uuid NOT NULL,
    effective_triggers text[] DEFAULT '{}'::text[],
    avoid_triggers text[] DEFAULT '{}'::text[],
    preferred_intensity integer DEFAULT 3,
    urgency_responsive boolean,
    social_proof_responsive boolean,
    authority_responsive boolean,
    scarcity_responsive boolean,
    reciprocity_responsive boolean,
    notes text,
    analyzed_at timestamp with time zone,
    interactions_analyzed integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT contact_trigger_preferences_preferred_intensity_check CHECK (((preferred_intensity >= 1) AND (preferred_intensity <= 5)))
);
CREATE TABLE IF NOT EXISTS public.contact_values (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    contact_id uuid NOT NULL,
    value_name text NOT NULL,
    category text,
    importance integer DEFAULT 5,
    evidence text,
    confidence numeric(3,2),
    discovered_in_interaction_id uuid,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT contact_values_category_check CHECK ((category = ANY (ARRAY['personal'::text, 'professional'::text, 'financial'::text, 'family'::text, 'health'::text, 'social'::text, 'achievement'::text, 'security'::text, 'freedom'::text, 'other'::text]))),
    CONSTRAINT contact_values_confidence_check CHECK (((confidence >= (0)::numeric) AND (confidence <= (1)::numeric))),
    CONSTRAINT contact_values_importance_check CHECK (((importance >= 1) AND (importance <= 10)))
);
CREATE TABLE IF NOT EXISTS public.customer_surveys (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid,
    contact_id uuid,
    survey_type text NOT NULL,
    score integer,
    feedback text,
    category text,
    tags text[],
    sent_at timestamp with time zone DEFAULT now(),
    responded_at timestamp with time zone,
    sent_by uuid,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.deal_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    deal_id uuid,
    product_id uuid,
    product_name text,
    quantity integer DEFAULT 1,
    unit_price numeric DEFAULT 0,
    discount_percent numeric DEFAULT 0,
    total_price numeric GENERATED ALWAYS AS ((((quantity)::numeric * unit_price) * ((1)::numeric - (discount_percent / (100)::numeric)))) STORED,
    notes text,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.digest_history (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    digest_type character varying(20) NOT NULL,
    period_start timestamp with time zone NOT NULL,
    period_end timestamp with time zone NOT NULL,
    summary_data jsonb NOT NULL,
    total_interactions integer,
    new_contacts integer,
    deals_won integer,
    deals_lost integer,
    revenue_won numeric(15,2),
    follow_ups_completed integer,
    follow_ups_pending integer,
    highlights text[],
    alerts text[],
    recommendations text[],
    sent_at timestamp with time zone,
    sent_to_email character varying(255),
    delivery_status character varying(20),
    opened_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.disc_approach_recommendations (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    disc_type character varying(1) NOT NULL,
    category character varying(50) NOT NULL,
    recommendation text NOT NULL,
    do_this text[],
    dont_do_this text[],
    power_words text[],
    trigger_words text[],
    priority integer DEFAULT 1,
    context character varying(100),
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT disc_approach_recommendations_disc_type_check CHECK (((disc_type)::text = ANY (ARRAY[('D'::character varying)::text, ('I'::character varying)::text, ('S'::character varying)::text, ('C'::character varying)::text])))
);
CREATE TABLE IF NOT EXISTS public.duplicate_candidates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    entity_type text NOT NULL,
    entity_1_id uuid NOT NULL,
    entity_2_id uuid NOT NULL,
    similarity_score numeric(5,2),
    match_fields text[],
    status text DEFAULT 'pending'::text,
    reviewed_by uuid,
    reviewed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT duplicate_candidates_entity_type_check CHECK ((entity_type = ANY (ARRAY['company'::text, 'contact'::text]))),
    CONSTRAINT duplicate_candidates_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'merged'::text, 'not_duplicate'::text, 'ignored'::text])))
);
CREATE TABLE IF NOT EXISTS public.emotional_trend_snapshots (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    period_start timestamp with time zone NOT NULL,
    period_end timestamp with time zone NOT NULL,
    period_type character varying(20) DEFAULT 'weekly'::character varying,
    avg_sentiment_score numeric(5,2),
    sentiment_variance numeric(5,2),
    dominant_emotion character varying(50),
    emotion_distribution jsonb,
    trend_direction character varying(20),
    trend_strength numeric(5,2),
    total_interactions integer,
    positive_interactions integer,
    neutral_interactions integer,
    negative_interactions integer,
    patterns_identified text[],
    triggers_positive text[],
    triggers_negative text[],
    recommended_actions text[],
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.eq_assessment_questions (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    pillar character varying(50) NOT NULL,
    subcomponent character varying(100),
    question_text text NOT NULL,
    question_type character varying(20) DEFAULT 'scale'::character varying,
    options jsonb,
    weight numeric(3,2) DEFAULT 1.0,
    max_score integer DEFAULT 5,
    measures_indicator character varying(100),
    is_active boolean DEFAULT true,
    display_order integer,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.import_jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    entity_type text NOT NULL,
    status text DEFAULT 'pending'::text,
    file_name text,
    file_url text,
    total_rows integer DEFAULT 0,
    processed_rows integer DEFAULT 0,
    success_rows integer DEFAULT 0,
    error_rows integer DEFAULT 0,
    errors jsonb DEFAULT '[]'::jsonb,
    mapping jsonb DEFAULT '{}'::jsonb,
    options jsonb DEFAULT '{}'::jsonb,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT import_jobs_entity_type_check CHECK ((entity_type = ANY (ARRAY['companies'::text, 'contacts'::text, 'interactions'::text, 'deals'::text]))),
    CONSTRAINT import_jobs_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'validating'::text, 'importing'::text, 'completed'::text, 'failed'::text])))
);
CREATE TABLE IF NOT EXISTS public.integration_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    integration_id uuid,
    action text NOT NULL,
    direction text,
    status text,
    request_data jsonb,
    response_data jsonb,
    error_message text,
    duration_ms integer,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT integration_logs_direction_check CHECK ((direction = ANY (ARRAY['inbound'::text, 'outbound'::text]))),
    CONSTRAINT integration_logs_status_check CHECK ((status = ANY (ARRAY['success'::text, 'error'::text, 'pending'::text])))
);
CREATE TABLE IF NOT EXISTS public.leads (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo character varying(20),
    pipeline_id uuid NOT NULL,
    stage_id uuid NOT NULL,
    status public.lead_status DEFAULT 'novo'::public.lead_status,
    company_id uuid,
    contact_id uuid,
    empresa_nome character varying(255),
    empresa_cnpj character varying(18),
    contato_nome character varying(255),
    contato_email character varying(255),
    contato_telefone character varying(50),
    contato_cargo character varying(100),
    source_id uuid,
    campanha character varying(255),
    utm_source character varying(100),
    utm_medium character varying(100),
    utm_campaign character varying(100),
    temperatura character varying(20) DEFAULT 'morno'::character varying,
    score integer DEFAULT 0,
    prioridade public.priority_level DEFAULT 'media'::public.priority_level,
    valor_estimado numeric(15,2),
    owner_id uuid,
    created_by_id uuid,
    data_primeiro_contato timestamp with time zone,
    data_ultimo_contato timestamp with time zone,
    data_qualificacao timestamp with time zone,
    data_conversao timestamp with time zone,
    sla_expira_em timestamp with time zone,
    sla_status character varying(20) DEFAULT 'ok'::character varying,
    interesse text,
    observacoes text,
    tags_array text[] DEFAULT '{}'::text[],
    dados_extras jsonb DEFAULT '{}'::jsonb,
    convertido_para_deal_id uuid,
    motivo_desqualificacao text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    deleted_at timestamp with time zone,
    CONSTRAINT leads_score_check CHECK (((score >= 0) AND (score <= 100)))
);
CREATE TABLE IF NOT EXISTS public.notification_settings (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    email_enabled boolean DEFAULT true,
    push_enabled boolean DEFAULT true,
    sms_enabled boolean DEFAULT false,
    whatsapp_enabled boolean DEFAULT false,
    in_app_enabled boolean DEFAULT true,
    daily_digest_enabled boolean DEFAULT true,
    daily_digest_time time without time zone DEFAULT '08:00:00'::time without time zone,
    weekly_digest_enabled boolean DEFAULT true,
    weekly_digest_day integer DEFAULT 1,
    weekly_digest_time time without time zone DEFAULT '09:00:00'::time without time zone,
    notify_follow_up_due boolean DEFAULT true,
    notify_meeting_reminder boolean DEFAULT true,
    notify_deal_stage_change boolean DEFAULT true,
    notify_contact_birthday boolean DEFAULT true,
    notify_inactivity_alert boolean DEFAULT true,
    notify_churn_risk boolean DEFAULT true,
    notify_closing_opportunity boolean DEFAULT true,
    notify_new_lead boolean DEFAULT true,
    notify_task_assigned boolean DEFAULT true,
    notify_mention boolean DEFAULT true,
    quiet_hours_enabled boolean DEFAULT true,
    quiet_hours_start time without time zone DEFAULT '20:00:00'::time without time zone,
    quiet_hours_end time without time zone DEFAULT '08:00:00'::time without time zone,
    work_days integer[] DEFAULT ARRAY[1, 2, 3, 4, 5],
    timezone character varying(50) DEFAULT 'America/Sao_Paulo'::character varying,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.nps_surveys (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid,
    contact_id uuid,
    score integer,
    feedback text,
    category text GENERATED ALWAYS AS (
CASE
    WHEN (score >= 9) THEN 'promoter'::text
    WHEN (score >= 7) THEN 'passive'::text
    ELSE 'detractor'::text
END) STORED,
    sent_at timestamp with time zone DEFAULT now(),
    responded_at timestamp with time zone,
    follow_up_done boolean DEFAULT false,
    follow_up_notes text,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT nps_surveys_score_check CHECK (((score >= 0) AND (score <= 10)))
);
CREATE TABLE IF NOT EXISTS public.objections (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    contact_id uuid NOT NULL,
    interaction_id uuid,
    category text NOT NULL,
    objection_text text NOT NULL,
    is_real_objection boolean,
    real_objection_guess text,
    response_given text,
    outcome text,
    technique_used text,
    lessons_learned text,
    times_raised integer DEFAULT 1,
    is_resolved boolean DEFAULT false,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT objections_category_check CHECK ((category = ANY (ARRAY['price'::text, 'timing'::text, 'authority'::text, 'need'::text, 'trust'::text, 'competition'::text, 'inertia'::text, 'technical'::text, 'other'::text]))),
    CONSTRAINT objections_outcome_check CHECK ((outcome = ANY (ARRAY['overcome'::text, 'partially_overcome'::text, 'not_overcome'::text, 'pending'::text, 'deal_lost'::text])))
);
CREATE TABLE IF NOT EXISTS public.pre_contact_briefings (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    planned_contact_type character varying(50),
    planned_contact_date timestamp with time zone,
    contact_summary text,
    company_summary text,
    disc_profile character varying(10),
    disc_approach_tips text[],
    vak_profile character varying(20),
    vak_keywords text[],
    eq_level character varying(20),
    last_interactions_summary text,
    pending_issues text[],
    rapport_points text[],
    topics_to_explore text[],
    topics_to_avoid text[],
    primary_objective text,
    secondary_objectives text[],
    recommended_approach text,
    opening_suggestion text,
    key_questions text[],
    anticipated_objections text[],
    prepared_responses text[],
    desired_outcomes text[],
    important_reminders text[],
    generated_at timestamp with time zone DEFAULT now(),
    valid_until timestamp with time zone DEFAULT (now() + '24:00:00'::interval),
    was_used boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.scheduled_reports (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    report_type text NOT NULL,
    parameters jsonb DEFAULT '{}'::jsonb,
    schedule_cron text NOT NULL,
    recipients text[] NOT NULL,
    format text DEFAULT 'pdf'::text,
    is_active boolean DEFAULT true,
    last_run_at timestamp with time zone,
    next_run_at timestamp with time zone,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT scheduled_reports_format_check CHECK ((format = ANY (ARRAY['pdf'::text, 'xlsx'::text, 'csv'::text])))
);
CREATE TABLE IF NOT EXISTS public.report_executions (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    scheduled_report_id uuid,
    status text DEFAULT 'pending'::text,
    started_at timestamp with time zone,
    completed_at timestamp with time zone,
    file_url text,
    error_message text,
    metadata jsonb DEFAULT '{}'::jsonb,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT report_executions_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'running'::text, 'completed'::text, 'failed'::text])))
);
CREATE TABLE IF NOT EXISTS public.sales_scripts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    script_name character varying(255) NOT NULL,
    script_code character varying(50),
    script_type character varying(50),
    stage character varying(50),
    channel character varying(50),
    description text,
    objective text,
    estimated_duration_minutes integer,
    prerequisites text[],
    success_rate numeric(5,2),
    times_used integer DEFAULT 0,
    recommended_disc_types character varying(10)[],
    is_active boolean DEFAULT true,
    is_template boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.satisfaction_scores (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    company_id uuid,
    user_id uuid,
    overall_score integer,
    product_score integer,
    service_score integer,
    support_score integer,
    nps_score integer,
    nps_category character varying(20),
    feedback_text text,
    improvement_suggestions text[],
    survey_type character varying(50),
    survey_channel character varying(50),
    collected_at timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT satisfaction_scores_nps_score_check CHECK (((nps_score >= 0) AND (nps_score <= 10))),
    CONSTRAINT satisfaction_scores_overall_score_check CHECK (((overall_score >= 0) AND (overall_score <= 100))),
    CONSTRAINT satisfaction_scores_product_score_check CHECK (((product_score >= 0) AND (product_score <= 100))),
    CONSTRAINT satisfaction_scores_service_score_check CHECK (((service_score >= 0) AND (service_score <= 100))),
    CONSTRAINT satisfaction_scores_support_score_check CHECK (((support_score >= 0) AND (support_score <= 100)))
);
CREATE TABLE IF NOT EXISTS public.script_sections (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    script_id uuid NOT NULL,
    section_name character varying(100) NOT NULL,
    section_order integer NOT NULL,
    section_type character varying(50),
    content_template text,
    content_disc_d text,
    content_disc_i text,
    content_disc_s text,
    content_disc_c text,
    content_vak_visual text,
    content_vak_auditivo text,
    content_vak_cinestesico text,
    delivery_tips text[],
    estimated_duration_seconds integer,
    is_required boolean DEFAULT true,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.sleight_of_mouth_patterns (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    pattern_name character varying(100) NOT NULL,
    pattern_code character varying(50) NOT NULL,
    category character varying(50),
    description text,
    when_to_use text,
    structure text,
    example_objection text,
    example_response text,
    effectiveness_score numeric(5,2) DEFAULT 70,
    difficulty_level character varying(20) DEFAULT 'medium'::character varying,
    recommended_contexts text[],
    disc_compatibility character varying(10)[],
    is_active boolean DEFAULT true,
    display_order integer,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.sleight_of_mouth_examples (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    pattern_id uuid NOT NULL,
    context character varying(100),
    industry character varying(100),
    objection_text text NOT NULL,
    reframe_response text NOT NULL,
    success_rate numeric(5,2),
    times_used integer DEFAULT 0,
    tags text[],
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.smart_reminders (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    reminder_type character varying(50) NOT NULL,
    contact_id uuid,
    company_id uuid,
    interaction_id uuid,
    title character varying(255) NOT NULL,
    description text,
    remind_at timestamp with time zone NOT NULL,
    is_recurring boolean DEFAULT false,
    recurrence_pattern character varying(50),
    recurrence_interval integer DEFAULT 1,
    recurrence_end_date date,
    next_occurrence timestamp with time zone,
    advance_notice_minutes integer DEFAULT 30,
    priority character varying(20) DEFAULT 'normal'::character varying,
    context_data jsonb,
    suggested_actions text[],
    status character varying(20) DEFAULT 'pending'::character varying,
    snoozed_until timestamp with time zone,
    snooze_count integer DEFAULT 0,
    completed_at timestamp with time zone,
    completion_notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.tags (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    nome character varying(50) NOT NULL,
    descricao character varying(255),
    cor character varying(7),
    categoria character varying(50),
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.trigger_usage_log (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    interaction_id uuid,
    trigger_code text NOT NULL,
    bundle_code text,
    context text,
    intensity_used integer,
    message_excerpt text,
    outcome text,
    response_received boolean,
    response_time_minutes integer,
    led_to_conversion boolean,
    notes text,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT trigger_usage_log_intensity_used_check CHECK (((intensity_used >= 1) AND (intensity_used <= 5))),
    CONSTRAINT trigger_usage_log_outcome_check CHECK ((outcome = ANY (ARRAY['positive'::text, 'neutral'::text, 'negative'::text, 'no_response'::text, 'pending'::text])))
);
CREATE TABLE IF NOT EXISTS public.user_disc_profile (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    d_score integer,
    i_score integer,
    s_score integer,
    c_score integer,
    primary_profile text,
    secondary_profile text,
    assessment_method text,
    assessed_at timestamp with time zone,
    is_current boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT user_disc_profile_assessment_method_check CHECK ((assessment_method = ANY (ARRAY['questionnaire'::text, 'self_reported'::text, 'manager_assigned'::text, 'imported'::text]))),
    CONSTRAINT user_disc_profile_c_score_check CHECK (((c_score >= 0) AND (c_score <= 100))),
    CONSTRAINT user_disc_profile_d_score_check CHECK (((d_score >= 0) AND (d_score <= 100))),
    CONSTRAINT user_disc_profile_i_score_check CHECK (((i_score >= 0) AND (i_score <= 100))),
    CONSTRAINT user_disc_profile_primary_profile_check CHECK ((primary_profile = ANY (ARRAY['D'::text, 'I'::text, 'S'::text, 'C'::text]))),
    CONSTRAINT user_disc_profile_s_score_check CHECK (((s_score >= 0) AND (s_score <= 100))),
    CONSTRAINT user_disc_profile_secondary_profile_check CHECK ((secondary_profile = ANY (ARRAY['D'::text, 'I'::text, 'S'::text, 'C'::text])))
);
CREATE TABLE IF NOT EXISTS public.vak_keywords (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    vak_type character varying(1) NOT NULL,
    keyword character varying(100) NOT NULL,
    category character varying(50),
    example_phrase text,
    weight numeric(3,2) DEFAULT 1.0,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT vak_keywords_vak_type_check CHECK (((vak_type)::text = ANY (ARRAY[('V'::character varying)::text, ('A'::character varying)::text, ('K'::character varying)::text])))
);
CREATE TABLE IF NOT EXISTS public.webhooks (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    url text NOT NULL,
    events text[] NOT NULL,
    secret text,
    is_active boolean DEFAULT true,
    headers jsonb DEFAULT '{}'::jsonb,
    last_triggered_at timestamp with time zone,
    failure_count integer DEFAULT 0,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now()
);
CREATE TABLE IF NOT EXISTS public.webhook_logs (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    webhook_id uuid,
    event_type text NOT NULL,
    payload jsonb NOT NULL,
    response_status integer,
    response_body text,
    success boolean,
    duration_ms integer,
    created_at timestamp with time zone DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_company_territories_territory_id ON public.company_territories USING btree (territory_id);
CREATE INDEX IF NOT EXISTS idx_competitive_losses_company_id_fk ON public.competitive_losses USING btree (company_id);
CREATE INDEX IF NOT EXISTS idx_competitive_losses_competitor_id ON public.competitive_losses USING btree (competitor_id);
CREATE INDEX IF NOT EXISTS idx_competitive_losses_deal_id ON public.competitive_losses USING btree (deal_id);
CREATE INDEX IF NOT EXISTS idx_competitive_losses_reported_by ON public.competitive_losses USING btree (reported_by);
CREATE INDEX IF NOT EXISTS idx_customer_surveys_contact_id_fk ON public.customer_surveys USING btree (contact_id);
CREATE INDEX IF NOT EXISTS idx_customer_surveys_sent_by ON public.customer_surveys USING btree (sent_by);
CREATE INDEX IF NOT EXISTS idx_deal_items_deal_id ON public.deal_items USING btree (deal_id);
CREATE INDEX IF NOT EXISTS idx_deal_items_product_id ON public.deal_items USING btree (product_id);
CREATE INDEX IF NOT EXISTS idx_duplicate_candidates_reviewed_by ON public.duplicate_candidates USING btree (reviewed_by);
CREATE INDEX IF NOT EXISTS idx_import_jobs_created_by ON public.import_jobs USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_integration_logs_integration_id ON public.integration_logs USING btree (integration_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_notif_settings_user ON public.notification_settings USING btree (user_id);
CREATE INDEX IF NOT EXISTS idx_nps_surveys_company ON public.nps_surveys USING btree (company_id);
CREATE INDEX IF NOT EXISTS idx_nps_surveys_contact_id_fk ON public.nps_surveys USING btree (contact_id);
CREATE INDEX IF NOT EXISTS idx_nps_surveys_created_by ON public.nps_surveys USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_report_executions_scheduled_report_id ON public.report_executions USING btree (scheduled_report_id);
CREATE INDEX IF NOT EXISTS idx_scheduled_reports_created_by ON public.scheduled_reports USING btree (created_by);
CREATE INDEX IF NOT EXISTS idx_script_sections_script_id ON public.script_sections USING btree (script_id);
CREATE INDEX IF NOT EXISTS idx_sleight_of_mouth_examples_pattern_id ON public.sleight_of_mouth_examples USING btree (pattern_id);
CREATE INDEX IF NOT EXISTS idx_surveys_company ON public.customer_surveys USING btree (company_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_trigger_prefs_unique ON public.contact_trigger_preferences USING btree (contact_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_user_disc_current ON public.user_disc_profile USING btree (user_id) WHERE (is_current = true);
CREATE INDEX IF NOT EXISTS idx_webhook_logs_webhook_id ON public.webhook_logs USING btree (webhook_id);
CREATE INDEX IF NOT EXISTS idx_webhooks_created_by ON public.webhooks USING btree (created_by);
DO $do$
BEGIN
ALTER TABLE ONLY public.churn_risk_factors
    ADD CONSTRAINT churn_risk_factors_factor_name_key UNIQUE (factor_name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.churn_risk_factors
    ADD CONSTRAINT churn_risk_factors_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.closing_score_config
    ADD CONSTRAINT closing_score_config_factor_name_key UNIQUE (factor_name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.closing_score_config
    ADD CONSTRAINT closing_score_config_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.cnpj_cache
    ADD CONSTRAINT cnpj_cache_cnpj_key UNIQUE (cnpj);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.cnpj_cache
    ADD CONSTRAINT cnpj_cache_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_company_id_key UNIQUE (company_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.digest_history
    ADD CONSTRAINT digest_history_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.disc_approach_recommendations
    ADD CONSTRAINT disc_approach_recommendations_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_entity_type_entity_1_id_entity_2_id_key UNIQUE (entity_type, entity_1_id, entity_2_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.eq_assessment_questions
    ADD CONSTRAINT eq_assessment_questions_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.import_jobs
    ADD CONSTRAINT import_jobs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.integration_logs
    ADD CONSTRAINT integration_logs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_codigo_key UNIQUE (codigo);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.notification_settings
    ADD CONSTRAINT notification_settings_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.report_executions
    ADD CONSTRAINT report_executions_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sales_scripts
    ADD CONSTRAINT sales_scripts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sales_scripts
    ADD CONSTRAINT sales_scripts_script_code_key UNIQUE (script_code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.scheduled_reports
    ADD CONSTRAINT scheduled_reports_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.script_sections
    ADD CONSTRAINT script_sections_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sleight_of_mouth_examples
    ADD CONSTRAINT sleight_of_mouth_examples_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sleight_of_mouth_patterns
    ADD CONSTRAINT sleight_of_mouth_patterns_pattern_code_key UNIQUE (pattern_code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sleight_of_mouth_patterns
    ADD CONSTRAINT sleight_of_mouth_patterns_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_nome_key UNIQUE (nome);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.user_disc_profile
    ADD CONSTRAINT user_disc_profile_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.vak_keywords
    ADD CONSTRAINT vak_keywords_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.webhook_logs
    ADD CONSTRAINT webhook_logs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_territory_id_fkey FOREIGN KEY (territory_id) REFERENCES public.territories(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_competitor_id_fkey FOREIGN KEY (competitor_id) REFERENCES public.competitors(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_discovered_in_interaction_id_fkey FOREIGN KEY (discovered_in_interaction_id) REFERENCES public.interactions(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.digest_history
    ADD CONSTRAINT digest_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.import_jobs
    ADD CONSTRAINT import_jobs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.integration_logs
    ADD CONSTRAINT integration_logs_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.integrations(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_source_id_fkey FOREIGN KEY (source_id) REFERENCES public.lead_sources(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.pipeline_stages(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.notification_settings
    ADD CONSTRAINT notification_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.report_executions
    ADD CONSTRAINT report_executions_scheduled_report_id_fkey FOREIGN KEY (scheduled_report_id) REFERENCES public.scheduled_reports(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.scheduled_reports
    ADD CONSTRAINT scheduled_reports_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.script_sections
    ADD CONSTRAINT script_sections_script_id_fkey FOREIGN KEY (script_id) REFERENCES public.sales_scripts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.sleight_of_mouth_examples
    ADD CONSTRAINT sleight_of_mouth_examples_pattern_id_fkey FOREIGN KEY (pattern_id) REFERENCES public.sleight_of_mouth_patterns(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.user_disc_profile
    ADD CONSTRAINT user_disc_profile_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.webhook_logs
    ADD CONSTRAINT webhook_logs_webhook_id_fkey FOREIGN KEY (webhook_id) REFERENCES public.webhooks(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
DO $do$
BEGIN
ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;
ALTER TABLE public.churn_risk_factors ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.closing_moment_analysis ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.closing_score_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.cnpj_cache ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.company_territories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.competitive_losses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_trigger_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.contact_values ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.customer_surveys ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.deal_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.digest_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.disc_approach_recommendations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.duplicate_candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.emotional_trend_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.eq_assessment_questions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.import_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.integration_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.leads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.nps_surveys ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.objections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pre_contact_briefings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.report_executions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sales_scripts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.satisfaction_scores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scheduled_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.script_sections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sleight_of_mouth_examples ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sleight_of_mouth_patterns ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.smart_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.trigger_usage_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_disc_profile ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vak_keywords ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhook_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.webhooks ENABLE ROW LEVEL SECURITY;

--
-- Name: alertas_inativacao; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.alertas_inativacao (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    customer_id uuid NOT NULL,
    company_id uuid NOT NULL,
    vendedor_id integer,
    vendedor_nome text,
    tipo_alerta text NOT NULL,
    severidade integer NOT NULL,
    dias_sem_compra integer NOT NULL,
    dias_para_inativar integer,
    valor_em_risco numeric(15,2),
    titulo text NOT NULL,
    mensagem text,
    acao_sugerida text,
    status text DEFAULT 'PENDENTE'::text NOT NULL,
    resolvido_em timestamp with time zone,
    resolvido_por_id integer,
    resolvido_por_nome text,
    observacao_resolucao text,
    data_referencia date DEFAULT CURRENT_DATE NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT alertas_inativacao_severidade_check CHECK (((severidade >= 1) AND (severidade <= 3))),
    CONSTRAINT alertas_inativacao_status_check CHECK ((status = ANY (ARRAY['PENDENTE'::text, 'VISTO'::text, 'EM_ANDAMENTO'::text, 'RESOLVIDO'::text, 'IGNORADO'::text, 'EXPIRADO'::text]))),
    CONSTRAINT alertas_inativacao_tipo_alerta_check CHECK ((tipo_alerta = ANY (ARRAY['RISCO'::text, 'CRITICO'::text, 'INATIVAR'::text])))
);




--
-- Name: deals; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.deals (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo character varying(20),
    titulo character varying(255) NOT NULL,
    pipeline_id uuid NOT NULL,
    stage_id uuid NOT NULL,
    status public.deal_status DEFAULT 'aberto'::public.deal_status,
    company_id uuid NOT NULL,
    contact_id uuid,
    lead_id uuid,
    source_id uuid,
    valor numeric(15,2) DEFAULT 0 NOT NULL,
    valor_mensal_recorrente numeric(15,2),
    desconto_percentual numeric(5,2) DEFAULT 0,
    desconto_valor numeric(15,2) DEFAULT 0,
    valor_final numeric(15,2),
    probabilidade integer DEFAULT 0,
    valor_ponderado numeric(15,2),
    data_previsao_fechamento date,
    data_fechamento date,
    owner_id uuid NOT NULL,
    created_by_id uuid,
    loss_reason_id uuid,
    loss_reason_detalhe text,
    concorrente_vencedor character varying(255),
    sla_expira_em timestamp with time zone,
    sla_status character varying(20) DEFAULT 'ok'::character varying,
    prioridade public.priority_level DEFAULT 'media'::public.priority_level,
    descricao text,
    proximos_passos text,
    observacoes text,
    tags_array text[] DEFAULT '{}'::text[],
    dados_extras jsonb DEFAULT '{}'::jsonb,
    dias_no_pipeline integer,
    dias_no_estagio_atual integer,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    deleted_at timestamp with time zone,
    CONSTRAINT deals_probabilidade_check CHECK (((probabilidade >= 0) AND (probabilidade <= 100)))
);




--
-- Name: inactivity_alerts; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.inactivity_alerts (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid,
    company_id uuid,
    alert_type character varying(50) NOT NULL,
    days_inactive integer,
    last_interaction_date timestamp with time zone,
    previous_interaction_frequency numeric(5,2),
    current_interaction_frequency numeric(5,2),
    severity character varying(20),
    risk_score integer,
    context_data jsonb,
    recommended_actions text[],
    urgency_reason text,
    status character varying(20) DEFAULT 'active'::character varying,
    acknowledged_by uuid,
    acknowledged_at timestamp with time zone,
    resolution_notes text,
    resolved_at timestamp with time zone,
    notification_sent boolean DEFAULT false,
    notification_sent_at timestamp with time zone,
    detected_at timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now()
);




--
-- Name: notifications; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.notifications (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    user_id uuid NOT NULL,
    notification_type character varying(50) NOT NULL,
    category character varying(50),
    priority integer DEFAULT 5,
    title character varying(255) NOT NULL,
    message text,
    icon character varying(50),
    contact_id uuid,
    company_id uuid,
    deal_id uuid,
    interaction_id uuid,
    task_id uuid,
    action_url text,
    action_label character varying(100),
    secondary_action_url text,
    secondary_action_label character varying(100),
    metadata jsonb,
    channels_sent text[],
    sent_at timestamp with time zone,
    is_read boolean DEFAULT false,
    read_at timestamp with time zone,
    is_actioned boolean DEFAULT false,
    actioned_at timestamp with time zone,
    action_taken character varying(100),
    is_dismissed boolean DEFAULT false,
    dismissed_at timestamp with time zone,
    scheduled_for timestamp with time zone DEFAULT now(),
    expires_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now()
);


-- Preambulo do pg_dump removido: esta linha zerava o search_path da SESSAO (is_local=false),
-- e o gate de RLS aplica todas as migrations pendentes numa unica sessao psql. Com search_path
-- vazio, a migration seguinte (20261207261000) morria em
-- 'type cor_grupo does not exist' ao declarar find_companies_by_cor(p_cor cor_grupo), e as 64
-- fixtures de tests/rls reprovavam. O resto deste arquivo e o dump usam nomes qualificados.




--
-- Name: TABLE alertas_inativacao; Type: ACL; Schema: _dormant; Owner: -
--

GRANT ALL ON TABLE _dormant.alertas_inativacao TO service_role;


GRANT SELECT ON TABLE _dormant.alertas_inativacao TO anon;


GRANT SELECT ON TABLE _dormant.alertas_inativacao TO authenticated;




--
-- Name: TABLE deals; Type: ACL; Schema: _dormant; Owner: -
--

GRANT ALL ON TABLE _dormant.deals TO service_role;


GRANT SELECT ON TABLE _dormant.deals TO anon;


GRANT SELECT ON TABLE _dormant.deals TO authenticated;




--
-- Name: TABLE inactivity_alerts; Type: ACL; Schema: _dormant; Owner: -
--

GRANT ALL ON TABLE _dormant.inactivity_alerts TO service_role;


GRANT SELECT ON TABLE _dormant.inactivity_alerts TO anon;


GRANT SELECT ON TABLE _dormant.inactivity_alerts TO authenticated;




--
-- Name: TABLE notifications; Type: ACL; Schema: _dormant; Owner: -
--

GRANT ALL ON TABLE _dormant.notifications TO service_role;


GRANT SELECT ON TABLE _dormant.notifications TO anon;


GRANT SELECT ON TABLE _dormant.notifications TO authenticated;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.alertas_inativacao
    ADD CONSTRAINT alertas_inativacao_customer_id_tipo_alerta_data_referencia_key UNIQUE (customer_id, tipo_alerta, data_referencia);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.alertas_inativacao
    ADD CONSTRAINT alertas_inativacao_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_codigo_key UNIQUE (codigo);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.inactivity_alerts
    ADD CONSTRAINT inactivity_alerts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.alertas_inativacao
    ADD CONSTRAINT alertas_inativacao_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.alertas_inativacao
    ADD CONSTRAINT alertas_inativacao_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES public.leads(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_loss_reason_id_fkey FOREIGN KEY (loss_reason_id) REFERENCES public.loss_reasons(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_source_id_fkey FOREIGN KEY (source_id) REFERENCES public.lead_sources(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.deals
    ADD CONSTRAINT deals_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.pipeline_stages(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.inactivity_alerts
    ADD CONSTRAINT inactivity_alerts_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.inactivity_alerts
    ADD CONSTRAINT inactivity_alerts_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.inactivity_alerts
    ADD CONSTRAINT inactivity_alerts_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.notifications
    ADD CONSTRAINT notifications_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.notifications
    ADD CONSTRAINT notifications_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.notifications
    ADD CONSTRAINT notifications_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

DO $do$
BEGIN
ALTER TABLE ONLY _dormant.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias OR undefined_table OR undefined_column THEN NULL;
END
$do$;

ALTER TABLE _dormant.inactivity_alerts ENABLE ROW LEVEL SECURITY;
