-- Recupera tipos, sequencias e tabelas de public que existem em producao e nao
-- nascem de nenhuma migration do repo.
--
-- Medicao de 2026-12-08 em pgxfvjmuubtbowutlide contra o replay completo das
-- migrations:
--   * 15 tipos enum (lead_status, deal_status, company_type, contact_role,
--     motivo_carteira, workflow_action_type, cor_grupo, evento_tipo, ...);
--   * 2 sequencias (proposal_number_seq, quote_number_seq);
--   * 36 tabelas de public + as 4 tabelas de _dormant que as views de public
--     consultam (o restante do _dormant fica fora por ser quarentena sem uso
--     pela aplicacao);
--   * indices e constraints dessas tabelas.
--
-- 112 dessas 36 tabelas ja estao declaradas em src/integrations/supabase/types.ts
-- (audit_log, tags, leads, webhooks, nps_surveys, vak_keywords, ...), ou seja: o
-- app consulta tabelas que o ambiente provisionado pelo repo nao criava. Sem os
-- enums, as proprias tabelas nao sobem.
--
-- DDL extraido de producao com pg_dump 17.11 (--schema-only --no-owner),
-- convertido para forma idempotente: CREATE TABLE IF NOT EXISTS, CREATE [UNIQUE]
-- INDEX IF NOT EXISTS, e DO com duplicate_object para constraints. Em producao a
-- migration e no-op.
--
-- As views, materialized views, policies, triggers e grants dessas tabelas ficam
-- em 20261207262000 (depois das funcoes, que as policies e triggers usam).
--
-- Fonte: pgxfvjmuubtbowutlide em 2026-12-08.

-- Recupera tipos, sequencias e relacoes que existem em producao e nao nascem de
-- nenhuma migration do repo.
--
-- Medicao de 2026-12-08 comparando pg_class/pg_type/pg_enum de
-- pgxfvjmuubtbowutlide com um replay completo das migrations:
--   * 15 tipos enum de public que o repo nunca criou (lead_status, deal_status,
--     company_type, contact_role, motivo_carteira, workflow_action_type, ...);
--   * 2 sequencias (proposal_number_seq, quote_number_seq);
--   * 124 relacoes de public (36 tabelas + 88 views), das quais 112 sao declaradas por
--     src/integrations/supabase/types.ts, ou seja o app consulta: tags, leads,
--     webhooks, nps_surveys, objections, sales_scripts, vak_keywords,
--     company_territories, import_jobs, integration_logs, deal_items,
--     customer_surveys, churn_risk_factors, ... e 88 views vw_*/v_*/mv_daily_*.
-- Sem isso, um ambiente provisionado so pelo repo fica sem tabela/view que a
-- aplicacao usa, e sem os enums as proprias tabelas nao sobem.
--
--   * 4 tabelas de _dormant (alertas_inativacao, deals, inactivity_alerts,
--     notifications) que 9 views de public consultam; o restante do _dormant
--     fica fora por ser quarentena sem uso pela aplicacao;
--   * 2 materialized views de reporting (mv_daily_kpis, mv_daily_stats), que as
--     views de public usam.
--
-- DDL: enums/sequencias gerados de pg_enum/pg_class; relacoes por pg_dump 17.11
-- (--schema-only --no-owner), com colunas, PKs, uniques, checks, FKs, indexes,
-- policies, triggers e grants. Views mantem security_invoker=on onde producao usa.
--
-- Idempotente: CREATE TYPE/SEQUENCE/INDEX/TABLE IF NOT EXISTS / CREATE OR REPLACE
-- VIEW / DO + duplicate_object. Em producao a migration e no-op.
--
-- Fonte: pgxfvjmuubtbowutlide em 2026-12-08.

-- Tipos enum que producao tem em public e o repo nunca criou.
-- Sem eles as tabelas dos blocos seguintes nem sobem (lead_status, deal_status, ...).
-- src/integrations/supabase/types.ts ja declara todos em Database['public']['Enums'].





CREATE SCHEMA IF NOT EXISTS _dormant;






--
-- PostgreSQL database dump complete
--


-- reporting.mv_*: KPIs diarios que as views de public usam.
CREATE SCHEMA IF NOT EXISTS reporting;


DO $do$ BEGIN CREATE TYPE public.channel_type AS ENUM ('whatsapp', 'email', 'telefone', 'sms', 'reuniao_presencial', 'reuniao_online', 'chat_site', 'redes_sociais', 'bitrix_chat'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.company_size AS ENUM ('mei', 'micro', 'pequena', 'media', 'grande', 'enterprise'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.company_type AS ENUM ('cliente', 'fornecedor', 'parceiro', 'transportadora', 'grafica', 'prospect', 'inativo'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.contact_role AS ENUM ('decisor', 'comprador', 'financeiro', 'operacional', 'marketing', 'ti', 'juridico', 'recepcao', 'outros'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.cor_grupo AS ENUM ('branco', 'preto', 'cinza', 'prata', 'dourado', 'vermelho', 'laranja', 'amarelo', 'verde', 'azul', 'azul_marinho', 'roxo', 'rosa', 'marrom', 'bege', 'transparente', 'multicolor'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.deal_status AS ENUM ('aberto', 'ganho', 'perdido', 'cancelado', 'suspenso'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.evento_tipo AS ENUM ('CADASTRO', 'ATIVACAO', 'INATIVACAO', 'REATIVACAO', 'PRIMEIRA_COMPRA', 'COMPRA', 'TRANSFERENCIA', 'RODIZIO', 'ATRIBUIDO_SDR', 'QUALIFICADO_SDR', 'TENTATIVA_CONTATO'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.gender AS ENUM ('masculino', 'feminino', 'outro', 'nao_informado'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.interaction_direction AS ENUM ('inbound', 'outbound'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.interaction_status AS ENUM ('pendente', 'em_andamento', 'concluido', 'cancelado', 'sem_resposta', 'agendado'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.lead_status AS ENUM ('novo', 'contatado', 'qualificando', 'qualificado', 'desqualificado', 'convertido'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.motivo_carteira AS ENUM ('NOVO_CLIENTE', 'RODIZIO_ANUAL', 'TRANSFERENCIA', 'REATIVACAO', 'IMPORTACAO_INICIAL'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.priority_level AS ENUM ('baixa', 'media', 'alta', 'urgente'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.workflow_action_type AS ENUM ('send_email', 'send_whatsapp', 'create_task', 'change_stage', 'change_owner', 'add_tag', 'webhook', 'notify_user', 'create_activity'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;





DO $do$ BEGIN CREATE TYPE public.workflow_trigger_type AS ENUM ('lead_created', 'lead_stage_changed', 'lead_status_changed', 'deal_created', 'deal_stage_changed', 'deal_status_changed', 'deal_value_changed', 'sla_warning', 'sla_expired', 'scheduled'); EXCEPTION WHEN duplicate_object THEN NULL; END $do$;






-- Sequencias usadas por numeracao de proposta/orcamento.
CREATE SEQUENCE IF NOT EXISTS public.proposal_number_seq;





CREATE SEQUENCE IF NOT EXISTS public.quote_number_seq;






--
-- PostgreSQL database dump
--

--
-- Name: alertas_inativacao; Type: TABLE; Schema: _dormant; Owner: -
--






--
-- Name: churn_risk_factors; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: closing_moment_analysis; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: closing_score_config; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: cnpj_cache; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: company_territories; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.company_territories (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid NOT NULL,
    territory_id uuid NOT NULL,
    assigned_at timestamp with time zone DEFAULT now()
);






--
-- Name: competitive_losses; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: contact_trigger_preferences; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: contact_values; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: customer_surveys; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: deal_items; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: digest_history; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: disc_approach_recommendations; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: duplicate_candidates; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: emotional_trend_snapshots; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: eq_assessment_questions; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: import_jobs; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: integration_logs; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: leads; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: notification_settings; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: nps_surveys; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: objections; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: pre_contact_briefings; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: report_executions; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: sales_scripts; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: satisfaction_scores; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: scheduled_reports; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: script_sections; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: sleight_of_mouth_examples; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: sleight_of_mouth_patterns; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: smart_reminders; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.tags (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    nome character varying(50) NOT NULL,
    descricao character varying(255),
    cor character varying(7),
    categoria character varying(50),
    created_at timestamp with time zone DEFAULT now()
);






--
-- Name: trigger_usage_log; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: user_disc_profile; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: vak_keywords; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: webhook_logs; Type: TABLE; Schema: public; Owner: -
--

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






--
-- Name: webhooks; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE IF NOT EXISTS public.webhooks (

-- _dormant.* referenciam public.companies/public.leads por FK; entram ao fim do
-- bloco de CREATE TABLE, antes das constraints.
CREATE TABLE IF NOT EXISTS _dormant.alertas_inativacao ( id uuid DEFAULT gen_random_uuid() NOT NULL, customer_id uuid NOT NULL, company_id uuid NOT NULL, vendedor_id integer, vendedor_nome text, tipo_alerta text NOT NULL, severidade integer NOT NULL, dias_sem_compra integer NOT NULL, dias_para_inativar integer, valor_em_risco numeric(15,2), titulo text NOT NULL, mensagem text, acao_sugerida text, status text DEFAULT 'PENDENTE'::text NOT NULL, resolvido_em timestamp with time zone, resolvido_por_id integer, resolvido_por_nome text, observacao_resolucao text, data_referencia date DEFAULT CURRENT_DATE NOT NULL, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), CONSTRAINT alertas_inativacao_severidade_check CHECK (((severidade >= 1) AND (severidade <= 3))), CONSTRAINT alertas_inativacao_status_check CHECK ((status = ANY (ARRAY['PENDENTE'::text, 'VISTO'::text, 'EM_ANDAMENTO'::text, 'RESOLVIDO'::text, 'IGNORADO'::text, 'EXPIRADO'::text]))), CONSTRAINT alertas_inativacao_tipo_alerta_check CHECK ((tipo_alerta = ANY (ARRAY['RISCO'::text, 'CRITICO'::text, 'INATIVAR'::text]))) );






--
-- Name: deals; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.deals ( id uuid DEFAULT gen_random_uuid() NOT NULL, codigo character varying(20), titulo character varying(255) NOT NULL, pipeline_id uuid NOT NULL, stage_id uuid NOT NULL, status public.deal_status DEFAULT 'aberto'::public.deal_status, company_id uuid NOT NULL, contact_id uuid, lead_id uuid, source_id uuid, valor numeric(15,2) DEFAULT 0 NOT NULL, valor_mensal_recorrente numeric(15,2), desconto_percentual numeric(5,2) DEFAULT 0, desconto_valor numeric(15,2) DEFAULT 0, valor_final numeric(15,2), probabilidade integer DEFAULT 0, valor_ponderado numeric(15,2), data_previsao_fechamento date, data_fechamento date, owner_id uuid NOT NULL, created_by_id uuid, loss_reason_id uuid, loss_reason_detalhe text, concorrente_vencedor character varying(255), sla_expira_em timestamp with time zone, sla_status character varying(20) DEFAULT 'ok'::character varying, prioridade public.priority_level DEFAULT 'media'::public.priority_level, descricao text, proximos_passos text, observacoes text, tags_array text[] DEFAULT '{}'::text[], dados_extras jsonb DEFAULT '{}'::jsonb, dias_no_pipeline integer, dias_no_estagio_atual integer, created_at timestamp with time zone DEFAULT now(), updated_at timestamp with time zone DEFAULT now(), deleted_at timestamp with time zone, CONSTRAINT deals_probabilidade_check CHECK (((probabilidade >= 0) AND (probabilidade <= 100))) );






--
-- Name: inactivity_alerts; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.inactivity_alerts ( id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL, contact_id uuid, company_id uuid, alert_type character varying(50) NOT NULL, days_inactive integer, last_interaction_date timestamp with time zone, previous_interaction_frequency numeric(5,2), current_interaction_frequency numeric(5,2), severity character varying(20), risk_score integer, context_data jsonb, recommended_actions text[], urgency_reason text, status character varying(20) DEFAULT 'active'::character varying, acknowledged_by uuid, acknowledged_at timestamp with time zone, resolution_notes text, resolved_at timestamp with time zone, notification_sent boolean DEFAULT false, notification_sent_at timestamp with time zone, detected_at timestamp with time zone DEFAULT now(), created_at timestamp with time zone DEFAULT now() );






--
-- Name: notifications; Type: TABLE; Schema: _dormant; Owner: -
--

CREATE TABLE IF NOT EXISTS _dormant.notifications ( id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL, user_id uuid NOT NULL, notification_type character varying(50) NOT NULL, category character varying(50), priority integer DEFAULT 5, title character varying(255) NOT NULL, message text, icon character varying(50), contact_id uuid, company_id uuid, deal_id uuid, interaction_id uuid, task_id uuid, action_url text, action_label character varying(100), secondary_action_url text, secondary_action_label character varying(100), metadata jsonb, channels_sent text[], sent_at timestamp with time zone, is_read boolean DEFAULT false, read_at timestamp with time zone, is_actioned boolean DEFAULT false, actioned_at timestamp with time zone, action_taken character varying(100), is_dismissed boolean DEFAULT false, dismissed_at timestamp with time zone, scheduled_for timestamp with time zone DEFAULT now(), expires_at timestamp with time zone, created_at timestamp with time zone DEFAULT now() );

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






--
-- Name: idx_company_territories_territory_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_company_territories_territory_id ON public.company_territories USING btree (territory_id);






--
-- Name: idx_competitive_losses_company_id_fk; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_competitive_losses_company_id_fk ON public.competitive_losses USING btree (company_id);






--
-- Name: idx_competitive_losses_competitor_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_competitive_losses_competitor_id ON public.competitive_losses USING btree (competitor_id);






--
-- Name: idx_competitive_losses_deal_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_competitive_losses_deal_id ON public.competitive_losses USING btree (deal_id);






--
-- Name: idx_competitive_losses_reported_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_competitive_losses_reported_by ON public.competitive_losses USING btree (reported_by);






--
-- Name: idx_customer_surveys_contact_id_fk; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_customer_surveys_contact_id_fk ON public.customer_surveys USING btree (contact_id);






--
-- Name: idx_customer_surveys_sent_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_customer_surveys_sent_by ON public.customer_surveys USING btree (sent_by);






--
-- Name: idx_deal_items_deal_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_deal_items_deal_id ON public.deal_items USING btree (deal_id);






--
-- Name: idx_deal_items_product_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_deal_items_product_id ON public.deal_items USING btree (product_id);






--
-- Name: idx_duplicate_candidates_reviewed_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_duplicate_candidates_reviewed_by ON public.duplicate_candidates USING btree (reviewed_by);






--
-- Name: idx_import_jobs_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_import_jobs_created_by ON public.import_jobs USING btree (created_by);






--
-- Name: idx_integration_logs_integration_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_integration_logs_integration_id ON public.integration_logs USING btree (integration_id);






--
-- Name: idx_notif_settings_user; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX IF NOT EXISTS idx_notif_settings_user ON public.notification_settings USING btree (user_id);






--
-- Name: idx_nps_surveys_company; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_nps_surveys_company ON public.nps_surveys USING btree (company_id);






--
-- Name: idx_nps_surveys_contact_id_fk; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_nps_surveys_contact_id_fk ON public.nps_surveys USING btree (contact_id);






--
-- Name: idx_nps_surveys_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_nps_surveys_created_by ON public.nps_surveys USING btree (created_by);






--
-- Name: idx_report_executions_scheduled_report_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_report_executions_scheduled_report_id ON public.report_executions USING btree (scheduled_report_id);






--
-- Name: idx_scheduled_reports_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_scheduled_reports_created_by ON public.scheduled_reports USING btree (created_by);






--
-- Name: idx_script_sections_script_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_script_sections_script_id ON public.script_sections USING btree (script_id);






--
-- Name: idx_sleight_of_mouth_examples_pattern_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_sleight_of_mouth_examples_pattern_id ON public.sleight_of_mouth_examples USING btree (pattern_id);






--
-- Name: idx_surveys_company; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_surveys_company ON public.customer_surveys USING btree (company_id);






--
-- Name: idx_trigger_prefs_unique; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX IF NOT EXISTS idx_trigger_prefs_unique ON public.contact_trigger_preferences USING btree (contact_id);






--
-- Name: idx_user_disc_current; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX IF NOT EXISTS idx_user_disc_current ON public.user_disc_profile USING btree (user_id) WHERE (is_current = true);






--
-- Name: idx_webhook_logs_webhook_id; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_webhook_logs_webhook_id ON public.webhook_logs USING btree (webhook_id);






--
-- Name: idx_webhooks_created_by; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX IF NOT EXISTS idx_webhooks_created_by ON public.webhooks USING btree (created_by);






--
-- Name: alertas_inativacao alertas_inativacao_customer_id_tipo_alerta_data_referencia_key; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.alertas_inativacao     ADD CONSTRAINT alertas_inativacao_customer_id_tipo_alerta_data_referencia_key UNIQUE (customer_id, tipo_alerta, data_referencia);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: alertas_inativacao alertas_inativacao_pkey; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.alertas_inativacao     ADD CONSTRAINT alertas_inativacao_pkey PRIMARY KEY (id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_codigo_key; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_codigo_key UNIQUE (codigo);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_pkey; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_pkey PRIMARY KEY (id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: inactivity_alerts inactivity_alerts_pkey; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.inactivity_alerts     ADD CONSTRAINT inactivity_alerts_pkey PRIMARY KEY (id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.notifications     ADD CONSTRAINT notifications_pkey PRIMARY KEY (id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: churn_risk_factors churn_risk_factors_factor_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.churn_risk_factors ADD CONSTRAINT churn_risk_factors_factor_name_key UNIQUE (factor_name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: churn_risk_factors churn_risk_factors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.churn_risk_factors ADD CONSTRAINT churn_risk_factors_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: closing_moment_analysis closing_moment_analysis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.closing_moment_analysis ADD CONSTRAINT closing_moment_analysis_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: closing_score_config closing_score_config_factor_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.closing_score_config ADD CONSTRAINT closing_score_config_factor_name_key UNIQUE (factor_name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: closing_score_config closing_score_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.closing_score_config ADD CONSTRAINT closing_score_config_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: cnpj_cache cnpj_cache_cnpj_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.cnpj_cache ADD CONSTRAINT cnpj_cache_cnpj_key UNIQUE (cnpj);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: cnpj_cache cnpj_cache_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.cnpj_cache ADD CONSTRAINT cnpj_cache_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: company_territories company_territories_company_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.company_territories ADD CONSTRAINT company_territories_company_id_key UNIQUE (company_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: company_territories company_territories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.company_territories ADD CONSTRAINT company_territories_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: competitive_losses competitive_losses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.competitive_losses ADD CONSTRAINT competitive_losses_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_trigger_preferences contact_trigger_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_trigger_preferences ADD CONSTRAINT contact_trigger_preferences_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_values contact_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_values ADD CONSTRAINT contact_values_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: customer_surveys customer_surveys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.customer_surveys ADD CONSTRAINT customer_surveys_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deal_items deal_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.deal_items ADD CONSTRAINT deal_items_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: digest_history digest_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.digest_history ADD CONSTRAINT digest_history_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: disc_approach_recommendations disc_approach_recommendations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.disc_approach_recommendations ADD CONSTRAINT disc_approach_recommendations_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: duplicate_candidates duplicate_candidates_entity_type_entity_1_id_entity_2_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.duplicate_candidates ADD CONSTRAINT duplicate_candidates_entity_type_entity_1_id_entity_2_id_key UNIQUE (entity_type, entity_1_id, entity_2_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: duplicate_candidates duplicate_candidates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.duplicate_candidates ADD CONSTRAINT duplicate_candidates_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.emotional_trend_snapshots ADD CONSTRAINT emotional_trend_snapshots_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: eq_assessment_questions eq_assessment_questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.eq_assessment_questions ADD CONSTRAINT eq_assessment_questions_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: import_jobs import_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.import_jobs ADD CONSTRAINT import_jobs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: integration_logs integration_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.integration_logs ADD CONSTRAINT integration_logs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_codigo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_codigo_key UNIQUE (codigo);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notification_settings notification_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.notification_settings ADD CONSTRAINT notification_settings_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: nps_surveys nps_surveys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.nps_surveys ADD CONSTRAINT nps_surveys_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: objections objections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.objections ADD CONSTRAINT objections_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: pre_contact_briefings pre_contact_briefings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.pre_contact_briefings ADD CONSTRAINT pre_contact_briefings_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: report_executions report_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.report_executions ADD CONSTRAINT report_executions_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sales_scripts sales_scripts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sales_scripts ADD CONSTRAINT sales_scripts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sales_scripts sales_scripts_script_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sales_scripts ADD CONSTRAINT sales_scripts_script_code_key UNIQUE (script_code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: satisfaction_scores satisfaction_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.satisfaction_scores ADD CONSTRAINT satisfaction_scores_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: scheduled_reports scheduled_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.scheduled_reports ADD CONSTRAINT scheduled_reports_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: script_sections script_sections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.script_sections ADD CONSTRAINT script_sections_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sleight_of_mouth_examples sleight_of_mouth_examples_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sleight_of_mouth_examples ADD CONSTRAINT sleight_of_mouth_examples_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sleight_of_mouth_patterns sleight_of_mouth_patterns_pattern_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sleight_of_mouth_patterns ADD CONSTRAINT sleight_of_mouth_patterns_pattern_code_key UNIQUE (pattern_code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sleight_of_mouth_patterns sleight_of_mouth_patterns_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sleight_of_mouth_patterns ADD CONSTRAINT sleight_of_mouth_patterns_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: smart_reminders smart_reminders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.smart_reminders ADD CONSTRAINT smart_reminders_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: tags tags_nome_key; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.tags ADD CONSTRAINT tags_nome_key UNIQUE (nome);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.tags ADD CONSTRAINT tags_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: trigger_usage_log trigger_usage_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.trigger_usage_log ADD CONSTRAINT trigger_usage_log_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: user_disc_profile user_disc_profile_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.user_disc_profile ADD CONSTRAINT user_disc_profile_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: vak_keywords vak_keywords_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.vak_keywords ADD CONSTRAINT vak_keywords_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: webhook_logs webhook_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.webhook_logs ADD CONSTRAINT webhook_logs_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: webhooks webhooks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.webhooks ADD CONSTRAINT webhooks_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: alertas_inativacao alertas_inativacao_company_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.alertas_inativacao     ADD CONSTRAINT alertas_inativacao_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: alertas_inativacao alertas_inativacao_customer_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.alertas_inativacao     ADD CONSTRAINT alertas_inativacao_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_company_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_contact_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_lead_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES public.leads(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_loss_reason_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_loss_reason_id_fkey FOREIGN KEY (loss_reason_id) REFERENCES public.loss_reasons(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_pipeline_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_source_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_source_id_fkey FOREIGN KEY (source_id) REFERENCES public.lead_sources(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deals deals_stage_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.deals     ADD CONSTRAINT deals_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.pipeline_stages(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: inactivity_alerts inactivity_alerts_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.inactivity_alerts     ADD CONSTRAINT inactivity_alerts_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES public.profiles(id);
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: inactivity_alerts inactivity_alerts_company_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.inactivity_alerts     ADD CONSTRAINT inactivity_alerts_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: inactivity_alerts inactivity_alerts_contact_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.inactivity_alerts     ADD CONSTRAINT inactivity_alerts_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notifications notifications_company_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.notifications     ADD CONSTRAINT notifications_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notifications notifications_contact_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.notifications     ADD CONSTRAINT notifications_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notifications notifications_interaction_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.notifications     ADD CONSTRAINT notifications_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY _dormant.notifications     ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: closing_moment_analysis closing_moment_analysis_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.closing_moment_analysis ADD CONSTRAINT closing_moment_analysis_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: closing_moment_analysis closing_moment_analysis_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.closing_moment_analysis ADD CONSTRAINT closing_moment_analysis_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: company_territories company_territories_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.company_territories ADD CONSTRAINT company_territories_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: company_territories company_territories_territory_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.company_territories ADD CONSTRAINT company_territories_territory_id_fkey FOREIGN KEY (territory_id) REFERENCES public.territories(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: competitive_losses competitive_losses_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.competitive_losses ADD CONSTRAINT competitive_losses_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: competitive_losses competitive_losses_competitor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.competitive_losses ADD CONSTRAINT competitive_losses_competitor_id_fkey FOREIGN KEY (competitor_id) REFERENCES public.competitors(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: competitive_losses competitive_losses_deal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.competitive_losses ADD CONSTRAINT competitive_losses_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: competitive_losses competitive_losses_reported_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.competitive_losses ADD CONSTRAINT competitive_losses_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_trigger_preferences contact_trigger_preferences_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_trigger_preferences ADD CONSTRAINT contact_trigger_preferences_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_trigger_preferences contact_trigger_preferences_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_trigger_preferences ADD CONSTRAINT contact_trigger_preferences_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_values contact_values_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_values ADD CONSTRAINT contact_values_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_values contact_values_discovered_in_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_values ADD CONSTRAINT contact_values_discovered_in_interaction_id_fkey FOREIGN KEY (discovered_in_interaction_id) REFERENCES public.interactions(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: contact_values contact_values_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.contact_values ADD CONSTRAINT contact_values_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: customer_surveys customer_surveys_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.customer_surveys ADD CONSTRAINT customer_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: customer_surveys customer_surveys_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.customer_surveys ADD CONSTRAINT customer_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: customer_surveys customer_surveys_sent_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.customer_surveys ADD CONSTRAINT customer_surveys_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deal_items deal_items_deal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.deal_items ADD CONSTRAINT deal_items_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: deal_items deal_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.deal_items ADD CONSTRAINT deal_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: digest_history digest_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.digest_history ADD CONSTRAINT digest_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: duplicate_candidates duplicate_candidates_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.duplicate_candidates ADD CONSTRAINT duplicate_candidates_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.emotional_trend_snapshots ADD CONSTRAINT emotional_trend_snapshots_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.emotional_trend_snapshots ADD CONSTRAINT emotional_trend_snapshots_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: import_jobs import_jobs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.import_jobs ADD CONSTRAINT import_jobs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: integration_logs integration_logs_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.integration_logs ADD CONSTRAINT integration_logs_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.integrations(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_pipeline_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_source_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_source_id_fkey FOREIGN KEY (source_id) REFERENCES public.lead_sources(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: leads leads_stage_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.leads ADD CONSTRAINT leads_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.pipeline_stages(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: notification_settings notification_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.notification_settings ADD CONSTRAINT notification_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: nps_surveys nps_surveys_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.nps_surveys ADD CONSTRAINT nps_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: nps_surveys nps_surveys_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.nps_surveys ADD CONSTRAINT nps_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: nps_surveys nps_surveys_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.nps_surveys ADD CONSTRAINT nps_surveys_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: objections objections_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.objections ADD CONSTRAINT objections_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: objections objections_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.objections ADD CONSTRAINT objections_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: objections objections_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.objections ADD CONSTRAINT objections_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: pre_contact_briefings pre_contact_briefings_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.pre_contact_briefings ADD CONSTRAINT pre_contact_briefings_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: pre_contact_briefings pre_contact_briefings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.pre_contact_briefings ADD CONSTRAINT pre_contact_briefings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: report_executions report_executions_scheduled_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.report_executions ADD CONSTRAINT report_executions_scheduled_report_id_fkey FOREIGN KEY (scheduled_report_id) REFERENCES public.scheduled_reports(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: satisfaction_scores satisfaction_scores_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.satisfaction_scores ADD CONSTRAINT satisfaction_scores_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: satisfaction_scores satisfaction_scores_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.satisfaction_scores ADD CONSTRAINT satisfaction_scores_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: satisfaction_scores satisfaction_scores_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.satisfaction_scores ADD CONSTRAINT satisfaction_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: scheduled_reports scheduled_reports_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.scheduled_reports ADD CONSTRAINT scheduled_reports_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: script_sections script_sections_script_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.script_sections ADD CONSTRAINT script_sections_script_id_fkey FOREIGN KEY (script_id) REFERENCES public.sales_scripts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: sleight_of_mouth_examples sleight_of_mouth_examples_pattern_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.sleight_of_mouth_examples ADD CONSTRAINT sleight_of_mouth_examples_pattern_id_fkey FOREIGN KEY (pattern_id) REFERENCES public.sleight_of_mouth_patterns(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: smart_reminders smart_reminders_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.smart_reminders ADD CONSTRAINT smart_reminders_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: smart_reminders smart_reminders_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.smart_reminders ADD CONSTRAINT smart_reminders_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: smart_reminders smart_reminders_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.smart_reminders ADD CONSTRAINT smart_reminders_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: smart_reminders smart_reminders_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.smart_reminders ADD CONSTRAINT smart_reminders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: trigger_usage_log trigger_usage_log_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.trigger_usage_log ADD CONSTRAINT trigger_usage_log_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: trigger_usage_log trigger_usage_log_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.trigger_usage_log ADD CONSTRAINT trigger_usage_log_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: trigger_usage_log trigger_usage_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.trigger_usage_log ADD CONSTRAINT trigger_usage_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: user_disc_profile user_disc_profile_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.user_disc_profile ADD CONSTRAINT user_disc_profile_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: webhook_logs webhook_logs_webhook_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.webhook_logs ADD CONSTRAINT webhook_logs_webhook_id_fkey FOREIGN KEY (webhook_id) REFERENCES public.webhooks(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: webhooks webhooks_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE ONLY public.webhooks ADD CONSTRAINT webhooks_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: inactivity_alerts; Type: ROW SECURITY; Schema: _dormant; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE _dormant.inactivity_alerts ENABLE ROW LEVEL SECURITY;
EXCEPTION
  WHEN duplicate_object OR duplicate_table OR invalid_table_definition OR duplicate_alias THEN NULL;
END
$do$;






--
-- Name: churn_risk_factors; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.churn_risk_factors ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: closing_moment_analysis; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.closing_moment_analysis ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: closing_score_config; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.closing_score_config ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: cnpj_cache; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.cnpj_cache ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: company_territories; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.company_territories ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: competitive_losses; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.competitive_losses ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: contact_trigger_preferences; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.contact_trigger_preferences ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: contact_values; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.contact_values ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: customer_surveys; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.customer_surveys ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: deal_items; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.deal_items ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: digest_history; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.digest_history ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: disc_approach_recommendations; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.disc_approach_recommendations ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: duplicate_candidates; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.duplicate_candidates ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: emotional_trend_snapshots; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.emotional_trend_snapshots ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: eq_assessment_questions; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.eq_assessment_questions ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: import_jobs; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.import_jobs ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: integration_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.integration_logs ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: leads; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.leads ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: notification_settings; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.notification_settings ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: nps_surveys; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.nps_surveys ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: objections; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.objections ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: pre_contact_briefings; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.pre_contact_briefings ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: report_executions; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.report_executions ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: sales_scripts; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.sales_scripts ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: satisfaction_scores; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.satisfaction_scores ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: scheduled_reports; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.scheduled_reports ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: script_sections; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.script_sections ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: sleight_of_mouth_examples; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.sleight_of_mouth_examples ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: sleight_of_mouth_patterns; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.sleight_of_mouth_patterns ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: smart_reminders; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.smart_reminders ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: tags; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.tags ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: trigger_usage_log; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.trigger_usage_log ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: user_disc_profile; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.user_disc_profile ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: vak_keywords; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.vak_keywords ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: webhook_logs; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.webhook_logs ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;






--
-- Name: webhooks; Type: ROW SECURITY; Schema: public; Owner: -
--

DO $do$
BEGIN
  ALTER TABLE public.webhooks ENABLE ROW LEVEL SECURITY;
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;
