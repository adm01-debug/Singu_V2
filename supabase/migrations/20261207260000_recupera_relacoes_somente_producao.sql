-- Recupera relacoes (36 tabelas + 88 views) que existem em producao e nao nascem
-- de nenhuma migration do repo.
--
-- Medicao de 2026-12-08: comparando pg_class de pgxfvjmuubtbowutlide com um replay
-- completo das migrations, 124 relacoes de public existem so em producao e
-- grep nao acha nenhuma delas em supabase/migrations. 112 delas sao declaradas por
-- src/integrations/supabase/types.ts, logo o app consulta essas tabelas e views:
-- tags, leads, webhooks, nps_surveys, objections, sales_scripts, vak_keywords,
-- company_territories, import_jobs, integration_logs, deal_items, customer_surveys,
-- e 88 views (vw_*, v_*, mv_daily_*). Um ambiente provisionado so pelo repo ficava
-- sem elas.
--
-- Conteudo: DDL gerado por pg_dump 17.11 (--schema-only --no-owner) dos 124 objetos,
-- incluindo colunas, PKs, uniques, checks, FKs, indexes, policies, triggers e grants.
-- As views mantem security_invoker=on quando producao usa isso.
--
-- Idempotente: CREATE TABLE/INDEX/SEQUENCE IF NOT EXISTS, CREATE OR REPLACE VIEW,
-- ADD CONSTRAINT/CREATE POLICY/CREATE TRIGGER dentro de DO com duplicate_object.
-- Em producao a migration e no-op (os objetos ja existem).
--
-- Fonte: pg_dump de pgxfvjmuubtbowutlide em 2026-12-08.

--
-- PostgreSQL database dump
--

\restrict 4jgdlfRDtvbv6gotsIKn80g2bLPCa5hDlDkEF9PJdyVnDbAmYG578Lsz3ylUQfJ

-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.11 (Debian 17.11-1.pgdg13+2)

SET statement_timeout = 0;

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
-- Name: mv_daily_kpis; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.mv_daily_kpis WITH (security_invoker='on') AS
 SELECT snapshot_date,
    total_companies,
    total_contacts,
    total_customers,
    active_customers,
    total_revenue,
    interactions_today,
    total_salespeople
   FROM reporting.mv_daily_kpis;

--
-- Name: mv_daily_stats; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.mv_daily_stats WITH (security_invoker='on') AS
 SELECT stats_date,
    total_companies,
    total_contacts,
    open_deals,
    pipeline_value,
    monthly_deals_won,
    monthly_revenue,
    monthly_interactions,
    monthly_proposals,
    overdue_tasks,
    overdue_followups,
    calculated_at
   FROM reporting.mv_daily_stats;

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
-- Name: v_channel_stats; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_channel_stats WITH (security_invoker='true') AS
 SELECT channel,
    count(*) AS total,
    count(*) FILTER (WHERE (data_interacao >= (CURRENT_DATE - '30 days'::interval))) AS ultimos_30d,
    count(*) FILTER (WHERE (data_interacao >= (CURRENT_DATE - '7 days'::interval))) AS ultimos_7d,
    count(DISTINCT company_id) AS empresas_distintas,
    count(DISTINCT contact_id) AS contatos_distintos
   FROM public.interactions
  GROUP BY channel
  ORDER BY (count(*)) DESC;

--
-- Name: v_companies_metrics; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_companies_metrics WITH (security_invoker='true') AS
 SELECT id,
    nome_fantasia,
    razao_social,
    cnpj,
    status,
    is_customer,
    is_supplier,
    ( SELECT count(*) AS count
           FROM public.contacts
          WHERE (contacts.company_id = c.id)) AS total_contatos,
    ( SELECT count(*) AS count
           FROM public.interactions
          WHERE (interactions.company_id = c.id)) AS total_interacoes,
    ( SELECT max(interactions.data_interacao) AS max
           FROM public.interactions
          WHERE (interactions.company_id = c.id)) AS ultima_interacao,
    created_at,
    updated_at
   FROM public.companies c;

--
-- Name: v_company_summary; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_company_summary WITH (security_invoker='true') AS
 SELECT id,
    cnpj,
    COALESCE(nome_fantasia, nome_crm) AS nome,
    (status)::text AS status,
    user_id,
    is_customer,
    ( SELECT COALESCE(p.full_name, p.email) AS "coalesce"
           FROM public.profiles p
          WHERE (p.id = c.user_id)) AS responsavel,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND ce.is_primary)
         LIMIT 1) AS email,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND cp.is_primary)
         LIMIT 1) AS telefone,
    ( SELECT ca.cidade
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
         LIMIT 1) AS cidade,
    ( SELECT ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
         LIMIT 1) AS estado,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE (i.company_id = c.id)) AS total_interactions,
    ( SELECT max(i.data_interacao) AS max
           FROM public.interactions i
          WHERE (i.company_id = c.id)) AS last_interaction,
    ( SELECT count(*) AS count
           FROM public.deals d
          WHERE ((d.company_id = c.id) AND (d.status = 'ganho'::text))) AS deals_won,
    ( SELECT COALESCE(sum(d.valor), (0)::numeric) AS "coalesce"
           FROM public.deals d
          WHERE ((d.company_id = c.id) AND (d.status = 'ganho'::text))) AS total_revenue,
    created_at
   FROM public.companies c
  WHERE (deleted_at IS NULL);

--
-- Name: v_contact_summary; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_contact_summary WITH (security_invoker='true') AS
 SELECT id,
    COALESCE(full_name, first_name) AS nome,
    cargo,
    company_id,
    ( SELECT COALESCE(c.nome_fantasia, c.nome_crm) AS "coalesce"
           FROM public.companies c
          WHERE (c.id = ct.company_id)) AS empresa,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND ce.is_primary)
         LIMIT 1) AS email,
    ( SELECT cp.numero
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND cp.is_primary)
         LIMIT 1) AS telefone,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE (i.contact_id = ct.id)) AS total_interactions,
    created_at
   FROM public.contacts ct
  WHERE (deleted_at IS NULL);

--
-- Name: v_daily_kpis; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_daily_kpis WITH (security_invoker='true') AS
 SELECT CURRENT_DATE AS date,
    ( SELECT count(*) AS count
           FROM public.companies
          WHERE (companies.deleted_at IS NULL)) AS total_companies,
    ( SELECT count(*) AS count
           FROM public.companies
          WHERE ((companies.is_customer = true) AND (companies.deleted_at IS NULL))) AS total_customers,
    ( SELECT count(*) AS count
           FROM public.contacts
          WHERE (contacts.deleted_at IS NULL)) AS total_contacts,
    ( SELECT count(*) AS count
           FROM public.deals
          WHERE (deals.status <> ALL (ARRAY['ganho'::text, 'perdido'::text]))) AS open_deals,
    ( SELECT COALESCE(sum(deals.valor), (0)::numeric) AS "coalesce"
           FROM public.deals
          WHERE (deals.status <> ALL (ARRAY['ganho'::text, 'perdido'::text]))) AS pipeline_value,
    ( SELECT count(*) AS count
           FROM public.interactions
          WHERE (date(interactions.data_interacao) = CURRENT_DATE)) AS interactions_today;

--
-- Name: v_dashboard_kpis; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_dashboard_kpis WITH (security_invoker='true') AS
 SELECT ( SELECT count(*) AS count
           FROM public.companies) AS total_empresas,
    ( SELECT count(*) AS count
           FROM public.companies
          WHERE (companies.is_customer = true)) AS total_clientes,
    ( SELECT count(*) AS count
           FROM public.contacts) AS total_contatos,
    ( SELECT count(*) AS count
           FROM public.contacts
          WHERE (contacts.company_id IS NOT NULL)) AS contatos_vinculados,
    ( SELECT count(*) AS count
           FROM public.interactions) AS total_interacoes,
    ( SELECT count(*) AS count
           FROM public.interactions
          WHERE (interactions.data_interacao >= (CURRENT_DATE - '30 days'::interval))) AS interacoes_30d,
    ( SELECT count(*) AS count
           FROM public.interactions
          WHERE (interactions.data_interacao >= (CURRENT_DATE - '7 days'::interval))) AS interacoes_7d,
    ( SELECT count(DISTINCT interactions.company_id) AS count
           FROM public.interactions
          WHERE (interactions.data_interacao >= (CURRENT_DATE - '30 days'::interval))) AS empresas_ativas_30d;

--
-- Name: v_deal_summary; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_deal_summary WITH (security_invoker='true') AS
 SELECT id,
    titulo,
    valor,
    status,
    pipeline_stage,
    probabilidade,
    company_id,
    ( SELECT COALESCE(c.nome_fantasia, c.nome_crm) AS "coalesce"
           FROM public.companies c
          WHERE (c.id = d.company_id)) AS empresa,
    user_id,
    ( SELECT COALESCE(p.full_name, p.email) AS "coalesce"
           FROM public.profiles p
          WHERE (p.id = d.user_id)) AS vendedor,
    previsao_fechamento,
    created_at,
    closed_at,
    (EXTRACT(day FROM (COALESCE(closed_at, now()) - created_at)))::integer AS cycle_days
   FROM public.deals d;

--
-- Name: v_pipeline_summary; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_pipeline_summary WITH (security_invoker='true') AS
 SELECT ps.nome AS stage,
    ps.ordem,
    count(d.id) AS deals_count,
    COALESCE(sum(d.valor), (0)::numeric) AS total_value,
    COALESCE(avg(d.valor), (0)::numeric) AS avg_value
   FROM (public.pipeline_stages ps
     LEFT JOIN public.deals d ON (((d.pipeline_stage = (ps.nome)::text) AND (d.status <> ALL (ARRAY['ganho'::text, 'perdido'::text])))))
  GROUP BY ps.nome, ps.ordem
  ORDER BY ps.ordem;

--
-- Name: v_recent_interactions; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.v_recent_interactions WITH (security_invoker='true') AS
 SELECT i.id,
    i.company_id,
    c.nome_fantasia AS empresa_nome,
    i.contact_id,
    i.channel,
    i.direction,
    i.status,
    i.assunto,
    i.resumo,
    i.data_interacao,
    i.duracao_segundos
   FROM (public.interactions i
     LEFT JOIN public.companies c ON ((i.company_id = c.id)))
  ORDER BY i.data_interacao DESC
 LIMIT 1000;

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
-- Name: vw_alertas_pendentes_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_alertas_pendentes_vendedor WITH (security_invoker='true') AS
 SELECT a.id AS alerta_id,
    a.vendedor_id,
    a.vendedor_nome,
    a.customer_id,
    a.company_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.company_emails ce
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
   FROM ((_dormant.alertas_inativacao a
     JOIN public.companies c ON ((c.id = a.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL));

--
-- Name: vw_alertas_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_alertas_vendedor WITH (security_invoker='true') AS
 SELECT a.vendedor_id,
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
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    a.dias_sem_compra,
    a.mensagem,
    a.acao_sugerida AS acao
   FROM (_dormant.alertas_inativacao a
     JOIN public.companies c ON ((c.id = a.company_id)))
  WHERE ((a.status = 'PENDENTE'::text) AND (c.deleted_at IS NULL));

--
-- Name: vw_apelidos_progresso; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_apelidos_progresso WITH (security_invoker='true') AS
 SELECT COALESCE(cu.vendedor_nome, 'Sem vendedor'::text) AS vendedor,
    count(*) AS total_contatos,
    count(c.apelido) AS com_apelido,
    (count(*) - count(c.apelido)) AS sem_apelido,
    round((((count(c.apelido))::numeric / (GREATEST(count(*), (1)::bigint))::numeric) * (100)::numeric), 1) AS percentual_preenchido
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((co.id = c.company_id)))
     LEFT JOIN public.customers cu ON ((cu.company_id = co.id)))
  WHERE (c.deleted_at IS NULL)
  GROUP BY COALESCE(cu.vendedor_nome, 'Sem vendedor'::text)
  ORDER BY (count(*) - count(c.apelido)) DESC;

--
-- Name: vw_best_closing_moments; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_best_closing_moments WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    cma.recommended_timing,
    cma.timing_score,
    cma.emotional_readiness,
    cma.engagement_level,
    cma.positive_signals,
    cma.warning_signals,
    cma.risk_of_losing,
    cma.risk_factors,
    cma.opportunity_window_start,
    cma.opportunity_window_end,
    cma.best_days,
    cma.best_time_ranges,
    cma.recommended_approach,
    cma.key_talking_points,
    cma.avoid_topics,
        CASE cma.recommended_timing
            WHEN 'now'::text THEN '🔥 AGORA!'::text
            WHEN 'soon'::text THEN '⏰ EM BREVE'::text
            WHEN 'wait'::text THEN '⏳ AGUARDAR'::text
            WHEN 'not_ready'::text THEN '❌ NÃO PRONTO'::text
            ELSE '❓ Analisar'::text
        END AS timing_status,
        CASE
            WHEN (((cma.recommended_timing)::text = 'now'::text) AND (cma.timing_score >= 80)) THEN 1
            WHEN ((cma.recommended_timing)::text = 'now'::text) THEN 2
            WHEN ((cma.recommended_timing)::text = 'soon'::text) THEN 3
            ELSE 4
        END AS priority_rank,
    cma.valid_until,
        CASE
            WHEN (cma.valid_until < now()) THEN '⚠️ Expirada'::text
            ELSE '✅ Válida'::text
        END AS validity_status
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.closing_moment_analysis cma ON (((c.id = cma.contact_id) AND (cma.is_current = true))))
  WHERE (cma.id IS NOT NULL)
  ORDER BY
        CASE
            WHEN (((cma.recommended_timing)::text = 'now'::text) AND (cma.timing_score >= 80)) THEN 1
            WHEN ((cma.recommended_timing)::text = 'now'::text) THEN 2
            WHEN ((cma.recommended_timing)::text = 'soon'::text) THEN 3
            ELSE 4
        END, cma.timing_score DESC;

--
-- Name: vw_carteira_sdr; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_carteira_sdr WITH (security_invoker='true') AS
 SELECT cust.sdr_id,
    cust.sdr_nome,
    cust.company_id,
    c.nome_crm AS empresa,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    cust.id AS customer_id,
        CASE
            WHEN (cust.ja_comprou = true) THEN 'COMPRADOR'::text
            ELSE 'PROSPECT'::text
        END AS tipo_cliente,
    cust.vendedor_id AS ultimo_closer_id,
    cust.vendedor_nome AS ultimo_closer_nome,
    cust.data_ultima_compra,
    cust.data_atribuicao_sdr,
    (EXTRACT(day FROM (now() - (cust.data_atribuicao_sdr)::timestamp with time zone)))::integer AS dias_com_sdr,
    (( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.company_id = c.id) AND (i.direction = 'outbound'::text))))::integer AS qtd_tentativas_contato,
    (( SELECT count(*) AS count
           FROM public.interactions i
          WHERE (i.company_id = c.id)))::integer AS qtd_conversas
   FROM (public.customers cust
     JOIN public.companies c ON ((c.id = cust.company_id)))
  WHERE ((c.deleted_at IS NULL) AND (cust.deleted_at IS NULL) AND (cust.sdr_id IS NOT NULL));

--
-- Name: vw_cliente_completo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_cliente_completo WITH (security_invoker='true') AS
 SELECT cust.id AS customer_id,
    cust.company_id,
    c.nome_crm AS empresa,
    c.razao_social,
    c.nome_fantasia,
    c.cnpj,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS telefone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    addr.cidade,
    addr.estado,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.vendedor_id,
    cust.vendedor_nome,
    cust.sdr_id,
    cust.sdr_nome,
    cust.data_ativacao,
    cust.ativado_por,
    cust.data_inativacao,
    cust.inativado_por_nome,
    cust.motivo_inativacao,
    cust.data_primeira_compra,
    cust.data_ultima_compra,
    cust.total_pedidos,
    cust.valor_total_compras,
    cust.ticket_medio,
    cust.data_entrada_carteira,
    cust.primeiro_ativador_nome,
    cust.data_primeira_ativacao,
        CASE
            WHEN (cust.cliente_ativado = false) THEN 'INATIVO'::text
            WHEN (cust.ja_comprou = false) THEN 'PROSPECT'::text
            ELSE 'ATIVO'::text
        END AS status_cliente,
        CASE
            WHEN (cust.data_ultima_compra IS NOT NULL) THEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)))::integer
            ELSE NULL::integer
        END AS dias_sem_compra,
    cust.created_at,
    cust.updated_at
   FROM ((public.customers cust
     JOIN public.companies c ON ((c.id = cust.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((c.deleted_at IS NULL) AND (cust.deleted_at IS NULL));

--
-- Name: vw_clientes_prioridade; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_clientes_prioridade WITH (security_invoker='true') AS
 SELECT cust.id AS customer_id,
    cust.company_id,
    c.nome_crm AS empresa,
    c.cnpj,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    addr.cidade,
    addr.estado,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.vendedor_id,
    cust.vendedor_nome,
    cust.data_ultima_compra,
    cust.valor_total_compras,
    cust.total_pedidos,
    (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)))::integer AS dias_sem_compra,
        CASE
            WHEN (cust.data_ultima_compra IS NULL) THEN 0
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (180)::numeric) THEN 1
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (120)::numeric) THEN 2
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (90)::numeric) THEN 3
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (60)::numeric) THEN 4
            ELSE 5
        END AS nivel_prioridade,
        CASE
            WHEN (cust.data_ultima_compra IS NULL) THEN 'Sem compras'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (180)::numeric) THEN 'PARA INATIVAR'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (120)::numeric) THEN 'RISCO ALTO'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (90)::numeric) THEN 'RISCO MEDIO'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (60)::numeric) THEN 'ATENCAO'::text
            ELSE 'OK'::text
        END AS status_prioridade,
        CASE
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (180)::numeric) THEN 'Ligar URGENTE ou inativar'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (120)::numeric) THEN 'Ligar para reativacao'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (90)::numeric) THEN 'Enviar proposta / followup'::text
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (60)::numeric) THEN 'Agendar contato'::text
            ELSE 'Manter relacionamento'::text
        END AS acao_sugerida
   FROM ((public.customers cust
     JOIN public.companies c ON ((c.id = cust.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((c.deleted_at IS NULL) AND (cust.deleted_at IS NULL) AND (cust.cliente_ativado = true) AND (cust.ja_comprou = true))
  ORDER BY
        CASE
            WHEN (cust.data_ultima_compra IS NULL) THEN 0
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (180)::numeric) THEN 1
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (120)::numeric) THEN 2
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (90)::numeric) THEN 3
            WHEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)) >= (60)::numeric) THEN 4
            ELSE 5
        END, ((EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)))::integer) DESC;

--
-- Name: vw_closing_score_alerts; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_closing_score_alerts WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    rsh.score AS closing_score,
    rsh.previous_score,
    (rsh.score - COALESCE(rsh.previous_score, 0)) AS score_change,
    rsh.measured_at,
        CASE
            WHEN (rsh.score >= 80) THEN 'HOT 🔥'::text
            WHEN (rsh.score >= 60) THEN 'WARM 🌡️'::text
            WHEN (rsh.score >= 40) THEN 'COOL 💨'::text
            ELSE 'COLD ❄️'::text
        END AS temperature,
        CASE
            WHEN (rsh.score >= 80) THEN 'AÇÃO IMEDIATA: Cliente pronto para fechar!'::text
            WHEN ((rsh.score >= 60) AND ((rsh.score - COALESCE(rsh.previous_score, 0)) > 10)) THEN 'ATENÇÃO: Score subindo'::text
            WHEN ((rsh.score < 40) AND (COALESCE(rsh.previous_score, 0) >= 40)) THEN 'ALERTA: Score caindo'::text
            WHEN (rsh.score >= 60) THEN 'ACOMPANHAR: Manter relacionamento'::text
            ELSE 'NUTRIR: Precisa engajamento'::text
        END AS action_alert,
    (EXTRACT(day FROM (now() - ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)))))::integer AS days_since_last_contact,
        CASE
            WHEN (rsh.score >= 80) THEN 1
            WHEN ((rsh.score >= 60) AND ((rsh.score - COALESCE(rsh.previous_score, 0)) > 10)) THEN 2
            WHEN ((rsh.score < 40) AND (COALESCE(rsh.previous_score, 0) >= 40)) THEN 2
            WHEN (rsh.score >= 60) THEN 3
            ELSE 4
        END AS priority
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN LATERAL ( SELECT relationship_score_history.score,
            relationship_score_history.previous_score,
            relationship_score_history.measured_at
           FROM public.relationship_score_history
          WHERE (relationship_score_history.contact_id = c.id)
          ORDER BY relationship_score_history.measured_at DESC
         LIMIT 1) rsh ON (true))
  WHERE (rsh.score IS NOT NULL)
  ORDER BY
        CASE
            WHEN (rsh.score >= 80) THEN 1
            WHEN ((rsh.score >= 60) AND ((rsh.score - COALESCE(rsh.previous_score, 0)) > 10)) THEN 2
            WHEN ((rsh.score < 40) AND (COALESCE(rsh.previous_score, 0) >= 40)) THEN 2
            WHEN (rsh.score >= 60) THEN 3
            ELSE 4
        END, rsh.score DESC;

--
-- Name: vw_closing_score_ranking; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_closing_score_ranking WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social, co.nome_fantasia) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    rsh.score AS closing_score,
    rsh.measured_at AS score_date,
    rank() OVER (ORDER BY rsh.score DESC NULLS LAST) AS ranking_geral,
    rank() OVER (PARTITION BY co.ramo_atividade ORDER BY rsh.score DESC NULLS LAST) AS ranking_segmento,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.contact_id = c.id) AND (i.created_at > (now() - '30 days'::interval)))) AS interactions_30d,
    ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)) AS last_interaction,
    da.primary_profile AS disc_type,
    vak.visual_score,
    vak.auditory_score,
    vak.kinesthetic_score
   FROM ((((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN LATERAL ( SELECT relationship_score_history.score,
            relationship_score_history.measured_at
           FROM public.relationship_score_history
          WHERE (relationship_score_history.contact_id = c.id)
          ORDER BY relationship_score_history.measured_at DESC
         LIMIT 1) rsh ON (true))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND ((da.is_current = true) OR (da.is_current IS NULL)))))
     LEFT JOIN public.vak_profiles vak ON ((c.id = vak.contact_id)))
  WHERE (rsh.score IS NOT NULL)
  ORDER BY rsh.score DESC;

--
-- Name: vw_companies_completo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_companies_completo WITH (security_invoker='true') AS
 SELECT c.id,
    c.nome_crm AS title,
    c.razao_social,
    c.nome_fantasia,
    c.cnpj,
    c.status,
    c.tipo_cooperativa,
    c.is_customer,
    c.is_supplier,
    c.is_carrier,
    ge.nome AS grupo_economico,
    ge.tipo AS tipo_grupo,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS telefone_principal,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email_principal,
    addr.cidade,
    addr.estado,
    addr.cep,
    (( SELECT count(*) AS count
           FROM public.contacts ct
          WHERE ((ct.company_id = c.id) AND (ct.deleted_at IS NULL))))::integer AS total_contacts,
    (( SELECT count(*) AS count
           FROM public.company_phones cp
          WHERE (cp.company_id = c.id)))::integer AS total_phones,
    (( SELECT count(*) AS count
           FROM public.company_emails ce
          WHERE (ce.company_id = c.id)))::integer AS total_emails,
    c.created_at,
    c.updated_at
   FROM ((public.companies c
     LEFT JOIN public.grupos_economicos ge ON ((ge.id = c.grupo_economico_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado,
            ca.cep
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE (c.deleted_at IS NULL);

--
-- Name: vw_companies_contato; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_companies_contato WITH (security_invoker='true') AS
 SELECT co.id,
    co.nome_crm AS title,
    co.razao_social,
    co.cnpj,
    cp_primary.numero AS phone,
    cp_primary.numero_normalizado AS phone_normalizado,
    cp_primary.is_whatsapp AS phone_is_whatsapp,
    cp_secondary.numero AS phone_secondary,
    cp_whatsapp.numero AS whatsapp,
    ce_primary.email,
    ce_primary.email_normalizado,
    ( SELECT count(*) AS count
           FROM public.company_phones cpx
          WHERE (cpx.company_id = co.id)) AS total_telefones,
    ( SELECT count(*) AS count
           FROM public.company_emails cex
          WHERE (cex.company_id = co.id)) AS total_emails
   FROM ((((public.companies co
     LEFT JOIN LATERAL ( SELECT cp.numero,
            cp.numero_normalizado,
            cp.is_whatsapp
           FROM public.company_phones cp
          WHERE ((cp.company_id = co.id) AND (cp.is_primary = true))
          ORDER BY cp.updated_at DESC
         LIMIT 1) cp_primary ON (true))
     LEFT JOIN LATERAL ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = co.id) AND (cp.is_primary = false))
          ORDER BY cp.is_whatsapp DESC, cp.created_at DESC
         LIMIT 1) cp_secondary ON (true))
     LEFT JOIN LATERAL ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = co.id) AND (cp.is_whatsapp = true))
          ORDER BY cp.is_primary DESC
         LIMIT 1) cp_whatsapp ON (true))
     LEFT JOIN LATERAL ( SELECT ce.email,
            ce.email_normalizado
           FROM public.company_emails ce
          WHERE ((ce.company_id = co.id) AND (ce.is_primary = true))
          ORDER BY ce.created_at DESC
         LIMIT 1) ce_primary ON (true));

--
-- Name: vw_companies_cores; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_companies_cores WITH (security_invoker='true') AS
 SELECT id,
    nome_crm AS title,
    cnpj,
    logo_url,
    cores_marca,
    status,
    is_customer,
    is_supplier,
    is_carrier
   FROM public.companies c
  WHERE ((cores_marca IS NOT NULL) AND (array_length(cores_marca, 1) > 0) AND (deleted_at IS NULL));

--
-- Name: vw_companies_duplicatas; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_companies_duplicatas WITH (security_invoker='true') AS
 SELECT c.id,
    c.razao_social,
    c.nome_crm AS title,
    c.cnpj,
    c.is_customer,
    c.is_supplier,
    c.is_carrier,
    c.grupo_economico_id,
    c.created_at,
    ( SELECT count(*) AS count
           FROM public.contacts ct
          WHERE ((ct.company_id = c.id) AND (ct.deleted_at IS NULL))) AS total_contacts,
    ( SELECT count(*) AS count
           FROM public.company_phones cp
          WHERE (cp.company_id = c.id)) AS total_phones,
    ( SELECT count(*) AS count
           FROM public.company_emails ce
          WHERE (ce.company_id = c.id)) AS total_emails,
    dup.qtd AS duplicatas_count,
        CASE
            WHEN (c.created_at = ( SELECT min(c2.created_at) AS min
               FROM public.companies c2
              WHERE (upper(TRIM(BOTH FROM c2.razao_social)) = upper(TRIM(BOTH FROM c.razao_social))))) THEN true
            ELSE false
        END AS is_master
   FROM (public.companies c
     JOIN ( SELECT upper(TRIM(BOTH FROM companies.razao_social)) AS rs,
            count(*) AS qtd
           FROM public.companies
          WHERE ((companies.razao_social IS NOT NULL) AND (companies.razao_social <> ''::text))
          GROUP BY (upper(TRIM(BOTH FROM companies.razao_social)))
         HAVING (count(*) > 1)) dup ON ((upper(TRIM(BOTH FROM c.razao_social)) = dup.rs)))
  ORDER BY dup.qtd DESC, c.razao_social, c.created_at;

--
-- Name: vw_companies_stats; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_companies_stats WITH (security_invoker='true') AS
 SELECT c.id,
    c.nome_crm AS title,
    c.razao_social,
    c.nome_fantasia,
    c.cnpj,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    ( SELECT ce.email_normalizado
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email_normalized,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    c.status,
    c.is_customer,
    c.is_supplier,
    c.is_carrier,
    c.created_at,
    c.grupo_economico_id,
    ge.nome AS grupo_economico_nome,
    ge.tipo AS grupo_economico_tipo,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.valor_total_compras,
    cust.ticket_medio,
    cust.data_primeira_compra,
    cust.data_ultima_compra,
    cust.total_pedidos,
    cust.vendedor_id,
    cust.vendedor_nome,
    (( SELECT count(*) AS count
           FROM public.contacts ct
          WHERE ((ct.company_id = c.id) AND (ct.deleted_at IS NULL))))::integer AS total_contatos,
    (( SELECT count(*) AS count
           FROM public.interactions i
          WHERE (i.company_id = c.id)))::integer AS total_interacoes,
    ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.company_id = c.id)) AS ultima_interacao
   FROM ((public.companies c
     LEFT JOIN public.grupos_economicos ge ON ((ge.id = c.grupo_economico_id)))
     LEFT JOIN public.customers cust ON (((cust.company_id = c.id) AND (cust.deleted_at IS NULL))))
  WHERE (c.deleted_at IS NULL);

--
-- Name: vw_company_addresses; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_company_addresses WITH (security_invoker='true') AS
 SELECT ca.id AS address_id,
    ca.company_id,
    c.nome_crm AS empresa_nome,
    c.razao_social,
    ca.tipo,
    ca.is_primary,
    ca.cep,
    ca.logradouro,
    ca.numero,
    ca.complemento,
    ca.bairro,
    ca.cidade,
    ca.estado,
    ca.pais,
    ca.latitude,
    ca.longitude,
    ca.ponto_referencia,
    ca.instrucoes_entrega,
    concat_ws(', '::text, NULLIF(concat_ws(' '::text, ca.logradouro, ca.numero), ''::text), ca.complemento, ca.bairro, concat_ws(' - '::text, ca.cidade, ca.estado), ca.cep) AS endereco_formatado,
    ca.created_at,
    ca.updated_at
   FROM (public.company_addresses ca
     JOIN public.companies c ON ((c.id = ca.company_id)))
  WHERE (c.deleted_at IS NULL)
  ORDER BY ca.company_id, ca.is_primary DESC, ca.tipo;

--
-- Name: vw_contacts_completo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_contacts_completo WITH (security_invoker='true') AS
 SELECT c.id,
    c.full_name,
    c.first_name,
    c.last_name,
    c.nome_tratamento,
    c.assinatura_contato,
    c.apelido,
    c.cargo,
    c.sexo,
    c.relationship_stage,
    c.is_duplicate,
    c.company_id,
    co.nome_crm AS company_title,
    co.razao_social AS company_razao,
    co.tipo_cooperativa,
    g.nome AS grupo_economico,
    ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS telefone_principal,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email_principal,
    ( SELECT count(*) AS count
           FROM public.contact_phones cp
          WHERE (cp.contact_id = c.id)) AS total_phones,
    ( SELECT count(*) AS count
           FROM public.contact_emails ce
          WHERE (ce.contact_id = c.id)) AS total_emails,
    c.created_at,
    c.updated_at
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((co.id = c.company_id)))
     LEFT JOIN public.grupos_economicos g ON ((g.id = co.grupo_economico_id)))
  WHERE (c.deleted_at IS NULL);

--
-- Name: vw_contacts_contato; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_contacts_contato WITH (security_invoker='true') AS
 SELECT ct.id,
    ct.full_name,
    ct.nome_tratamento,
    ct.apelido,
    ct.company_id,
    cp_primary.numero_normalizado AS phone,
    cp_primary.numero_normalizado AS phone_normalizado,
    cp_whatsapp.numero_normalizado AS whatsapp,
    ce_primary.email,
    ce_primary.email_normalizado,
    ( SELECT count(*) AS count
           FROM public.contact_phones cpx
          WHERE (cpx.contact_id = ct.id)) AS total_telefones,
    ( SELECT count(*) AS count
           FROM public.contact_emails cex
          WHERE (cex.contact_id = ct.id)) AS total_emails
   FROM (((public.contacts ct
     LEFT JOIN LATERAL ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_primary = true))
          ORDER BY cp.updated_at DESC
         LIMIT 1) cp_primary ON (true))
     LEFT JOIN LATERAL ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_whatsapp = true))
          ORDER BY cp.is_primary DESC
         LIMIT 1) cp_whatsapp ON (true))
     LEFT JOIN LATERAL ( SELECT ce.email,
            ce.email_normalizado
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
          ORDER BY ce.created_at DESC
         LIMIT 1) ce_primary ON (true))
  WHERE (ct.deleted_at IS NULL);

--
-- Name: vw_contacts_full; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_contacts_full WITH (security_invoker='true') AS
 SELECT ct.id,
    ct.full_name,
    ct.first_name,
    ct.last_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    ( SELECT ce.email_normalizado
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
         LIMIT 1) AS email_normalized,
    ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ct.cargo,
    ct.is_duplicate,
    ct.created_at,
    ct.updated_at,
    ct.company_id,
    c.nome_crm AS empresa_nome,
    c.razao_social AS empresa_razao_social,
    c.nome_fantasia AS empresa_nome_fantasia,
    c.cnpj AS empresa_cnpj,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS empresa_phone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS empresa_email,
    c.status AS empresa_status,
    c.is_customer AS empresa_is_cliente,
    c.grupo_economico_id,
    ge.nome AS grupo_economico_nome,
        CASE
            WHEN (ct.deleted_at IS NULL) THEN true
            ELSE false
        END AS is_active
   FROM ((public.contacts ct
     LEFT JOIN public.companies c ON ((c.id = ct.company_id)))
     LEFT JOIN public.grupos_economicos ge ON ((ge.id = c.grupo_economico_id)))
  WHERE (ct.deleted_at IS NULL);

--
-- Name: vw_cooperativas_estrutura; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_cooperativas_estrutura WITH (security_invoker='true') AS
 WITH centrais AS (
         SELECT co.id,
            co.nome_crm AS title,
            ge.nome AS grupo,
            co.grupo_economico_id
           FROM (public.companies co
             LEFT JOIN public.grupos_economicos ge ON ((co.grupo_economico_id = ge.id)))
          WHERE (co.tipo_cooperativa = 'CENTRAL'::text)
        ), singulares AS (
         SELECT co.id,
            co.nome_crm AS title,
            co.central_id,
            ce.nome_crm AS central_nome
           FROM (public.companies co
             LEFT JOIN public.companies ce ON ((co.central_id = ce.id)))
          WHERE (co.tipo_cooperativa = 'SINGULAR'::text)
        ), pacs AS (
         SELECT co.id,
            co.nome_crm AS title,
            co.singular_id,
            si.nome_crm AS singular_nome,
            co.central_id,
            ce.nome_crm AS central_nome
           FROM ((public.companies co
             LEFT JOIN public.companies si ON ((co.singular_id = si.id)))
             LEFT JOIN public.companies ce ON ((co.central_id = ce.id)))
          WHERE (co.tipo_cooperativa = 'PAC'::text)
        )
 SELECT 'CENTRAL'::text AS nivel,
    c.grupo AS grupo_economico,
    c.title AS central,
    NULL::text AS singular,
    NULL::text AS pac,
    c.id AS company_id
   FROM centrais c
UNION ALL
 SELECT 'SINGULAR'::text AS nivel,
    ge.nome AS grupo_economico,
    s.central_nome AS central,
    s.title AS singular,
    NULL::text AS pac,
    s.id AS company_id
   FROM ((singulares s
     LEFT JOIN public.companies co ON ((s.id = co.id)))
     LEFT JOIN public.grupos_economicos ge ON ((co.grupo_economico_id = ge.id)))
UNION ALL
 SELECT 'PAC'::text AS nivel,
    ge.nome AS grupo_economico,
    p.central_nome AS central,
    p.singular_nome AS singular,
    p.title AS pac,
    p.id AS company_id
   FROM ((pacs p
     LEFT JOIN public.companies co ON ((p.id = co.id)))
     LEFT JOIN public.grupos_economicos ge ON ((co.grupo_economico_id = ge.id)))
  ORDER BY 2, 3, 4, 5;

--
-- Name: vw_customers; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_customers WITH (security_invoker='true') AS
 SELECT c.id,
    c.bitrix_company_id,
    c.nome_crm AS title,
    c.cnpj,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.company_emails ce
          WHERE ((ce.company_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    addr.cidade,
    addr.estado,
    c.status,
    cust.grupo_clientes,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.vendedor_id,
    cust.vendedor_nome,
    c.created_at
   FROM ((public.companies c
     JOIN public.customers cust ON (((cust.company_id = c.id) AND (cust.deleted_at IS NULL))))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((c.deleted_at IS NULL) AND (c.is_customer = true));

--
-- Name: vw_customers_ativos; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_customers_ativos WITH (security_invoker='true') AS
 SELECT cu.id,
    cu.company_id,
    cu.ramo_atividade,
    cu.grupo_clientes,
    cu.tipo_cooperativa,
    cu.perfil_preco,
    cu.perfil_qualidade,
    cu.perfil_prazo,
    cu.poder_compra,
    cu.cliente_ativado,
    cu.ja_comprou,
    cu.vendedor_id,
    cu.data_entrada_carteira,
    cu.observacoes,
    cu.sobre,
    cu.spa_data,
    cu.created_at,
    cu.updated_at,
    cu.data_primeira_compra,
    cu.data_ultima_compra,
    cu.total_pedidos,
    cu.valor_total_compras,
    cu.sdr_id,
    cu.data_atribuicao_sdr,
    cu.vendedor_nome,
    cu.sdr_nome,
    cu.data_ativacao,
    cu.ativado_por,
    cu.primeiro_ativador_id,
    cu.primeiro_ativador_nome,
    cu.data_primeira_ativacao,
    cu.data_inativacao,
    cu.inativado_por_id,
    cu.inativado_por_nome,
    cu.motivo_inativacao,
    cu.ticket_medio,
    cu.deleted_at,
    co.razao_social,
    co.nome_crm AS company_title,
    co.cnpj,
    co.status AS company_status,
    co.tipo_cooperativa AS company_tipo_cooperativa,
    co.grupo_economico_id
   FROM (public.customers cu
     JOIN public.companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.deleted_at IS NULL) AND ((cu.cliente_ativado = true) OR (cu.ja_comprou = true) OR (cu.vendedor_id IS NOT NULL) OR (cu.total_pedidos > 0) OR (cu.valor_total_compras > (0)::numeric)));

--
-- Name: vw_customers_completo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_customers_completo WITH (security_invoker='true') AS
 SELECT cust.id,
    cust.company_id,
    cust.ramo_atividade,
    cust.grupo_clientes,
    cust.tipo_cooperativa,
    cust.perfil_preco,
    cust.perfil_qualidade,
    cust.perfil_prazo,
    cust.poder_compra,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.vendedor_id,
    cust.data_entrada_carteira,
    cust.observacoes,
    cust.sobre,
    cust.spa_data,
    cust.created_at,
    cust.updated_at,
    cust.data_primeira_compra,
    cust.data_ultima_compra,
    cust.total_pedidos,
    cust.valor_total_compras,
    cust.sdr_id,
    cust.data_atribuicao_sdr,
    cust.vendedor_nome,
    cust.sdr_nome,
    cust.data_ativacao,
    cust.ativado_por,
    cust.primeiro_ativador_id,
    cust.primeiro_ativador_nome,
    cust.data_primeira_ativacao,
    cust.data_inativacao,
    cust.inativado_por_id,
    cust.inativado_por_nome,
    cust.motivo_inativacao,
    cust.ticket_medio,
    cust.deleted_at,
    uv.name AS vendedor_nome_calculado,
    uv.email AS vendedor_email,
    us.name AS sdr_nome_calculado,
    us.email AS sdr_email,
    ui.name AS inativador_nome_calculado,
    upa.name AS primeiro_ativador_nome_calculado,
    c.nome_crm AS empresa_nome,
    c.cnpj AS empresa_cnpj,
    ( SELECT cp.numero
           FROM public.company_phones cp
          WHERE ((cp.company_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS empresa_phone
   FROM (((((public.customers cust
     JOIN public.companies c ON ((c.id = cust.company_id)))
     LEFT JOIN public.users uv ON ((uv.id = cust.vendedor_id)))
     LEFT JOIN public.users us ON ((us.id = cust.sdr_id)))
     LEFT JOIN public.users ui ON ((ui.id = cust.inativado_por_id)))
     LEFT JOIN public.users upa ON ((upa.id = cust.primeiro_ativador_id)))
  WHERE ((c.deleted_at IS NULL) AND (cust.deleted_at IS NULL));

--
-- Name: vw_dashboard_sdr; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_dashboard_sdr WITH (security_invoker='true') AS
 SELECT sdr.id AS sdr_id,
    sdr.name AS sdr_nome,
    ( SELECT count(*) AS count
           FROM public.sdr_closer_assignments a
          WHERE ((a.sdr_id = sdr.id) AND (a.data_fim IS NULL))) AS qtd_closers,
    count(cu.id) AS total_prospectando,
    sum(
        CASE
            WHEN cu.ja_comprou THEN 1
            ELSE 0
        END) AS ex_clientes,
    sum(
        CASE
            WHEN (NOT cu.ja_comprou) THEN 1
            ELSE 0
        END) AS prospects,
    ( SELECT count(*) AS count
           FROM public.customer_sdr_history h
          WHERE ((h.sdr_id = sdr.id) AND (h.resultado = 'QUALIFICADO'::text) AND (h.data_passagem_closer >= date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone)))) AS qualificados_mes,
    ( SELECT count(*) AS count
           FROM public.customer_sdr_history h
          WHERE ((h.sdr_id = sdr.id) AND (h.resultado = 'REATIVADO'::text) AND (h.data_fim >= date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone)))) AS reativados_mes
   FROM (public.users sdr
     LEFT JOIN public.customers cu ON (((cu.sdr_id = sdr.id) AND (cu.cliente_ativado = false))))
  WHERE (sdr.is_sdr = true)
  GROUP BY sdr.id, sdr.name
  ORDER BY (count(cu.id)) DESC;

--
-- Name: vw_dashboard_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_dashboard_vendedor WITH (security_invoker='true') AS
 SELECT cu.vendedor_id,
    u.name AS vendedor_nome,
    count(*) AS total_clientes,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS ativos,
    sum(
        CASE
            WHEN ((NOT cu.cliente_ativado) AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS ex_clientes,
    sum(
        CASE
            WHEN (NOT cu.ja_comprou) THEN 1
            ELSE 0
        END) AS prospects,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) > 120)) THEN 1
            ELSE 0
        END) AS em_risco,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) > 165)) THEN 1
            ELSE 0
        END) AS criticos,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) > 180)) THEN 1
            ELSE 0
        END) AS para_inativar,
    sum(cu.valor_total_compras) AS valor_total_carteira
   FROM (public.customers cu
     JOIN public.users u ON ((cu.vendedor_id = u.id)))
  WHERE (cu.vendedor_id IS NOT NULL)
  GROUP BY cu.vendedor_id, u.name
  ORDER BY (count(*)) DESC;

--
-- Name: vw_dashboard_vendedor_v2; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_dashboard_vendedor_v2 WITH (security_invoker='true') AS
 WITH metricas_base AS (
         SELECT cu.vendedor_id,
            u.name AS vendedor_nome,
            count(*) AS total_clientes,
            count(*) FILTER (WHERE (cu.cliente_ativado = true)) AS ativos,
            count(*) FILTER (WHERE ((cu.cliente_ativado = false) AND (cu.ja_comprou = true))) AS ex_clientes,
            count(*) FILTER (WHERE ((cu.cliente_ativado = false) AND (cu.ja_comprou = false))) AS prospects,
            COALESCE(sum(cu.valor_total_compras), (0)::numeric) AS valor_total_carteira,
            COALESCE(sum(cu.total_pedidos), (0)::bigint) AS total_pedidos_carteira,
            COALESCE(avg(cu.valor_total_compras) FILTER (WHERE (cu.ja_comprou = true)), (0)::numeric) AS ticket_medio_cliente,
            count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND (((CURRENT_DATE - cu.data_ultima_compra) >= 150) AND ((CURRENT_DATE - cu.data_ultima_compra) <= 164)))) AS em_risco,
            count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND (((CURRENT_DATE - cu.data_ultima_compra) >= 165) AND ((CURRENT_DATE - cu.data_ultima_compra) <= 179)))) AS criticos,
            count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) >= 180))) AS para_inativar,
            count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_entrada_carteira >= (CURRENT_DATE - '30 days'::interval)))) AS novos_30_dias,
            count(*) FILTER (WHERE (cu.data_ultima_compra >= (CURRENT_DATE - '30 days'::interval))) AS compraram_30_dias
           FROM (public.customers cu
             LEFT JOIN public.users u ON ((cu.vendedor_id = u.id)))
          WHERE (cu.vendedor_id IS NOT NULL)
          GROUP BY cu.vendedor_id, u.name
        )
 SELECT vendedor_id,
    vendedor_nome,
    total_clientes,
    ativos,
    ex_clientes,
    prospects,
        CASE
            WHEN (total_clientes > 0) THEN round((((ativos)::numeric / (total_clientes)::numeric) * (100)::numeric), 1)
            ELSE (0)::numeric
        END AS pct_ativos,
    valor_total_carteira,
    total_pedidos_carteira,
    round(ticket_medio_cliente, 2) AS ticket_medio_cliente,
    em_risco,
    criticos,
    para_inativar,
    ((em_risco + criticos) + para_inativar) AS total_alertas,
    novos_30_dias,
    compraram_30_dias
   FROM metricas_base
  ORDER BY valor_total_carteira DESC;

--
-- Name: vw_deal_velocity_benchmark; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_deal_velocity_benchmark WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    dv.avg_days_to_close,
    dv.current_deal_age,
    dv.velocity_rating,
    dv.bottleneck_stage,
    dv.vs_team_avg,
    dv.vs_segment_avg,
    dv.stage_velocity,
    dv.recommended_actions,
        CASE dv.velocity_rating
            WHEN 'fast'::text THEN '🚀 Rápido'::text
            WHEN 'normal'::text THEN '⏱️ Normal'::text
            WHEN 'slow'::text THEN '🐢 Lento'::text
            WHEN 'stalled'::text THEN '⛔ Parado'::text
            ELSE '❓ Não avaliado'::text
        END AS velocity_status,
        CASE dv.velocity_rating
            WHEN 'stalled'::text THEN 'URGENTE: Deal parado - verificar objeções'::text
            WHEN 'slow'::text THEN 'ATENÇÃO: Acelerar com oferta especial'::text
            WHEN 'normal'::text THEN 'Manter acompanhamento regular'::text
            ELSE 'Continuar - deal fluindo bem'::text
        END AS action_recommendation
   FROM ((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.deal_velocity_analysis dv ON ((c.id = dv.contact_id)))
  WHERE (dv.id IS NOT NULL)
  ORDER BY dv.current_deal_age DESC NULLS LAST;

--
-- Name: vw_deals_full; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_deals_full WITH (security_invoker='true') AS
 SELECT d.id,
    d.codigo,
    d.titulo,
    d.pipeline_id,
    d.stage_id,
    d.status,
    d.company_id,
    d.contact_id,
    d.lead_id,
    d.source_id,
    d.valor,
    d.valor_mensal_recorrente,
    d.desconto_percentual,
    d.desconto_valor,
    d.valor_final,
    d.probabilidade,
    d.valor_ponderado,
    d.data_previsao_fechamento,
    d.data_fechamento,
    d.owner_id,
    d.created_by_id,
    d.loss_reason_id,
    d.loss_reason_detalhe,
    d.concorrente_vencedor,
    d.sla_expira_em,
    d.sla_status,
    d.prioridade,
    d.descricao,
    d.proximos_passos,
    d.observacoes,
    d.tags_array,
    d.dados_extras,
    d.dias_no_pipeline,
    d.dias_no_estagio_atual,
    d.created_at,
    d.updated_at,
    d.deleted_at,
    p.nome AS pipeline_nome,
    ps.nome AS stage_nome,
    ps.cor AS stage_cor,
    ls.nome AS source_nome,
    lr.nome AS loss_reason_nome,
    c.nome_crm AS company_nome,
    c.cnpj AS company_cnpj,
    ct.full_name AS contact_nome
   FROM ((((((_dormant.deals d
     LEFT JOIN public.pipelines p ON ((d.pipeline_id = p.id)))
     LEFT JOIN public.pipeline_stages ps ON ((d.stage_id = ps.id)))
     LEFT JOIN public.lead_sources ls ON ((d.source_id = ls.id)))
     LEFT JOIN public.loss_reasons lr ON ((d.loss_reason_id = lr.id)))
     LEFT JOIN public.companies c ON ((d.company_id = c.id)))
     LEFT JOIN public.contacts ct ON ((d.contact_id = ct.id)))
  WHERE (d.deleted_at IS NULL);

--
-- Name: vw_disc_compatibility; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_disc_compatibility WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS contact_email,
    da.primary_profile AS contact_disc,
    da.d_score AS contact_d,
    da.i_score AS contact_i,
    da.s_score AS contact_s,
    da.c_score AS contact_c,
    p.id AS user_id,
    p.full_name AS user_name,
    udp.primary_profile AS user_disc,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN NULL::integer
            WHEN (da.primary_profile = udp.primary_profile) THEN 90
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'I'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'D'::text))) THEN 75
            WHEN (((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'S'::text))) THEN 75
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'D'::text))) THEN 60
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'I'::text))) THEN 60
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 40
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 40
            ELSE 50
        END AS compatibility_score,
        CASE
            WHEN (da.primary_profile IS NULL) THEN 'Perfil DISC não definido'::text
            WHEN (da.primary_profile = 'D'::text) THEN 'Seja direto, objetivo e focado em resultados'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Seja entusiasmado, crie conexão pessoal'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Seja calmo, paciente, construa confiança'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Seja preciso, detalhado, use dados'::text
            ELSE 'Adapte-se ao perfil do cliente'::text
        END AS communication_tips,
        CASE
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 'Ritmo: D é rápido, S é lento'::text
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 'Foco: I é social, C é técnico'::text
            ELSE NULL::text
        END AS potential_conflicts,
        CASE
            WHEN (da.primary_profile = 'D'::text) THEN 'Vá direto ao ponto, mostre ROI, dê opções'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Crie rapport, use histórias, mostre reconhecimento'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Construa confiança, dê garantias, não pressione'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Forneça dados, documentação, dê tempo para análise'::text
            ELSE 'Adapte-se ao perfil identificado'::text
        END AS recommended_approach,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN 'INDEFINIDO - Perfil incompleto'::text
            WHEN (da.primary_profile = udp.primary_profile) THEN 'ALTA - Mesmo perfil'::text
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'I'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'D'::text))) THEN 'MÉDIA-ALTA - Extrovertidos'::text
            WHEN (((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'S'::text))) THEN 'MÉDIA-ALTA - Introvertidos'::text
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text))) THEN 'BAIXA - Opostos (ritmo)'::text
            WHEN (((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN 'BAIXA - Opostos (foco)'::text
            ELSE 'MÉDIA - Requer adaptação'::text
        END AS compatibility_level,
        CASE
            WHEN ((da.primary_profile IS NULL) OR (udp.primary_profile IS NULL)) THEN false
            WHEN (((da.primary_profile = 'D'::text) AND (udp.primary_profile = 'S'::text)) OR ((da.primary_profile = 'S'::text) AND (udp.primary_profile = 'D'::text)) OR ((da.primary_profile = 'I'::text) AND (udp.primary_profile = 'C'::text)) OR ((da.primary_profile = 'C'::text) AND (udp.primary_profile = 'I'::text))) THEN true
            ELSE false
        END AS needs_adaptation_alert
   FROM ((((public.contacts c
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND ((da.is_current = true) OR (da.is_current IS NULL)))))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.user_disc_profile udp ON ((p.id = udp.user_id)));

--
-- Name: vw_emotional_trend_by_contact; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_emotional_trend_by_contact WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ets.trend_direction,
    ets.trend_strength,
    ets.dominant_emotion,
    ets.avg_sentiment_score,
    ets.emotion_distribution,
    ets.positive_interactions,
    ets.neutral_interactions,
    ets.negative_interactions,
    ets.total_interactions,
    ets.period_start,
    ets.period_end,
    ets.patterns_identified,
    ets.triggers_positive,
    ets.triggers_negative,
        CASE ets.trend_direction
            WHEN 'improving'::text THEN '📈 Melhorando'::text
            WHEN 'stable'::text THEN '➡️ Estável'::text
            WHEN 'declining'::text THEN '📉 Declinando'::text
            ELSE '❓ Sem dados'::text
        END AS trend_status,
        CASE
            WHEN (((ets.trend_direction)::text = 'declining'::text) AND (ets.trend_strength > (50)::numeric)) THEN '🔴 ATENÇÃO: Declínio acentuado'::text
            WHEN (ets.avg_sentiment_score < ('-30'::integer)::numeric) THEN '🟠 ALERTA: Sentimento negativo'::text
            WHEN (ets.negative_interactions > ets.positive_interactions) THEN '🟡 CUIDADO: Mais interações negativas'::text
            ELSE '🟢 Normal'::text
        END AS alert_message,
    ets.recommended_actions
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN LATERAL ( SELECT emotional_trend_snapshots.id,
            emotional_trend_snapshots.contact_id,
            emotional_trend_snapshots.user_id,
            emotional_trend_snapshots.period_start,
            emotional_trend_snapshots.period_end,
            emotional_trend_snapshots.period_type,
            emotional_trend_snapshots.avg_sentiment_score,
            emotional_trend_snapshots.sentiment_variance,
            emotional_trend_snapshots.dominant_emotion,
            emotional_trend_snapshots.emotion_distribution,
            emotional_trend_snapshots.trend_direction,
            emotional_trend_snapshots.trend_strength,
            emotional_trend_snapshots.total_interactions,
            emotional_trend_snapshots.positive_interactions,
            emotional_trend_snapshots.neutral_interactions,
            emotional_trend_snapshots.negative_interactions,
            emotional_trend_snapshots.patterns_identified,
            emotional_trend_snapshots.triggers_positive,
            emotional_trend_snapshots.triggers_negative,
            emotional_trend_snapshots.recommended_actions,
            emotional_trend_snapshots.created_at
           FROM public.emotional_trend_snapshots
          WHERE (emotional_trend_snapshots.contact_id = c.id)
          ORDER BY emotional_trend_snapshots.period_end DESC
         LIMIT 1) ets ON (true))
  WHERE (ets.id IS NOT NULL)
  ORDER BY
        CASE ets.trend_direction
            WHEN 'declining'::text THEN 1
            WHEN 'stable'::text THEN 2
            ELSE 3
        END;

--
-- Name: vw_empresa_historico_completo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_empresa_historico_completo WITH (security_invoker='true') AS
 SELECT c.id AS company_id,
    cust.id AS customer_id,
    c.bitrix_company_id,
    c.nome_crm AS empresa,
    c.cnpj,
    c.created_at AS data_cadastro_sistema,
    c.bitrix_created_at AS data_cadastro_bitrix,
    c.created_by_id AS cadastrado_por,
    c.status AS status_empresa,
    cust.cliente_ativado,
    cust.ja_comprou,
        CASE
            WHEN (cust.cliente_ativado = false) THEN 'INATIVO'::text
            WHEN (cust.ja_comprou = false) THEN 'PROSPECT'::text
            ELSE 'ATIVO'::text
        END AS classificacao,
    cust.vendedor_id,
    cust.vendedor_nome AS vendedor_carteira,
    cust.data_entrada_carteira,
    cust.data_primeira_compra,
    cust.data_ultima_compra,
    cust.total_pedidos,
    cust.valor_total_compras,
        CASE
            WHEN (cust.data_ultima_compra IS NOT NULL) THEN (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)))::integer
            ELSE NULL::integer
        END AS dias_sem_compra,
        CASE
            WHEN (cust.data_ultima_compra IS NOT NULL) THEN GREATEST(0, (180 - (EXTRACT(day FROM (now() - (cust.data_ultima_compra)::timestamp with time zone)))::integer))
            ELSE NULL::integer
        END AS dias_para_inativar,
    c.updated_at AS ultima_atualizacao
   FROM (public.companies c
     LEFT JOIN public.customers cust ON (((cust.company_id = c.id) AND (cust.deleted_at IS NULL))))
  WHERE (c.deleted_at IS NULL);

--
-- Name: vw_empresa_timeline_completa; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_empresa_timeline_completa WITH (security_invoker='true') AS
 SELECT c.id AS company_id,
    c.nome_crm AS empresa,
    c.cnpj,
    ce.evento_tipo,
    ce.data_evento,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras
   FROM ((public.companies c
     LEFT JOIN public.customers cu ON ((cu.company_id = c.id)))
     LEFT JOIN public.customer_events ce ON ((ce.customer_id = cu.id)))
  WHERE (ce.id IS NOT NULL)
  ORDER BY c.id, ce.data_evento DESC;

--
-- Name: vw_empresas_hierarquia; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_empresas_hierarquia WITH (security_invoker='true') AS
 SELECT co.id,
    co.nome_crm AS empresa,
    co.cnpj,
    ge.nome AS grupo_economico,
    ge.tipo AS tipo_grupo,
    co.is_matriz,
    matriz.nome_crm AS matriz_nome,
    co.tipo_cooperativa,
    central.nome_crm AS central_nome,
    singular.nome_crm AS singular_nome,
        CASE
            WHEN (co.tipo_cooperativa = 'CENTRAL'::text) THEN 'Central Cooperativa'::text
            WHEN (co.tipo_cooperativa = 'SINGULAR'::text) THEN 'Singular Cooperativa'::text
            WHEN (co.tipo_cooperativa = 'PAC'::text) THEN 'Posto de Atendimento'::text
            WHEN (co.is_matriz = true) THEN 'Matriz'::text
            WHEN (co.is_matriz = false) THEN 'Filial'::text
            ELSE 'Empresa Individual'::text
        END AS classificacao_hierarquia,
    co.is_customer,
    co.is_supplier,
    co.is_carrier,
    co.status
   FROM ((((public.companies co
     LEFT JOIN public.grupos_economicos ge ON ((co.grupo_economico_id = ge.id)))
     LEFT JOIN public.companies matriz ON ((co.matriz_id = matriz.id)))
     LEFT JOIN public.companies central ON ((co.central_id = central.id)))
     LEFT JOIN public.companies singular ON ((co.singular_id = singular.id)));

--
-- Name: vw_eq_dashboard; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_eq_dashboard WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    eq.eq_score,
    eq.eq_level,
    eq.communication_style,
    ets.trend_direction AS emotional_trend,
    ets.avg_sentiment_score,
    cma.recommended_timing AS closing_timing,
    cma.timing_score AS closing_readiness,
    da.primary_profile AS disc_type,
    c.relationship_score,
        CASE
            WHEN ((cma.recommended_timing)::text = 'now'::text) THEN '🎯 PRIORIDADE: Fechar agora!'::text
            WHEN ((ets.trend_direction)::text = 'declining'::text) THEN '⚠️ ATENÇÃO: Tendência negativa'::text
            WHEN ((eq.eq_level)::text = 'very_low'::text) THEN '🧠 CUIDADO: EQ baixo'::text
            WHEN ((cma.recommended_timing)::text = 'soon'::text) THEN '📞 AÇÃO: Agendar contato'::text
            ELSE '✅ MANTER: Acompanhamento regular'::text
        END AS action_summary
   FROM (((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
     LEFT JOIN LATERAL ( SELECT emotional_trend_snapshots.id,
            emotional_trend_snapshots.contact_id,
            emotional_trend_snapshots.user_id,
            emotional_trend_snapshots.period_start,
            emotional_trend_snapshots.period_end,
            emotional_trend_snapshots.period_type,
            emotional_trend_snapshots.avg_sentiment_score,
            emotional_trend_snapshots.sentiment_variance,
            emotional_trend_snapshots.dominant_emotion,
            emotional_trend_snapshots.emotion_distribution,
            emotional_trend_snapshots.trend_direction,
            emotional_trend_snapshots.trend_strength,
            emotional_trend_snapshots.total_interactions,
            emotional_trend_snapshots.positive_interactions,
            emotional_trend_snapshots.neutral_interactions,
            emotional_trend_snapshots.negative_interactions,
            emotional_trend_snapshots.patterns_identified,
            emotional_trend_snapshots.triggers_positive,
            emotional_trend_snapshots.triggers_negative,
            emotional_trend_snapshots.recommended_actions,
            emotional_trend_snapshots.created_at
           FROM public.emotional_trend_snapshots
          WHERE (emotional_trend_snapshots.contact_id = c.id)
          ORDER BY emotional_trend_snapshots.period_end DESC
         LIMIT 1) ets ON (true))
     LEFT JOIN public.closing_moment_analysis cma ON (((c.id = cma.contact_id) AND (cma.is_current = true))))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND (da.is_current = true))))
  WHERE ((eq.id IS NOT NULL) OR (ets.id IS NOT NULL) OR (cma.id IS NOT NULL));

--
-- Name: vw_eq_evolution; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_eq_evolution WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    eq.eq_score AS current_eq_score,
    eq.eq_level AS current_eq_level,
    eq.assessed_at AS last_assessment,
    eq.self_awareness_score,
    eq.self_management_score,
    eq.social_awareness_score,
    eq.relationship_management_score,
    eq.communication_style,
    eq.preferred_approach,
        CASE
            WHEN (eq.self_awareness_score >= 70) THEN '🟢'::text
            WHEN (eq.self_awareness_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS sa_status,
        CASE
            WHEN (eq.self_management_score >= 70) THEN '🟢'::text
            WHEN (eq.self_management_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS sm_status,
        CASE
            WHEN (eq.social_awareness_score >= 70) THEN '🟢'::text
            WHEN (eq.social_awareness_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS soa_status,
        CASE
            WHEN (eq.relationship_management_score >= 70) THEN '🟢'::text
            WHEN (eq.relationship_management_score >= 40) THEN '🟡'::text
            ELSE '🔴'::text
        END AS rm_status,
    eq.sales_implications,
    eq.recommended_techniques,
    eq.avoid_techniques,
    eq.confidence_level
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
  WHERE (eq.id IS NOT NULL)
  ORDER BY eq.eq_score DESC NULLS LAST;

--
-- Name: vw_forecast_mensal; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_forecast_mensal WITH (security_invoker='true') AS
 SELECT date_trunc('month'::text, (d.data_previsao_fechamento)::timestamp with time zone) AS mes,
    d.pipeline_id,
    p.nome AS pipeline_nome,
    d.owner_id,
    count(*) AS total_deals,
    sum(d.valor_final) AS valor_total,
    sum(d.valor_ponderado) AS valor_ponderado,
    avg(d.probabilidade) AS probabilidade_media
   FROM (_dormant.deals d
     JOIN public.pipelines p ON ((d.pipeline_id = p.id)))
  WHERE ((d.status = 'aberto'::public.deal_status) AND (d.deleted_at IS NULL) AND (d.data_previsao_fechamento IS NOT NULL))
  GROUP BY (date_trunc('month'::text, (d.data_previsao_fechamento)::timestamp with time zone)), d.pipeline_id, p.nome, d.owner_id
  ORDER BY (date_trunc('month'::text, (d.data_previsao_fechamento)::timestamp with time zone)), p.nome;

--
-- Name: vw_grupos_economicos_resumo; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_grupos_economicos_resumo WITH (security_invoker='true') AS
 SELECT ge.id AS grupo_id,
    ge.nome AS grupo_economico,
    ge.tipo AS tipo_grupo,
    count(co.id) AS total_empresas,
    sum(
        CASE
            WHEN (co.tipo_cooperativa = 'CENTRAL'::text) THEN 1
            ELSE 0
        END) AS centrais,
    sum(
        CASE
            WHEN (co.tipo_cooperativa = 'SINGULAR'::text) THEN 1
            ELSE 0
        END) AS singulares,
    sum(
        CASE
            WHEN (co.tipo_cooperativa = 'PAC'::text) THEN 1
            ELSE 0
        END) AS pacs,
    sum(
        CASE
            WHEN ((co.is_matriz = true) AND (co.tipo_cooperativa IS NULL)) THEN 1
            ELSE 0
        END) AS matrizes,
    sum(
        CASE
            WHEN (co.is_matriz = false) THEN 1
            ELSE 0
        END) AS filiais,
    sum(
        CASE
            WHEN co.is_customer THEN 1
            ELSE 0
        END) AS clientes,
    sum(cu.valor_total_compras) AS valor_total_grupo
   FROM ((public.grupos_economicos ge
     LEFT JOIN public.companies co ON ((co.grupo_economico_id = ge.id)))
     LEFT JOIN public.customers cu ON ((cu.company_id = co.id)))
  GROUP BY ge.id, ge.nome, ge.tipo
  ORDER BY (count(co.id)) DESC;

--
-- Name: vw_historico_alertas; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_alertas WITH (security_invoker='true') AS
 SELECT ai.id AS alerta_id,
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
   FROM (_dormant.alertas_inativacao ai
     JOIN public.companies c ON ((ai.company_id = c.id)))
  ORDER BY ai.created_at DESC;

--
-- Name: vw_historico_carteira; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_carteira WITH (security_invoker='true') AS
 SELECT coh.id,
    coh.customer_id,
    coh.company_id,
    coh.vendedor_id,
    coh.data_inicio,
    coh.data_fim,
    coh.motivo_entrada,
    coh.motivo_saida,
    coh.registrado_por_id,
    coh.registrado_por_nome,
    coh.observacoes,
    coh.created_at,
    coh.updated_at,
    c.nome_crm AS empresa_nome,
    c.cnpj AS empresa_cnpj
   FROM (public.customer_ownership_history coh
     LEFT JOIN public.companies c ON ((coh.company_id = c.id)))
  ORDER BY coh.data_inicio DESC;

--
-- Name: vw_historico_carteira_empresa; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_carteira_empresa WITH (security_invoker='true') AS
 SELECT c.id AS company_id,
    c.nome_crm AS empresa,
    c.cnpj,
    coh.vendedor_id,
    coh.data_inicio,
    coh.data_fim,
    coh.motivo_entrada,
    coh.motivo_saida,
    coh.observacoes
   FROM (public.companies c
     JOIN public.customer_ownership_history coh ON ((coh.company_id = c.id)))
  ORDER BY c.id, coh.data_inicio DESC;

--
-- Name: vw_historico_prospects; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_prospects WITH (security_invoker='true') AS
 SELECT co.id AS company_id,
    co.nome_crm AS empresa,
    cu.id AS customer_id,
    count(h.id) AS total_vendedores,
    string_agg((((u.name || ' ('::text) || (h.data_inicio)::text) || ')'::text), ' → '::text ORDER BY h.data_inicio) AS sequencia_vendedores
   FROM (((public.customer_ownership_history h
     JOIN public.customers cu ON ((h.customer_id = cu.id)))
     JOIN public.companies co ON ((cu.company_id = co.id)))
     JOIN public.users u ON ((h.vendedor_id = u.id)))
  WHERE (cu.ja_comprou = false)
  GROUP BY co.id, co.nome_crm, cu.id
  ORDER BY (count(h.id)) DESC;

--
-- Name: vw_historico_sdr_closer; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_sdr_closer WITH (security_invoker='true') AS
 SELECT sdr.name AS sdr_nome,
    closer.name AS closer_nome,
    a.data_inicio,
    a.data_fim,
        CASE
            WHEN (a.data_fim IS NULL) THEN '🟢 ATIVO'::text
            ELSE '⚪ ENCERRADO'::text
        END AS status,
    (COALESCE(a.data_fim, CURRENT_DATE) - a.data_inicio) AS dias_duracao,
    a.motivo_alteracao,
    uc.name AS criado_por
   FROM (((public.sdr_closer_assignments a
     JOIN public.users sdr ON ((a.sdr_id = sdr.id)))
     JOIN public.users closer ON ((a.closer_id = closer.id)))
     LEFT JOIN public.users uc ON ((a.criado_por_id = uc.id)))
  ORDER BY sdr.name, a.data_inicio DESC;

--
-- Name: vw_historico_sdr_empresa; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_historico_sdr_empresa WITH (security_invoker='true') AS
 SELECT co.id AS company_id,
    co.nome_crm AS empresa,
    co.cnpj,
    h.customer_id,
    h.sdr_id,
    sdr.name AS sdr_nome,
    h.data_inicio,
    h.data_fim,
        CASE
            WHEN (h.data_fim IS NULL) THEN '🟢 EM ANDAMENTO'::text
            ELSE '⚪ ENCERRADO'::text
        END AS status,
    h.resultado,
    h.closer_destino_id,
    closer.name AS closer_destino_nome,
    h.data_passagem_closer,
    h.qtd_tentativas_contato,
    h.qtd_conversas,
    (COALESCE(h.data_fim, CURRENT_DATE) - h.data_inicio) AS dias_prospectando,
    h.observacoes
   FROM (((public.customer_sdr_history h
     JOIN public.companies co ON ((h.company_id = co.id)))
     JOIN public.users sdr ON ((h.sdr_id = sdr.id)))
     LEFT JOIN public.users closer ON ((h.closer_destino_id = closer.id)))
  ORDER BY co.nome_crm, h.data_inicio DESC;

--
-- Name: vw_interaction_timeline; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_interaction_timeline WITH (security_invoker='true') AS
 SELECT i.id,
    i.company_id,
    i.contact_id,
    i.channel,
    i.direction,
    i.status,
    i.assunto,
    i.resumo,
    i.data_interacao,
    i.duracao_segundos,
    i.created_at,
    ct.full_name AS contato_nome,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = ct.id) AND (ce.is_primary = true))
         LIMIT 1) AS contato_email,
    ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = ct.id) AND (cp.is_primary = true))
         LIMIT 1) AS contato_phone,
    co.nome_crm AS empresa_nome,
    co.razao_social AS empresa_razao_social,
    co.cnpj AS empresa_cnpj
   FROM ((public.interactions i
     LEFT JOIN public.contacts ct ON ((i.contact_id = ct.id)))
     LEFT JOIN public.companies co ON ((i.company_id = co.id)))
  ORDER BY i.data_interacao DESC;

--
-- Name: vw_leads_full; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_leads_full WITH (security_invoker='true') AS
 SELECT l.id,
    l.codigo,
    l.pipeline_id,
    l.stage_id,
    l.status,
    l.company_id,
    l.contact_id,
    l.empresa_nome,
    l.empresa_cnpj,
    l.contato_nome,
    l.contato_email,
    l.contato_telefone,
    l.contato_cargo,
    l.source_id,
    l.campanha,
    l.utm_source,
    l.utm_medium,
    l.utm_campaign,
    l.temperatura,
    l.score,
    l.prioridade,
    l.valor_estimado,
    l.owner_id,
    l.created_by_id,
    l.data_primeiro_contato,
    l.data_ultimo_contato,
    l.data_qualificacao,
    l.data_conversao,
    l.sla_expira_em,
    l.sla_status,
    l.interesse,
    l.observacoes,
    l.tags_array,
    l.dados_extras,
    l.convertido_para_deal_id,
    l.motivo_desqualificacao,
    l.created_at,
    l.updated_at,
    l.deleted_at,
    p.nome AS pipeline_nome,
    ps.nome AS stage_nome,
    ps.cor AS stage_cor,
    ls.nome AS source_nome,
    c.nome_crm AS company_nome,
    ct.full_name AS contact_nome_vinculado
   FROM (((((public.leads l
     LEFT JOIN public.pipelines p ON ((l.pipeline_id = p.id)))
     LEFT JOIN public.pipeline_stages ps ON ((l.stage_id = ps.id)))
     LEFT JOIN public.lead_sources ls ON ((l.source_id = ls.id)))
     LEFT JOIN public.companies c ON ((l.company_id = c.id)))
     LEFT JOIN public.contacts ct ON ((l.contact_id = ct.id)))
  WHERE (l.deleted_at IS NULL);

--
-- Name: vw_matriz_filiais; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_matriz_filiais WITH (security_invoker='true') AS
 SELECT matriz.id AS matriz_id,
    matriz.nome_crm AS matriz_nome,
    matriz.cnpj AS matriz_cnpj,
    ge.nome AS grupo_economico,
    count(filial.id) AS total_filiais,
    string_agg(filial.nome_crm, ', '::text ORDER BY filial.nome_crm) AS filiais
   FROM ((public.companies matriz
     LEFT JOIN public.companies filial ON ((filial.matriz_id = matriz.id)))
     LEFT JOIN public.grupos_economicos ge ON ((matriz.grupo_economico_id = ge.id)))
  WHERE (matriz.is_matriz = true)
  GROUP BY matriz.id, matriz.nome_crm, matriz.cnpj, ge.nome
 HAVING (count(filial.id) > 0)
  ORDER BY (count(filial.id)) DESC;

--
-- Name: vw_notification_dashboard; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_notification_dashboard WITH (security_invoker='true') AS
 SELECT p.id AS user_id,
    p.email,
    ( SELECT count(*) AS count
           FROM _dormant.notifications n
          WHERE ((n.user_id = p.id) AND (n.is_read = false) AND (n.is_dismissed = false))) AS unread_notifications,
    ( SELECT count(*) AS count
           FROM _dormant.notifications n
          WHERE ((n.user_id = p.id) AND (n.is_read = false) AND ((n.category)::text = 'urgent'::text))) AS urgent_notifications,
    ( SELECT count(*) AS count
           FROM public.smart_reminders sr
          WHERE ((sr.user_id = p.id) AND ((sr.status)::text = 'pending'::text) AND (date(sr.remind_at) = CURRENT_DATE))) AS todays_reminders,
    ( SELECT count(*) AS count
           FROM public.smart_reminders sr
          WHERE ((sr.user_id = p.id) AND ((sr.status)::text = 'pending'::text) AND (sr.remind_at < now()))) AS overdue_reminders,
    ( SELECT count(*) AS count
           FROM (_dormant.inactivity_alerts ia
             JOIN public.contacts c ON ((ia.contact_id = c.id)))
          WHERE ((ia.status)::text = 'active'::text)) AS active_alerts,
    ( SELECT max(notifications.created_at) AS max
           FROM _dormant.notifications
          WHERE (notifications.user_id = p.id)) AS last_notification,
    ( SELECT max(digest_history.sent_at) AS max
           FROM public.digest_history
          WHERE (digest_history.user_id = p.id)) AS last_digest,
    ns.email_enabled,
    ns.push_enabled,
    ns.daily_digest_enabled,
    ns.weekly_digest_enabled
   FROM (public.profiles p
     LEFT JOIN public.notification_settings ns ON ((p.id = ns.user_id)));

--
-- Name: vw_pending_notifications; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_pending_notifications WITH (security_invoker='true') AS
 SELECT n.id,
    n.user_id,
    n.notification_type,
    n.category,
    n.priority,
    n.title,
    n.message,
    n.icon,
    n.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    n.company_id,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    n.action_url,
    n.action_label,
    n.scheduled_for,
    n.created_at,
    (EXTRACT(epoch FROM (now() - n.created_at)) / (3600)::numeric) AS hours_ago,
        CASE n.category
            WHEN 'urgent'::text THEN '🔴'::text
            WHEN 'important'::text THEN '🟠'::text
            WHEN 'normal'::text THEN '🔵'::text
            ELSE '⚪'::text
        END AS priority_icon,
        CASE n.notification_type
            WHEN 'follow_up'::text THEN '📞 Follow-up'::text
            WHEN 'meeting'::text THEN '📅 Reunião'::text
            WHEN 'alert'::text THEN '⚠️ Alerta'::text
            WHEN 'churn_risk'::text THEN '🚨 Risco Churn'::text
            WHEN 'closing_opportunity'::text THEN '🎯 Oportunidade'::text
            WHEN 'birthday'::text THEN '🎂 Aniversário'::text
            ELSE ('📌 '::text || (n.notification_type)::text)
        END AS type_label
   FROM ((_dormant.notifications n
     LEFT JOIN public.contacts c ON ((n.contact_id = c.id)))
     LEFT JOIN public.companies co ON ((n.company_id = co.id)))
  WHERE ((n.is_read = false) AND (n.is_dismissed = false) AND ((n.expires_at IS NULL) OR (n.expires_at > now())) AND (n.scheduled_for <= now()))
  ORDER BY n.priority, n.created_at DESC;

--
-- Name: vw_pipeline_stats; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_pipeline_stats WITH (security_invoker='true') AS
 SELECT p.id AS pipeline_id,
    p.nome AS pipeline_nome,
    ps.id AS stage_id,
    ps.nome AS stage_nome,
    ps.ordem,
    ps.cor,
    ps.probabilidade,
    count(DISTINCT l.id) FILTER (WHERE (l.deleted_at IS NULL)) AS total_leads,
    count(DISTINCT d.id) FILTER (WHERE ((d.deleted_at IS NULL) AND (d.status = 'aberto'::public.deal_status))) AS total_deals,
    COALESCE(sum(d.valor_final) FILTER (WHERE ((d.deleted_at IS NULL) AND (d.status = 'aberto'::public.deal_status))), (0)::numeric) AS valor_total,
    COALESCE(sum(d.valor_ponderado) FILTER (WHERE ((d.deleted_at IS NULL) AND (d.status = 'aberto'::public.deal_status))), (0)::numeric) AS valor_ponderado
   FROM (((public.pipelines p
     JOIN public.pipeline_stages ps ON ((p.id = ps.pipeline_id)))
     LEFT JOIN public.leads l ON ((l.stage_id = ps.id)))
     LEFT JOIN _dormant.deals d ON ((d.stage_id = ps.id)))
  WHERE (p.is_active = true)
  GROUP BY p.id, p.nome, ps.id, ps.nome, ps.ordem, ps.cor, ps.probabilidade
  ORDER BY p.ordem, ps.ordem;

--
-- Name: vw_primeiro_ativador; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_primeiro_ativador WITH (security_invoker='true') AS
 SELECT DISTINCT ON (ce.customer_id) ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS primeiro_ativador_id,
    ce.executado_por_nome AS primeiro_ativador_nome,
    ce.data_evento AS data_primeira_ativacao
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'ATIVACAO'::text)
  ORDER BY ce.customer_id, ce.data_evento;

--
-- Name: vw_quem_ativou; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_quem_ativou WITH (security_invoker='true') AS
 SELECT ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS ativador_id,
    ce.executado_por_nome AS ativador_nome,
    ce.data_evento AS data_ativacao,
    ce.evento_tipo,
    ce.observacoes
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = ANY (ARRAY['ATIVACAO'::text, 'REATIVACAO'::text]))
  ORDER BY ce.data_evento DESC;

--
-- Name: vw_quem_inativou; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_quem_inativou WITH (security_invoker='true') AS
 SELECT ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS inativador_id,
    ce.executado_por_nome AS inativador_nome,
    ce.data_evento AS data_inativacao,
    ce.motivo AS motivo_inativacao,
    ce.observacoes
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'INATIVACAO'::text)
  ORDER BY ce.data_evento DESC;

--
-- Name: vw_rapport_points; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_rapport_points WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ccs.pace,
    ccs.tone,
    ccs.detail_preference,
    ccs.decision_style,
    ccs.prefers_data,
    ccs.prefers_stories,
    ccs.prefers_visuals,
    ccs.frequent_words,
    ccs.mirroring_tips,
    ( SELECT jsonb_agg(jsonb_build_object('category', si.interest_category, 'name', si.interest_name, 'starters', si.conversation_starters)) AS jsonb_agg
           FROM public.shared_interests si
          WHERE ((si.contact_id = c.id) AND (si.is_active = true))) AS shared_interests,
    rsh.rapport_score,
    rsh.rapport_level,
    rsh.improvement_suggestions,
        CASE rsh.rapport_level
            WHEN 'excellent'::text THEN '💚 Excelente'::text
            WHEN 'good'::text THEN '💙 Bom'::text
            WHEN 'developing'::text THEN '💛 Desenvolvendo'::text
            WHEN 'weak'::text THEN '🧡 Fraco'::text
            ELSE '❤️ Construir'::text
        END AS rapport_status
   FROM (((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.contact_communication_style ccs ON (((c.id = ccs.contact_id) AND (ccs.is_current = true))))
     LEFT JOIN public.rapport_score_history rsh ON (((c.id = rsh.contact_id) AND (rsh.is_current = true))))
  ORDER BY rsh.rapport_score DESC NULLS LAST;

--
-- Name: vw_recommended_scripts; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_recommended_scripts WITH (security_invoker='true') AS
 SELECT id AS script_id,
    script_name,
    script_code,
    script_type,
    stage,
    channel,
    description,
    objective,
    estimated_duration_minutes,
    success_rate,
    times_used,
    recommended_disc_types,
    ( SELECT count(*) AS count
           FROM public.script_sections
          WHERE (script_sections.script_id = ss.id)) AS total_sections,
        CASE
            WHEN (success_rate >= (70)::numeric) THEN '🏆 Alta Performance'::text
            WHEN (success_rate >= (50)::numeric) THEN '✅ Boa Performance'::text
            WHEN (times_used < 5) THEN '🆕 Novo'::text
            ELSE '📊 Em Avaliação'::text
        END AS performance_status
   FROM public.sales_scripts ss
  WHERE (is_active = true)
  ORDER BY success_rate DESC NULLS LAST, times_used DESC;

--
-- Name: vw_reframe_suggestions; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_reframe_suggestions WITH (security_invoker='true') AS
 SELECT id AS pattern_id,
    pattern_name,
    pattern_code,
    category,
    description,
    structure,
    example_objection,
    example_response,
    effectiveness_score,
    difficulty_level,
    recommended_contexts,
    disc_compatibility,
    ( SELECT jsonb_agg(jsonb_build_object('context', soe.context, 'objection', soe.objection_text, 'response', soe.reframe_response, 'success_rate', soe.success_rate)) AS jsonb_agg
           FROM public.sleight_of_mouth_examples soe
          WHERE ((soe.pattern_id = sop.id) AND (soe.is_active = true))
         LIMIT 5) AS examples,
        CASE
            WHEN (effectiveness_score >= (80)::numeric) THEN '⭐ Altamente Efetivo'::text
            WHEN (effectiveness_score >= (60)::numeric) THEN '✅ Efetivo'::text
            ELSE '📝 Em Desenvolvimento'::text
        END AS effectiveness_status
   FROM public.sleight_of_mouth_patterns sop
  WHERE (is_active = true)
  ORDER BY effectiveness_score DESC, display_order;

--
-- Name: vw_resumo_alertas_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_resumo_alertas_vendedor WITH (security_invoker='true') AS
 SELECT vendedor_id,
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
   FROM _dormant.alertas_inativacao ai
  WHERE (vendedor_id IS NOT NULL)
  GROUP BY vendedor_id, vendedor_nome;

--
-- Name: vw_resumo_diario_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_resumo_diario_vendedor WITH (security_invoker='true') AS
 SELECT cu.vendedor_id,
    u.name AS vendedor_nome,
    count(*) FILTER (WHERE (cu.cliente_ativado = true)) AS total_ativos,
    count(*) FILTER (WHERE ((cu.cliente_ativado = false) AND (cu.ja_comprou = false))) AS total_prospects,
    count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) >= 165))) AS alertas_urgentes,
    count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND (((CURRENT_DATE - cu.data_ultima_compra) >= 150) AND ((CURRENT_DATE - cu.data_ultima_compra) <= 164)))) AS alertas_risco,
    COALESCE(sum(cu.valor_total_compras) FILTER (WHERE (cu.cliente_ativado = true)), (0)::numeric) AS valor_carteira_ativa,
        CASE
            WHEN (count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND ((CURRENT_DATE - cu.data_ultima_compra) >= 165))) > 0) THEN '⚠️ Você tem clientes URGENTES para contatar!'::text
            WHEN (count(*) FILTER (WHERE ((cu.cliente_ativado = true) AND (cu.data_ultima_compra IS NOT NULL) AND (((CURRENT_DATE - cu.data_ultima_compra) >= 150) AND ((CURRENT_DATE - cu.data_ultima_compra) <= 164)))) > 0) THEN '📋 Você tem clientes em RISCO. Faça follow-up.'::text
            ELSE '✅ Carteira em dia! Continue o bom trabalho.'::text
        END AS mensagem_dia
   FROM (public.customers cu
     LEFT JOIN public.users u ON ((cu.vendedor_id = u.id)))
  WHERE (cu.vendedor_id IS NOT NULL)
  GROUP BY cu.vendedor_id, u.name;

--
-- Name: vw_risco_inativacao; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_risco_inativacao WITH (security_invoker='true') AS
 SELECT co.id AS company_id,
    co.nome_crm AS empresa,
    cu.vendedor_id,
    uv.name AS vendedor_nome,
    cu.data_ultima_compra,
    (CURRENT_DATE - cu.data_ultima_compra) AS dias_sem_compra,
    (180 - (CURRENT_DATE - cu.data_ultima_compra)) AS dias_para_inativar,
        CASE
            WHEN (cu.data_ultima_compra IS NULL) THEN '⚪ SEM COMPRAS'::text
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 180) THEN '🔴 INATIVAR AGORA'::text
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 165) THEN '🟠 CRÍTICO'::text
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 150) THEN '🟡 ALERTA'::text
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 120) THEN '🟢 ATENÇÃO'::text
            ELSE '✅ OK'::text
        END AS status_risco,
        CASE
            WHEN (cu.data_ultima_compra IS NULL) THEN 0
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 180) THEN 5
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 165) THEN 4
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 150) THEN 3
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 120) THEN 2
            ELSE 1
        END AS prioridade,
    cu.total_pedidos,
    cu.valor_total_compras
   FROM ((public.customers cu
     JOIN public.companies co ON ((cu.company_id = co.id)))
     LEFT JOIN public.users uv ON ((cu.vendedor_id = uv.id)))
  WHERE ((cu.cliente_ativado = true) AND (cu.ja_comprou = true))
  ORDER BY
        CASE
            WHEN (cu.data_ultima_compra IS NULL) THEN 0
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 180) THEN 5
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 165) THEN 4
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 150) THEN 3
            WHEN ((CURRENT_DATE - cu.data_ultima_compra) > 120) THEN 2
            ELSE 1
        END DESC, (CURRENT_DATE - cu.data_ultima_compra) DESC;

--
-- Name: vw_satisfaction_trend; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_satisfaction_trend WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    ss.overall_score AS current_satisfaction,
    ss.nps_score AS current_nps,
    ss.nps_category,
    ss.collected_at AS last_survey_date,
    ( SELECT avg(satisfaction_scores.overall_score) AS avg
           FROM public.satisfaction_scores
          WHERE (satisfaction_scores.contact_id = c.id)) AS avg_satisfaction,
    ( SELECT avg(satisfaction_scores.nps_score) AS avg
           FROM public.satisfaction_scores
          WHERE (satisfaction_scores.contact_id = c.id)) AS avg_nps,
    ( SELECT count(*) AS count
           FROM public.satisfaction_scores
          WHERE (satisfaction_scores.contact_id = c.id)) AS total_surveys,
        CASE
            WHEN ((ss.overall_score)::numeric > ( SELECT avg(satisfaction_scores.overall_score) AS avg
               FROM public.satisfaction_scores
              WHERE (satisfaction_scores.contact_id = c.id))) THEN 'improving'::text
            WHEN ((ss.overall_score)::numeric < ( SELECT avg(satisfaction_scores.overall_score) AS avg
               FROM public.satisfaction_scores
              WHERE (satisfaction_scores.contact_id = c.id))) THEN 'declining'::text
            ELSE 'stable'::text
        END AS satisfaction_trend,
        CASE ss.nps_category
            WHEN 'detractor'::text THEN '🔴 Detrator - Ação urgente!'::text
            WHEN 'passive'::text THEN '🟡 Passivo - Oportunidade de melhoria'::text
            WHEN 'promoter'::text THEN '🟢 Promotor - Pedir indicação!'::text
            ELSE '⚪ Sem dados'::text
        END AS nps_alert
   FROM ((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN LATERAL ( SELECT satisfaction_scores.id,
            satisfaction_scores.contact_id,
            satisfaction_scores.company_id,
            satisfaction_scores.user_id,
            satisfaction_scores.overall_score,
            satisfaction_scores.product_score,
            satisfaction_scores.service_score,
            satisfaction_scores.support_score,
            satisfaction_scores.nps_score,
            satisfaction_scores.nps_category,
            satisfaction_scores.feedback_text,
            satisfaction_scores.improvement_suggestions,
            satisfaction_scores.survey_type,
            satisfaction_scores.survey_channel,
            satisfaction_scores.collected_at,
            satisfaction_scores.created_at
           FROM public.satisfaction_scores
          WHERE (satisfaction_scores.contact_id = c.id)
          ORDER BY satisfaction_scores.collected_at DESC
         LIMIT 1) ss ON (true))
  WHERE (ss.id IS NOT NULL)
  ORDER BY ss.overall_score;

--
-- Name: vw_sdr_closer_atual; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_sdr_closer_atual WITH (security_invoker='true') AS
 SELECT sdr.id AS sdr_id,
    sdr.name AS sdr_nome,
    closer.id AS closer_id,
    closer.name AS closer_nome,
    a.data_inicio,
    (CURRENT_DATE - a.data_inicio) AS dias_no_vinculo
   FROM ((public.sdr_closer_assignments a
     JOIN public.users sdr ON ((a.sdr_id = sdr.id)))
     JOIN public.users closer ON ((a.closer_id = closer.id)))
  WHERE (a.data_fim IS NULL)
  ORDER BY sdr.name, closer.name;

--
-- Name: vw_sdr_qtd_closers; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_sdr_qtd_closers WITH (security_invoker='true') AS
 SELECT sdr.id AS sdr_id,
    sdr.name AS sdr_nome,
    count(a.closer_id) AS qtd_closers,
    string_agg(closer.name, ', '::text ORDER BY closer.name) AS closers
   FROM ((public.users sdr
     LEFT JOIN public.sdr_closer_assignments a ON (((sdr.id = a.sdr_id) AND (a.data_fim IS NULL))))
     LEFT JOIN public.users closer ON ((a.closer_id = closer.id)))
  WHERE (sdr.is_sdr = true)
  GROUP BY sdr.id, sdr.name
  ORDER BY sdr.name;

--
-- Name: vw_search_contacts; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_search_contacts WITH (security_invoker='true') AS
 SELECT c.id,
    c.full_name,
    c.nome_tratamento,
    c.relationship_stage,
    co.nome_crm AS company,
    ( SELECT cp.numero_normalizado
           FROM public.contact_phones cp
          WHERE ((cp.contact_id = c.id) AND (cp.is_primary = true))
         LIMIT 1) AS phone,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email
   FROM (public.contacts c
     LEFT JOIN public.companies co ON ((co.id = c.company_id)))
  WHERE ((c.deleted_at IS NULL) AND (c.is_duplicate = false));

--
-- Name: vw_singu_automation_dashboard; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_automation_dashboard WITH (security_invoker='true') AS
 SELECT user_id,
    id AS rule_id,
    name AS rule_name,
    trigger_type,
    is_active,
    execution_count,
    last_executed_at,
    last_error,
    ( SELECT count(*) AS count
           FROM public.automation_logs al
          WHERE ((al.rule_id = ar.id) AND (al.success = true))) AS successful_runs,
    ( SELECT count(*) AS count
           FROM public.automation_logs al
          WHERE ((al.rule_id = ar.id) AND (al.success = false))) AS failed_runs
   FROM public.automation_rules ar;

--
-- Name: vw_singu_communication_intel; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_communication_intel WITH (security_invoker='true') AS
 SELECT cta.user_id,
    cta.contact_id,
    c.full_name AS contact_name,
    cta.day_of_week,
    cta.hour_of_day,
    cta.total_attempts,
    cta.success_count,
        CASE
            WHEN (cta.total_attempts > 0) THEN round((((cta.success_count)::numeric / (cta.total_attempts)::numeric) * (100)::numeric), 1)
            ELSE (0)::numeric
        END AS success_rate,
    cta.avg_response_time_minutes,
    cp.preferred_channel,
    cp.preferred_days,
    cp.avoid_days
   FROM ((public.contact_time_analysis cta
     JOIN public.contacts c ON ((c.id = cta.contact_id)))
     LEFT JOIN public.contact_preferences cp ON (((cp.contact_id = cta.contact_id) AND (cp.user_id = cta.user_id))));

--
-- Name: vw_singu_contact_360; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_contact_360 WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    c.user_id,
    c.full_name,
    c.first_name,
    c.last_name,
    c.cargo,
    c.departamento,
    c.relationship_score,
    c.relationship_stage,
    c.sentiment,
    c.company_id,
    co.nome_crm AS company_name,
    co.cnpj AS company_cnpj,
    dah.primary_profile AS disc_primary,
    dah.secondary_profile AS disc_secondary,
    dah.blend_profile AS disc_blend,
    dah.confidence AS disc_confidence,
    dah.analyzed_at AS disc_analyzed_at,
    eah.overall_score AS eq_score,
    eah.overall_level AS eq_level,
    cc.cadence_days,
    cc.next_contact_due,
    cc.last_contact_at,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.contact_id = c.id) AND (i.user_id = c.user_id))) AS interaction_count,
    ( SELECT count(*) AS count
           FROM public.insights ins
          WHERE ((ins.contact_id = c.id) AND (ins.user_id = c.user_id) AND (ins.dismissed = false))) AS active_insights,
    ( SELECT count(*) AS count
           FROM public.hidden_objections ho
          WHERE ((ho.contact_id = c.id) AND (ho.user_id = c.user_id) AND (ho.resolved = false))) AS open_objections,
    ( SELECT count(*) AS count
           FROM public.health_alerts ha
          WHERE ((ha.contact_id = c.id) AND (ha.user_id = c.user_id) AND (ha.dismissed = false))) AS pending_health_alerts
   FROM ((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN LATERAL ( SELECT d.id,
            d.user_id,
            d.contact_id,
            d.interaction_id,
            d.primary_profile,
            d.secondary_profile,
            d.blend_profile,
            d.dominance_score,
            d.influence_score,
            d.steadiness_score,
            d.conscientiousness_score,
            d.confidence,
            d.stress_primary,
            d.stress_secondary,
            d.analysis_source,
            d.analyzed_text,
            d.analysis_notes,
            d.profile_summary,
            d.detected_keywords,
            d.detected_phrases,
            d.behavior_indicators,
            d.analyzed_at,
            d.created_at
           FROM public.disc_analysis_history d
          WHERE ((d.contact_id = c.id) AND (d.user_id = c.user_id))
          ORDER BY d.analyzed_at DESC
         LIMIT 1) dah ON (true))
     LEFT JOIN LATERAL ( SELECT e.id,
            e.user_id,
            e.contact_id,
            e.interaction_id,
            e.overall_score,
            e.overall_level,
            e.confidence,
            e.pillar_scores,
            e.indicators,
            e.strengths,
            e.areas_for_growth,
            e.sales_implications,
            e.communication_style,
            e.profile_summary,
            e.analyzed_at,
            e.created_at
           FROM public.eq_analysis_history e
          WHERE ((e.contact_id = c.id) AND (e.user_id = c.user_id))
          ORDER BY e.analyzed_at DESC
         LIMIT 1) eah ON (true))
     LEFT JOIN public.contact_cadence cc ON (((cc.contact_id = c.id) AND (cc.user_id = c.user_id))))
  WHERE (c.deleted_at IS NULL);

--
-- Name: vw_singu_disc_dashboard; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_disc_dashboard WITH (security_invoker='true') AS
 SELECT dcm.user_id,
    dcm.disc_profile,
    dcm.blend_profile,
    dcm.total_contacts,
    dcm.total_opportunities,
    dcm.converted_count,
    dcm.lost_count,
    dcm.conversion_rate,
    dcm.average_deal_size,
    dcm.average_sales_cycle_days,
    dcm.period_start,
    dcm.period_end,
    dpc.name AS profile_name,
    dpc.name_pt AS profile_name_pt,
    dpc.color AS profile_color,
    dpc.icon AS profile_icon
   FROM (public.disc_conversion_metrics dcm
     LEFT JOIN public.disc_profile_config dpc ON ((dpc.profile_type = dcm.disc_profile)));

--
-- Name: vw_singu_emotional_trend; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_emotional_trend WITH (security_invoker='true') AS
 SELECT esh.user_id,
    esh.contact_id,
    c.full_name AS contact_name,
    esh.emotional_state,
    esh.confidence,
    esh.trigger,
    esh.context,
    esh.created_at,
    lag(esh.emotional_state) OVER (PARTITION BY esh.contact_id, esh.user_id ORDER BY esh.created_at) AS previous_state
   FROM (public.emotional_states_history esh
     JOIN public.contacts c ON ((c.id = esh.contact_id)));

--
-- Name: vw_singu_lux_status; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_lux_status WITH (security_invoker='true') AS
 SELECT user_id,
    id AS scan_id,
    entity_id,
    entity_type,
    request_type,
    status,
    started_at,
    completed_at,
        CASE entity_type
            WHEN 'contact'::text THEN ( SELECT c.full_name
               FROM public.contacts c
              WHERE (c.id = li.entity_id))
            WHEN 'company'::text THEN ( SELECT co.nome_crm
               FROM public.companies co
              WHERE (co.id = li.entity_id))
            ELSE NULL::text
        END AS entity_name,
    error_message,
    created_at
   FROM public.lux_intelligence li
  ORDER BY created_at DESC;

--
-- Name: vw_singu_rapport_intel; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_rapport_intel WITH (security_invoker='true') AS
 SELECT user_id,
    id AS contact_id,
    full_name,
    birthday,
    hobbies,
    interests_array AS interests,
    family_info,
    personal_notes,
    ( SELECT json_agg(json_build_object('title', le.title, 'event_type', le.event_type, 'event_date', le.event_date, 'recurring', le.recurring)) AS json_agg
           FROM public.life_events le
          WHERE ((le.contact_id = c.id) AND (le.user_id = c.user_id) AND ((le.event_date >= CURRENT_DATE) AND (le.event_date <= (CURRENT_DATE + 30))))) AS upcoming_events,
    ( SELECT json_agg(json_build_object('name', cr.name, 'relationship_type', cr.relationship_type, 'is_decision_influencer', cr.is_decision_influencer, 'birthday', cr.birthday)) AS json_agg
           FROM public.contact_relatives cr
          WHERE ((cr.contact_id = c.id) AND (cr.user_id = c.user_id))) AS relatives,
    ( SELECT json_agg(json_build_object('value_name', cv.value_name, 'category', cv.category, 'importance', cv.importance)) AS json_agg
           FROM ( SELECT cv2.id,
                    cv2.user_id,
                    cv2.contact_id,
                    cv2.value_name,
                    cv2.category,
                    cv2.importance,
                    cv2.frequency,
                    cv2.detected_phrases,
                    cv2.last_mentioned,
                    cv2.created_at,
                    cv2.updated_at
                   FROM public.client_values cv2
                  WHERE ((cv2.contact_id = c.id) AND (cv2.user_id = c.user_id))
                  ORDER BY cv2.importance DESC
                 LIMIT 5) cv) AS top_values,
    ( SELECT json_agg(json_build_object('trigger_word', ea.trigger_word, 'emotional_state', ea.emotional_state, 'strength', ea.strength)) AS json_agg
           FROM public.emotional_anchors ea
          WHERE ((ea.contact_id = c.id) AND (ea.user_id = c.user_id) AND (ea.anchor_type = 'positive'::text))) AS positive_anchors
   FROM public.contacts c
  WHERE (deleted_at IS NULL);

--
-- Name: vw_singu_readiness; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_readiness WITH (security_invoker='true') AS
 WITH table_counts AS (
         SELECT 'disc_analysis_history'::text AS tabela,
            count(*) AS registros
           FROM public.disc_analysis_history
        UNION ALL
         SELECT 'disc_communication_logs'::text,
            count(*) AS count
           FROM public.disc_communication_logs
        UNION ALL
         SELECT 'disc_conversion_metrics'::text,
            count(*) AS count
           FROM public.disc_conversion_metrics
        UNION ALL
         SELECT 'eq_analysis_history'::text,
            count(*) AS count
           FROM public.eq_analysis_history
        UNION ALL
         SELECT 'cognitive_bias_history'::text,
            count(*) AS count
           FROM public.cognitive_bias_history
        UNION ALL
         SELECT 'metaprogram_analysis'::text,
            count(*) AS count
           FROM public.metaprogram_analysis
        UNION ALL
         SELECT 'emotional_states_history'::text,
            count(*) AS count
           FROM public.emotional_states_history
        UNION ALL
         SELECT 'emotional_anchors'::text,
            count(*) AS count
           FROM public.emotional_anchors
        UNION ALL
         SELECT 'hidden_objections'::text,
            count(*) AS count
           FROM public.hidden_objections
        UNION ALL
         SELECT 'decision_criteria'::text,
            count(*) AS count
           FROM public.decision_criteria
        UNION ALL
         SELECT 'client_values'::text,
            count(*) AS count
           FROM public.client_values
        UNION ALL
         SELECT 'offer_suggestions'::text,
            count(*) AS count
           FROM public.offer_suggestions
        UNION ALL
         SELECT 'insights'::text,
            count(*) AS count
           FROM public.insights
        UNION ALL
         SELECT 'contact_cadence'::text,
            count(*) AS count
           FROM public.contact_cadence
        UNION ALL
         SELECT 'contact_preferences'::text,
            count(*) AS count
           FROM public.contact_preferences
        UNION ALL
         SELECT 'communication_preferences'::text,
            count(*) AS count
           FROM public.communication_preferences
        UNION ALL
         SELECT 'contact_relatives'::text,
            count(*) AS count
           FROM public.contact_relatives
        UNION ALL
         SELECT 'contact_time_analysis'::text,
            count(*) AS count
           FROM public.contact_time_analysis
        UNION ALL
         SELECT 'life_events'::text,
            count(*) AS count
           FROM public.life_events
        UNION ALL
         SELECT 'compatibility_alerts'::text,
            count(*) AS count
           FROM public.compatibility_alerts
        UNION ALL
         SELECT 'compatibility_settings'::text,
            count(*) AS count
           FROM public.compatibility_settings
        UNION ALL
         SELECT 'health_alerts'::text,
            count(*) AS count
           FROM public.health_alerts
        UNION ALL
         SELECT 'health_alert_settings'::text,
            count(*) AS count
           FROM public.health_alert_settings
        UNION ALL
         SELECT 'automation_rules'::text,
            count(*) AS count
           FROM public.automation_rules
        UNION ALL
         SELECT 'automation_logs'::text,
            count(*) AS count
           FROM public.automation_logs
        UNION ALL
         SELECT 'lux_intelligence'::text,
            count(*) AS count
           FROM public.lux_intelligence
        UNION ALL
         SELECT 'favorite_templates'::text,
            count(*) AS count
           FROM public.favorite_templates
        UNION ALL
         SELECT 'companies (user_id)'::text,
            count(companies.user_id) AS count
           FROM public.companies
        UNION ALL
         SELECT 'contacts (user_id)'::text,
            count(contacts.user_id) AS count
           FROM public.contacts
        UNION ALL
         SELECT 'interactions'::text,
            count(*) AS count
           FROM public.interactions
        UNION ALL
         SELECT 'activities'::text,
            count(*) AS count
           FROM public.activities
        UNION ALL
         SELECT 'alerts'::text,
            count(*) AS count
           FROM public.alerts
        UNION ALL
         SELECT 'disc_profile_config'::text,
            count(*) AS count
           FROM public.disc_profile_config
        )
 SELECT tabela,
    registros,
        CASE
            WHEN ((tabela = ANY (ARRAY['companies (user_id)'::text, 'contacts (user_id)'::text, 'disc_profile_config'::text])) AND (registros > 0)) THEN 'OK'::text
            WHEN ((tabela = 'interactions'::text) AND (registros = 0)) THEN 'AGUARDANDO IMPORT'::text
            WHEN (registros = 0) THEN 'PRONTO (vazio - sera populado pelo front)'::text
            ELSE 'OK'::text
        END AS status
   FROM table_counts
  ORDER BY tabela;

--
-- Name: vw_singu_usage_kpis; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_singu_usage_kpis WITH (security_invoker='true') AS
 SELECT id AS user_id,
    full_name AS user_name,
    plan,
    ( SELECT count(*) AS count
           FROM public.contacts c
          WHERE ((c.user_id = p.id) AND (c.deleted_at IS NULL))) AS total_contacts,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE (i.user_id = p.id)) AS total_interactions,
    ( SELECT count(*) AS count
           FROM public.disc_analysis_history d
          WHERE (d.user_id = p.id)) AS disc_analyses,
    ( SELECT count(*) AS count
           FROM public.eq_analysis_history e
          WHERE (e.user_id = p.id)) AS eq_analyses,
    ( SELECT count(*) AS count
           FROM public.insights ins
          WHERE (ins.user_id = p.id)) AS total_insights,
    ( SELECT count(*) AS count
           FROM public.hidden_objections ho
          WHERE ((ho.user_id = p.id) AND (ho.resolved = false))) AS open_objections,
    ( SELECT count(*) AS count
           FROM public.automation_rules ar
          WHERE ((ar.user_id = p.id) AND (ar.is_active = true))) AS active_rules,
    ( SELECT count(*) AS count
           FROM public.lux_intelligence li
          WHERE (li.user_id = p.id)) AS lux_scans
   FROM public.profiles p
  WHERE (is_active = true);

--
-- Name: vw_status_clientes; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_status_clientes WITH (security_invoker='true') AS
 SELECT cu.id AS customer_id,
    co.id AS company_id,
    co.nome_crm AS empresa,
    cu.cliente_ativado,
    cu.ja_comprou,
    cu.data_ultima_compra,
        CASE
            WHEN ((cu.cliente_ativado = true) AND (cu.ja_comprou = true)) THEN 'CLIENTE_ATIVO'::text
            WHEN ((cu.cliente_ativado = false) AND (cu.ja_comprou = true)) THEN 'EX_CLIENTE'::text
            WHEN ((cu.cliente_ativado = true) AND (cu.ja_comprou = false)) THEN 'PROSPECT_ATIVADO'::text
            WHEN ((cu.cliente_ativado = false) AND (cu.ja_comprou = false)) THEN 'PROSPECT'::text
            ELSE 'INDEFINIDO'::text
        END AS status_calculado,
    u.name AS vendedor_atual,
    cu.vendedor_id
   FROM ((public.customers cu
     JOIN public.companies co ON ((cu.company_id = co.id)))
     LEFT JOIN public.users u ON ((cu.vendedor_id = u.id)));

--
-- Name: vw_timeline_cliente; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_timeline_cliente WITH (security_invoker='true') AS
 SELECT ce.id,
    ce.customer_id,
    ce.company_id,
    ce.evento_tipo,
    ce.data_evento,
    ce.vendedor_id,
    ce.vendedor_nome,
    ce.executado_por_id,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras,
    ce.created_at,
    c.nome_crm AS empresa_nome,
    c.cnpj AS empresa_cnpj
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  ORDER BY ce.data_evento DESC, ce.created_at DESC;

--
-- Name: vw_timeline_empresa; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_timeline_empresa WITH (security_invoker='true') AS
 SELECT ce.id,
    ce.customer_id,
    ce.company_id,
    ce.evento_tipo,
    ce.data_evento,
    ce.vendedor_id,
    ce.vendedor_nome,
    ce.executado_por_id,
    ce.executado_por_nome,
    ce.motivo,
    ce.observacoes,
    ce.dados_extras,
    ce.created_at,
    c.nome_crm AS empresa_nome
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  ORDER BY ce.company_id, ce.data_evento DESC;

--
-- Name: vw_todays_reminders; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_todays_reminders WITH (security_invoker='true') AS
 SELECT sr.id,
    sr.user_id,
    sr.reminder_type,
    sr.title,
    sr.description,
    sr.remind_at,
    sr.priority,
    sr.contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    sr.company_id,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    sr.suggested_actions,
    sr.status,
    (EXTRACT(epoch FROM (sr.remind_at - now())) / (60)::numeric) AS minutes_until,
        CASE
            WHEN (sr.remind_at < now()) THEN '⏰ ATRASADO'::text
            WHEN (sr.remind_at < (now() + '01:00:00'::interval)) THEN '🔔 EM BREVE'::text
            ELSE '📅 Agendado'::text
        END AS time_status,
        CASE sr.priority
            WHEN 'urgent'::text THEN '🔴'::text
            WHEN 'high'::text THEN '🟠'::text
            WHEN 'normal'::text THEN '🔵'::text
            ELSE '⚪'::text
        END AS priority_icon
   FROM ((public.smart_reminders sr
     LEFT JOIN public.contacts c ON ((sr.contact_id = c.id)))
     LEFT JOIN public.companies co ON ((sr.company_id = co.id)))
  WHERE (((sr.status)::text = 'pending'::text) AND (date(sr.remind_at) = CURRENT_DATE))
  ORDER BY sr.remind_at;

--
-- Name: vw_top_clientes_vendedor; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_top_clientes_vendedor WITH (security_invoker='true') AS
 SELECT cust.vendedor_id,
    cust.vendedor_nome,
    cust.id AS customer_id,
    cust.company_id,
    c.nome_crm AS empresa,
    addr.cidade,
    addr.estado,
    cust.cliente_ativado,
    cust.ja_comprou,
    cust.valor_total_compras,
    cust.total_pedidos,
    cust.ticket_medio,
    cust.data_primeira_compra,
    cust.data_ultima_compra,
    (rank() OVER (PARTITION BY cust.vendedor_id ORDER BY cust.valor_total_compras DESC))::integer AS ranking_valor,
    round(((cust.valor_total_compras * 100.0) / NULLIF(sum(cust.valor_total_compras) OVER (PARTITION BY cust.vendedor_id), (0)::numeric)), 1) AS pct_carteira
   FROM ((public.customers cust
     JOIN public.companies c ON ((c.id = cust.company_id)))
     LEFT JOIN LATERAL ( SELECT ca.cidade,
            ca.estado
           FROM public.company_addresses ca
          WHERE (ca.company_id = c.id)
          ORDER BY ca.is_primary DESC
         LIMIT 1) addr ON (true))
  WHERE ((c.deleted_at IS NULL) AND (cust.deleted_at IS NULL) AND (cust.cliente_ativado = true) AND (cust.ja_comprou = true) AND (cust.valor_total_compras > (0)::numeric));

--
-- Name: vw_ultimo_inativador; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_ultimo_inativador WITH (security_invoker='true') AS
 SELECT DISTINCT ON (ce.customer_id) ce.customer_id,
    ce.company_id,
    c.nome_crm AS empresa,
    ce.executado_por_id AS ultimo_inativador_id,
    ce.executado_por_nome AS ultimo_inativador_nome,
    ce.data_evento AS data_ultima_inativacao,
    ce.motivo AS motivo_inativacao
   FROM (public.customer_events ce
     LEFT JOIN public.companies c ON ((ce.company_id = c.id)))
  WHERE (ce.evento_tipo = 'INATIVACAO'::text)
  ORDER BY ce.customer_id, ce.data_evento DESC;

--
-- Name: vw_workspace_overview; Type: VIEW; Schema: public; Owner: -
--

CREATE OR REPLACE VIEW public.vw_workspace_overview WITH (security_invoker='true') AS
 SELECT email,
    display_name,
    account_type,
        CASE
            WHEN ((account_type = 'user'::public.workspace_account_type) AND is_admin) THEN '🔑 Admin'::text
            WHEN ((account_type = 'user'::public.workspace_account_type) AND is_active) THEN '✅ Ativo'::text
            WHEN ((account_type = 'user'::public.workspace_account_type) AND is_suspended) THEN '⛔ Suspenso'::text
            WHEN (account_type = 'group'::public.workspace_account_type) THEN (('👥 Grupo ('::text || member_count) || ')'::text)
            ELSE '❓ Outro'::text
        END AS status,
    COALESCE(array_length(aliases, 1), 0) AS total_aliases,
    member_count,
    (contact_id IS NOT NULL) AS vinculado_contato,
    (user_id IS NOT NULL) AS vinculado_user,
    synced_at
   FROM public.workspace_accounts
  ORDER BY account_type, email;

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
-- Name: churn_risk_factors churn_risk_factors_factor_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.churn_risk_factors
    ADD CONSTRAINT churn_risk_factors_factor_name_key UNIQUE (factor_name);

--
-- Name: churn_risk_factors churn_risk_factors_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.churn_risk_factors
    ADD CONSTRAINT churn_risk_factors_pkey PRIMARY KEY (id);

--
-- Name: closing_moment_analysis closing_moment_analysis_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_pkey PRIMARY KEY (id);

--
-- Name: closing_score_config closing_score_config_factor_name_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.closing_score_config
    ADD CONSTRAINT closing_score_config_factor_name_key UNIQUE (factor_name);

--
-- Name: closing_score_config closing_score_config_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.closing_score_config
    ADD CONSTRAINT closing_score_config_pkey PRIMARY KEY (id);

--
-- Name: cnpj_cache cnpj_cache_cnpj_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cnpj_cache
    ADD CONSTRAINT cnpj_cache_cnpj_key UNIQUE (cnpj);

--
-- Name: cnpj_cache cnpj_cache_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.cnpj_cache
    ADD CONSTRAINT cnpj_cache_pkey PRIMARY KEY (id);

--
-- Name: company_territories company_territories_company_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_company_id_key UNIQUE (company_id);

--
-- Name: company_territories company_territories_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_pkey PRIMARY KEY (id);

--
-- Name: competitive_losses competitive_losses_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_pkey PRIMARY KEY (id);

--
-- Name: contact_trigger_preferences contact_trigger_preferences_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_pkey PRIMARY KEY (id);

--
-- Name: contact_values contact_values_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_pkey PRIMARY KEY (id);

--
-- Name: customer_surveys customer_surveys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_pkey PRIMARY KEY (id);

--
-- Name: deal_items deal_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_pkey PRIMARY KEY (id);

--
-- Name: digest_history digest_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.digest_history
    ADD CONSTRAINT digest_history_pkey PRIMARY KEY (id);

--
-- Name: disc_approach_recommendations disc_approach_recommendations_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.disc_approach_recommendations
    ADD CONSTRAINT disc_approach_recommendations_pkey PRIMARY KEY (id);

--
-- Name: duplicate_candidates duplicate_candidates_entity_type_entity_1_id_entity_2_id_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_entity_type_entity_1_id_entity_2_id_key UNIQUE (entity_type, entity_1_id, entity_2_id);

--
-- Name: duplicate_candidates duplicate_candidates_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_pkey PRIMARY KEY (id);

--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_pkey PRIMARY KEY (id);

--
-- Name: eq_assessment_questions eq_assessment_questions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.eq_assessment_questions
    ADD CONSTRAINT eq_assessment_questions_pkey PRIMARY KEY (id);

--
-- Name: import_jobs import_jobs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_jobs
    ADD CONSTRAINT import_jobs_pkey PRIMARY KEY (id);

--
-- Name: integration_logs integration_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.integration_logs
    ADD CONSTRAINT integration_logs_pkey PRIMARY KEY (id);

--
-- Name: leads leads_codigo_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_codigo_key UNIQUE (codigo);

--
-- Name: leads leads_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_pkey PRIMARY KEY (id);

--
-- Name: notification_settings notification_settings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_settings
    ADD CONSTRAINT notification_settings_pkey PRIMARY KEY (id);

--
-- Name: nps_surveys nps_surveys_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_pkey PRIMARY KEY (id);

--
-- Name: objections objections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_pkey PRIMARY KEY (id);

--
-- Name: pre_contact_briefings pre_contact_briefings_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_pkey PRIMARY KEY (id);

--
-- Name: report_executions report_executions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_executions
    ADD CONSTRAINT report_executions_pkey PRIMARY KEY (id);

--
-- Name: sales_scripts sales_scripts_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales_scripts
    ADD CONSTRAINT sales_scripts_pkey PRIMARY KEY (id);

--
-- Name: sales_scripts sales_scripts_script_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sales_scripts
    ADD CONSTRAINT sales_scripts_script_code_key UNIQUE (script_code);

--
-- Name: satisfaction_scores satisfaction_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_pkey PRIMARY KEY (id);

--
-- Name: scheduled_reports scheduled_reports_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scheduled_reports
    ADD CONSTRAINT scheduled_reports_pkey PRIMARY KEY (id);

--
-- Name: script_sections script_sections_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.script_sections
    ADD CONSTRAINT script_sections_pkey PRIMARY KEY (id);

--
-- Name: sleight_of_mouth_examples sleight_of_mouth_examples_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sleight_of_mouth_examples
    ADD CONSTRAINT sleight_of_mouth_examples_pkey PRIMARY KEY (id);

--
-- Name: sleight_of_mouth_patterns sleight_of_mouth_patterns_pattern_code_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sleight_of_mouth_patterns
    ADD CONSTRAINT sleight_of_mouth_patterns_pattern_code_key UNIQUE (pattern_code);

--
-- Name: sleight_of_mouth_patterns sleight_of_mouth_patterns_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sleight_of_mouth_patterns
    ADD CONSTRAINT sleight_of_mouth_patterns_pkey PRIMARY KEY (id);

--
-- Name: smart_reminders smart_reminders_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_pkey PRIMARY KEY (id);

--
-- Name: tags tags_nome_key; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_nome_key UNIQUE (nome);

--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (id);

--
-- Name: trigger_usage_log trigger_usage_log_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_pkey PRIMARY KEY (id);

--
-- Name: user_disc_profile user_disc_profile_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_disc_profile
    ADD CONSTRAINT user_disc_profile_pkey PRIMARY KEY (id);

--
-- Name: vak_keywords vak_keywords_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.vak_keywords
    ADD CONSTRAINT vak_keywords_pkey PRIMARY KEY (id);

--
-- Name: webhook_logs webhook_logs_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhook_logs
    ADD CONSTRAINT webhook_logs_pkey PRIMARY KEY (id);

--
-- Name: webhooks webhooks_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_pkey PRIMARY KEY (id);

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
-- Name: closing_moment_analysis set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.closing_moment_analysis FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: contact_trigger_preferences set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_trigger_preferences FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: contact_values set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_values FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: emotional_trend_snapshots set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.emotional_trend_snapshots FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: objections set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.objections FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: pre_contact_briefings set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.pre_contact_briefings FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: satisfaction_scores set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.satisfaction_scores FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: trigger_usage_log set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.trigger_usage_log FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: churn_risk_factors set_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.churn_risk_factors FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_score_config set_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.closing_score_config FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: disc_approach_recommendations set_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.disc_approach_recommendations FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sales_scripts set_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.sales_scripts FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: leads tr_lead_codigo; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER tr_lead_codigo BEFORE INSERT ON public.leads FOR EACH ROW WHEN ((new.codigo IS NULL)) EXECUTE FUNCTION public.gerar_codigo_lead();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: leads tr_lead_history; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER tr_lead_history AFTER UPDATE ON public.leads FOR EACH ROW EXECUTE FUNCTION public.registrar_lead_history();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: churn_risk_factors update_churn_risk_factors_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER update_churn_risk_factors_updated_at BEFORE UPDATE ON public.churn_risk_factors FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_score_config update_closing_score_config_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER update_closing_score_config_updated_at BEFORE UPDATE ON public.closing_score_config FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: disc_approach_recommendations update_disc_approach_recommendations_updated_at; Type: TRIGGER; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE TRIGGER update_disc_approach_recommendations_updated_at BEFORE UPDATE ON public.disc_approach_recommendations FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_moment_analysis closing_moment_analysis_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: closing_moment_analysis closing_moment_analysis_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.closing_moment_analysis
    ADD CONSTRAINT closing_moment_analysis_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);

--
-- Name: company_territories company_territories_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;

--
-- Name: company_territories company_territories_territory_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.company_territories
    ADD CONSTRAINT company_territories_territory_id_fkey FOREIGN KEY (territory_id) REFERENCES public.territories(id) ON DELETE CASCADE;

--
-- Name: competitive_losses competitive_losses_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;

--
-- Name: competitive_losses competitive_losses_competitor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_competitor_id_fkey FOREIGN KEY (competitor_id) REFERENCES public.competitors(id) ON DELETE SET NULL;

--
-- Name: competitive_losses competitive_losses_deal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;

--
-- Name: competitive_losses competitive_losses_reported_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.competitive_losses
    ADD CONSTRAINT competitive_losses_reported_by_fkey FOREIGN KEY (reported_by) REFERENCES public.profiles(id);

--
-- Name: contact_trigger_preferences contact_trigger_preferences_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: contact_trigger_preferences contact_trigger_preferences_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_trigger_preferences
    ADD CONSTRAINT contact_trigger_preferences_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: contact_values contact_values_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: contact_values contact_values_discovered_in_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_discovered_in_interaction_id_fkey FOREIGN KEY (discovered_in_interaction_id) REFERENCES public.interactions(id);

--
-- Name: contact_values contact_values_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contact_values
    ADD CONSTRAINT contact_values_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: customer_surveys customer_surveys_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;

--
-- Name: customer_surveys customer_surveys_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;

--
-- Name: customer_surveys customer_surveys_sent_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.customer_surveys
    ADD CONSTRAINT customer_surveys_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.profiles(id);

--
-- Name: deal_items deal_items_deal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(id) ON DELETE CASCADE;

--
-- Name: deal_items deal_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);

--
-- Name: digest_history digest_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.digest_history
    ADD CONSTRAINT digest_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: duplicate_candidates duplicate_candidates_reviewed_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.duplicate_candidates
    ADD CONSTRAINT duplicate_candidates_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES public.profiles(id);

--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: emotional_trend_snapshots emotional_trend_snapshots_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.emotional_trend_snapshots
    ADD CONSTRAINT emotional_trend_snapshots_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);

--
-- Name: import_jobs import_jobs_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.import_jobs
    ADD CONSTRAINT import_jobs_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);

--
-- Name: integration_logs integration_logs_integration_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.integration_logs
    ADD CONSTRAINT integration_logs_integration_id_fkey FOREIGN KEY (integration_id) REFERENCES public.integrations(id) ON DELETE CASCADE;

--
-- Name: leads leads_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);

--
-- Name: leads leads_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id);

--
-- Name: leads leads_pipeline_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(id);

--
-- Name: leads leads_source_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_source_id_fkey FOREIGN KEY (source_id) REFERENCES public.lead_sources(id);

--
-- Name: leads leads_stage_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.leads
    ADD CONSTRAINT leads_stage_id_fkey FOREIGN KEY (stage_id) REFERENCES public.pipeline_stages(id);

--
-- Name: notification_settings notification_settings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notification_settings
    ADD CONSTRAINT notification_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: nps_surveys nps_surveys_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;

--
-- Name: nps_surveys nps_surveys_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE SET NULL;

--
-- Name: nps_surveys nps_surveys_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.nps_surveys
    ADD CONSTRAINT nps_surveys_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);

--
-- Name: objections objections_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: objections objections_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;

--
-- Name: objections objections_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.objections
    ADD CONSTRAINT objections_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: pre_contact_briefings pre_contact_briefings_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: pre_contact_briefings pre_contact_briefings_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pre_contact_briefings
    ADD CONSTRAINT pre_contact_briefings_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);

--
-- Name: report_executions report_executions_scheduled_report_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.report_executions
    ADD CONSTRAINT report_executions_scheduled_report_id_fkey FOREIGN KEY (scheduled_report_id) REFERENCES public.scheduled_reports(id) ON DELETE CASCADE;

--
-- Name: satisfaction_scores satisfaction_scores_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;

--
-- Name: satisfaction_scores satisfaction_scores_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: satisfaction_scores satisfaction_scores_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.satisfaction_scores
    ADD CONSTRAINT satisfaction_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);

--
-- Name: scheduled_reports scheduled_reports_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.scheduled_reports
    ADD CONSTRAINT scheduled_reports_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);

--
-- Name: script_sections script_sections_script_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.script_sections
    ADD CONSTRAINT script_sections_script_id_fkey FOREIGN KEY (script_id) REFERENCES public.sales_scripts(id) ON DELETE CASCADE;

--
-- Name: sleight_of_mouth_examples sleight_of_mouth_examples_pattern_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.sleight_of_mouth_examples
    ADD CONSTRAINT sleight_of_mouth_examples_pattern_id_fkey FOREIGN KEY (pattern_id) REFERENCES public.sleight_of_mouth_patterns(id) ON DELETE CASCADE;

--
-- Name: smart_reminders smart_reminders_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE SET NULL;

--
-- Name: smart_reminders smart_reminders_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: smart_reminders smart_reminders_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;

--
-- Name: smart_reminders smart_reminders_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.smart_reminders
    ADD CONSTRAINT smart_reminders_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: trigger_usage_log trigger_usage_log_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;

--
-- Name: trigger_usage_log trigger_usage_log_interaction_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_interaction_id_fkey FOREIGN KEY (interaction_id) REFERENCES public.interactions(id) ON DELETE SET NULL;

--
-- Name: trigger_usage_log trigger_usage_log_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.trigger_usage_log
    ADD CONSTRAINT trigger_usage_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: user_disc_profile user_disc_profile_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.user_disc_profile
    ADD CONSTRAINT user_disc_profile_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;

--
-- Name: webhook_logs webhook_logs_webhook_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhook_logs
    ADD CONSTRAINT webhook_logs_webhook_id_fkey FOREIGN KEY (webhook_id) REFERENCES public.webhooks(id) ON DELETE CASCADE;

--
-- Name: webhooks webhooks_created_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.webhooks
    ADD CONSTRAINT webhooks_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);

--
-- Name: cnpj_cache Authenticated read; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY "Authenticated read" ON public.cnpj_cache FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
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
-- Name: closing_moment_analysis closing_moment_analysis_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY closing_moment_analysis_owner_access ON public.closing_moment_analysis TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: company_territories company_territories_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY company_territories_owner_or_admin_mfa_select ON public.company_territories FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
     FROM public.companies c
    WHERE ((c.id = company_territories.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: competitive_losses competitive_losses_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY competitive_losses_owner_or_admin_mfa_select ON public.competitive_losses FOR SELECT TO authenticated USING (((((company_id IS NOT NULL) OR (reported_by = ( SELECT auth.uid() AS uid))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.companies c
    WHERE ((c.id = competitive_losses.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: contact_trigger_preferences contact_trigger_preferences_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY contact_trigger_preferences_owner_access ON public.contact_trigger_preferences TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: contact_values contact_values_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY contact_values_owner_access ON public.contact_values TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: customer_surveys customer_surveys_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY customer_surveys_owner_or_admin_mfa_select ON public.customer_surveys FOR SELECT TO authenticated USING (((((company_id IS NOT NULL) OR (contact_id IS NOT NULL)) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.companies c
    WHERE ((c.id = customer_surveys.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid)))))) AND ((contact_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.contacts c
    WHERE ((c.id = customer_surveys.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: deal_items deal_items_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY deal_items_owner_or_admin_mfa_select ON public.deal_items FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
     FROM public.deals d
    WHERE ((d.id = deal_items.deal_id) AND (d.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: digest_history digest_history_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY digest_history_owner_access ON public.digest_history TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));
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
-- Name: duplicate_candidates duplicate_candidates_all; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY duplicate_candidates_all ON public.duplicate_candidates TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL)) WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL));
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
-- Name: emotional_trend_snapshots emotional_trend_snapshots_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY emotional_trend_snapshots_owner_access ON public.emotional_trend_snapshots TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: import_jobs import_jobs_owner_or_admin_mfa; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY import_jobs_owner_or_admin_mfa ON public.import_jobs TO authenticated USING (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: integration_logs integration_logs_owner_admin_mfa_all; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY integration_logs_owner_admin_mfa_all ON public.integration_logs TO authenticated USING ((EXISTS ( SELECT 1
     FROM public.integrations i
    WHERE ((i.id = integration_logs.integration_id) AND ((i.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))))) WITH CHECK ((EXISTS ( SELECT 1
     FROM public.integrations i
    WHERE ((i.id = integration_logs.integration_id) AND ((i.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))))));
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
-- Name: leads leads_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY leads_owner_access ON public.leads TO authenticated USING (((owner_id = ( SELECT auth.uid() AS uid)) OR (created_by_id = ( SELECT auth.uid() AS uid)))) WITH CHECK (((owner_id = ( SELECT auth.uid() AS uid)) OR (created_by_id = ( SELECT auth.uid() AS uid))));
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
-- Name: notification_settings notification_settings_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY notification_settings_owner_access ON public.notification_settings TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));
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
-- Name: nps_surveys nps_surveys_owner_or_admin_mfa_all; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY nps_surveys_owner_or_admin_mfa_all ON public.nps_surveys TO authenticated USING (((((company_id IS NOT NULL) OR (contact_id IS NOT NULL) OR (created_by = ( SELECT auth.uid() AS uid))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.companies c
    WHERE ((c.id = nps_surveys.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid)))))) AND ((contact_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.contacts c
    WHERE ((c.id = nps_surveys.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((((company_id IS NOT NULL) OR (contact_id IS NOT NULL) OR (created_by = ( SELECT auth.uid() AS uid))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.companies c
    WHERE ((c.id = nps_surveys.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid)))))) AND ((contact_id IS NULL) OR (EXISTS ( SELECT 1
     FROM public.contacts c
    WHERE ((c.id = nps_surveys.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: objections objections_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY objections_owner_access ON public.objections TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: pre_contact_briefings pre_contact_briefings_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY pre_contact_briefings_owner_access ON public.pre_contact_briefings TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: churn_risk_factors read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.churn_risk_factors FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_score_config read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.closing_score_config FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: disc_approach_recommendations read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.disc_approach_recommendations FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: eq_assessment_questions read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.eq_assessment_questions FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sales_scripts read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.sales_scripts FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: script_sections read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.script_sections FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sleight_of_mouth_examples read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.sleight_of_mouth_examples FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sleight_of_mouth_patterns read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.sleight_of_mouth_patterns FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: tags read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.tags FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: vak_keywords read_only_auth; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY read_only_auth ON public.vak_keywords FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));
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
-- Name: report_executions report_executions_owner_or_admin_mfa; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY report_executions_owner_or_admin_mfa ON public.report_executions TO authenticated USING ((EXISTS ( SELECT 1
     FROM public.scheduled_reports r
    WHERE ((r.id = report_executions.scheduled_report_id) AND ((r.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))))) WITH CHECK ((EXISTS ( SELECT 1
     FROM public.scheduled_reports r
    WHERE ((r.id = report_executions.scheduled_report_id) AND ((r.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))))));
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
-- Name: satisfaction_scores satisfaction_scores_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY satisfaction_scores_owner_access ON public.satisfaction_scores TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: scheduled_reports scheduled_reports_owner_or_admin_mfa; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY scheduled_reports_owner_or_admin_mfa ON public.scheduled_reports TO authenticated USING (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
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
-- Name: churn_risk_factors service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.churn_risk_factors TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_score_config service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.closing_score_config TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: disc_approach_recommendations service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.disc_approach_recommendations TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: eq_assessment_questions service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.eq_assessment_questions TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sales_scripts service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.sales_scripts TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: script_sections service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.script_sections TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sleight_of_mouth_examples service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.sleight_of_mouth_examples TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: sleight_of_mouth_patterns service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.sleight_of_mouth_patterns TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: tags service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.tags TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: vak_keywords service_full; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_full ON public.vak_keywords TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: closing_moment_analysis service_role_full_closing_moment_analysis; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_closing_moment_analysis ON public.closing_moment_analysis TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: contact_trigger_preferences service_role_full_contact_trigger_preferences; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_contact_trigger_preferences ON public.contact_trigger_preferences TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: contact_values service_role_full_contact_values; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_contact_values ON public.contact_values TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: digest_history service_role_full_digest_history; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_digest_history ON public.digest_history TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: emotional_trend_snapshots service_role_full_emotional_trend_snapshots; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_emotional_trend_snapshots ON public.emotional_trend_snapshots TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: leads service_role_full_leads; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_leads ON public.leads TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: notification_settings service_role_full_notification_settings; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_notification_settings ON public.notification_settings TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: objections service_role_full_objections; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_objections ON public.objections TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: pre_contact_briefings service_role_full_pre_contact_briefings; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_pre_contact_briefings ON public.pre_contact_briefings TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: satisfaction_scores service_role_full_satisfaction_scores; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_satisfaction_scores ON public.satisfaction_scores TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: smart_reminders service_role_full_smart_reminders; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_smart_reminders ON public.smart_reminders TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: trigger_usage_log service_role_full_trigger_usage_log; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_trigger_usage_log ON public.trigger_usage_log TO service_role USING (true) WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: user_disc_profile service_role_full_user_disc_profile; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY service_role_full_user_disc_profile ON public.user_disc_profile TO service_role USING (true) WITH CHECK (true);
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
-- Name: smart_reminders smart_reminders_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY smart_reminders_owner_access ON public.smart_reminders TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));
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
-- Name: trigger_usage_log trigger_usage_log_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY trigger_usage_log_owner_access ON public.trigger_usage_log TO authenticated USING ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
     FROM public.contacts c
    WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));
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
-- Name: user_disc_profile user_disc_profile_owner_access; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY user_disc_profile_owner_access ON public.user_disc_profile TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));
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
-- Name: webhook_logs webhook_logs_owner_admin_mfa_all; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY webhook_logs_owner_admin_mfa_all ON public.webhook_logs TO authenticated USING ((EXISTS ( SELECT 1
     FROM public.webhooks w
    WHERE ((w.id = webhook_logs.webhook_id) AND ((w.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))))))) WITH CHECK ((EXISTS ( SELECT 1
     FROM public.webhooks w
    WHERE ((w.id = webhook_logs.webhook_id) AND ((w.created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))))));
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

--
-- Name: webhooks webhooks_owner_admin_mfa_all; Type: POLICY; Schema: public; Owner: -
--

DO $do$
BEGIN
  CREATE POLICY webhooks_owner_admin_mfa_all ON public.webhooks TO authenticated USING (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)))) WITH CHECK (((created_by = ( SELECT auth.uid() AS uid)) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));
EXCEPTION WHEN duplicate_object THEN NULL; WHEN duplicate_table THEN NULL; WHEN others THEN RAISE;
END
$do$;

--
-- Name: TABLE churn_risk_factors; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.churn_risk_factors TO authenticated;
GRANT ALL ON TABLE public.churn_risk_factors TO service_role;

--
-- Name: TABLE closing_moment_analysis; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.closing_moment_analysis TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.closing_moment_analysis TO authenticated;

--
-- Name: TABLE closing_score_config; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.closing_score_config TO authenticated;
GRANT ALL ON TABLE public.closing_score_config TO service_role;

--
-- Name: TABLE cnpj_cache; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.cnpj_cache TO authenticated;
GRANT ALL ON TABLE public.cnpj_cache TO service_role;

--
-- Name: TABLE company_territories; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.company_territories TO authenticated;
GRANT ALL ON TABLE public.company_territories TO service_role;

--
-- Name: TABLE competitive_losses; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.competitive_losses TO authenticated;
GRANT ALL ON TABLE public.competitive_losses TO service_role;

--
-- Name: TABLE contact_trigger_preferences; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.contact_trigger_preferences TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_trigger_preferences TO authenticated;

--
-- Name: TABLE contact_values; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.contact_values TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_values TO authenticated;

--
-- Name: TABLE customer_surveys; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.customer_surveys TO authenticated;
GRANT ALL ON TABLE public.customer_surveys TO service_role;

--
-- Name: TABLE deal_items; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.deal_items TO authenticated;
GRANT ALL ON TABLE public.deal_items TO service_role;

--
-- Name: TABLE digest_history; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.digest_history TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.digest_history TO authenticated;

--
-- Name: TABLE disc_approach_recommendations; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.disc_approach_recommendations TO authenticated;
GRANT ALL ON TABLE public.disc_approach_recommendations TO service_role;

--
-- Name: TABLE duplicate_candidates; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.duplicate_candidates TO authenticated;
GRANT ALL ON TABLE public.duplicate_candidates TO service_role;

--
-- Name: TABLE emotional_trend_snapshots; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.emotional_trend_snapshots TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.emotional_trend_snapshots TO authenticated;

--
-- Name: TABLE eq_assessment_questions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.eq_assessment_questions TO authenticated;
GRANT ALL ON TABLE public.eq_assessment_questions TO service_role;

--
-- Name: TABLE import_jobs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.import_jobs TO authenticated;
GRANT ALL ON TABLE public.import_jobs TO service_role;

--
-- Name: TABLE integration_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.integration_logs TO authenticated;
GRANT ALL ON TABLE public.integration_logs TO service_role;

--
-- Name: TABLE leads; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.leads TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.leads TO authenticated;

--
-- Name: TABLE mv_daily_kpis; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.mv_daily_kpis TO service_role;

--
-- Name: TABLE mv_daily_stats; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.mv_daily_stats TO authenticated;
GRANT ALL ON TABLE public.mv_daily_stats TO service_role;

--
-- Name: TABLE notification_settings; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.notification_settings TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.notification_settings TO authenticated;

--
-- Name: TABLE nps_surveys; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.nps_surveys TO authenticated;
GRANT ALL ON TABLE public.nps_surveys TO service_role;

--
-- Name: TABLE objections; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.objections TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.objections TO authenticated;

--
-- Name: TABLE pre_contact_briefings; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.pre_contact_briefings TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.pre_contact_briefings TO authenticated;

--
-- Name: TABLE report_executions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.report_executions TO authenticated;
GRANT ALL ON TABLE public.report_executions TO service_role;

--
-- Name: TABLE sales_scripts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.sales_scripts TO authenticated;
GRANT ALL ON TABLE public.sales_scripts TO service_role;

--
-- Name: TABLE satisfaction_scores; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.satisfaction_scores TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.satisfaction_scores TO authenticated;

--
-- Name: TABLE scheduled_reports; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.scheduled_reports TO authenticated;
GRANT ALL ON TABLE public.scheduled_reports TO service_role;

--
-- Name: TABLE script_sections; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.script_sections TO authenticated;
GRANT ALL ON TABLE public.script_sections TO service_role;

--
-- Name: TABLE sleight_of_mouth_examples; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.sleight_of_mouth_examples TO authenticated;
GRANT ALL ON TABLE public.sleight_of_mouth_examples TO service_role;

--
-- Name: TABLE sleight_of_mouth_patterns; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.sleight_of_mouth_patterns TO authenticated;
GRANT ALL ON TABLE public.sleight_of_mouth_patterns TO service_role;

--
-- Name: TABLE smart_reminders; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.smart_reminders TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.smart_reminders TO authenticated;

--
-- Name: TABLE tags; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.tags TO authenticated;
GRANT ALL ON TABLE public.tags TO service_role;

--
-- Name: TABLE trigger_usage_log; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.trigger_usage_log TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.trigger_usage_log TO authenticated;

--
-- Name: TABLE user_disc_profile; Type: ACL; Schema: public; Owner: -
--

GRANT ALL ON TABLE public.user_disc_profile TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_disc_profile TO authenticated;

--
-- Name: TABLE v_channel_stats; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_channel_stats TO authenticated;
GRANT ALL ON TABLE public.v_channel_stats TO service_role;

--
-- Name: TABLE v_companies_metrics; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_companies_metrics TO authenticated;
GRANT ALL ON TABLE public.v_companies_metrics TO service_role;

--
-- Name: TABLE v_company_summary; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_company_summary TO authenticated;
GRANT ALL ON TABLE public.v_company_summary TO service_role;

--
-- Name: TABLE v_contact_summary; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_contact_summary TO authenticated;
GRANT ALL ON TABLE public.v_contact_summary TO service_role;

--
-- Name: TABLE v_daily_kpis; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_daily_kpis TO authenticated;
GRANT ALL ON TABLE public.v_daily_kpis TO service_role;

--
-- Name: TABLE v_dashboard_kpis; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_dashboard_kpis TO authenticated;
GRANT ALL ON TABLE public.v_dashboard_kpis TO service_role;

--
-- Name: TABLE v_deal_summary; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_deal_summary TO authenticated;
GRANT ALL ON TABLE public.v_deal_summary TO service_role;

--
-- Name: TABLE v_pipeline_summary; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_pipeline_summary TO authenticated;
GRANT ALL ON TABLE public.v_pipeline_summary TO service_role;

--
-- Name: TABLE v_recent_interactions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.v_recent_interactions TO authenticated;
GRANT ALL ON TABLE public.v_recent_interactions TO service_role;

--
-- Name: TABLE vak_keywords; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vak_keywords TO authenticated;
GRANT ALL ON TABLE public.vak_keywords TO service_role;

--
-- Name: TABLE vw_alertas_pendentes_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_alertas_pendentes_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_alertas_pendentes_vendedor TO service_role;

--
-- Name: TABLE vw_alertas_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_alertas_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_alertas_vendedor TO service_role;

--
-- Name: TABLE vw_apelidos_progresso; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_apelidos_progresso TO authenticated;
GRANT ALL ON TABLE public.vw_apelidos_progresso TO service_role;

--
-- Name: TABLE vw_best_closing_moments; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_best_closing_moments TO authenticated;
GRANT ALL ON TABLE public.vw_best_closing_moments TO service_role;

--
-- Name: TABLE vw_carteira_sdr; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_carteira_sdr TO authenticated;
GRANT ALL ON TABLE public.vw_carteira_sdr TO service_role;

--
-- Name: TABLE vw_cliente_completo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_cliente_completo TO authenticated;
GRANT ALL ON TABLE public.vw_cliente_completo TO service_role;

--
-- Name: TABLE vw_clientes_prioridade; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_clientes_prioridade TO authenticated;
GRANT ALL ON TABLE public.vw_clientes_prioridade TO service_role;

--
-- Name: TABLE vw_closing_score_alerts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_closing_score_alerts TO authenticated;
GRANT ALL ON TABLE public.vw_closing_score_alerts TO service_role;

--
-- Name: TABLE vw_closing_score_ranking; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_closing_score_ranking TO authenticated;
GRANT ALL ON TABLE public.vw_closing_score_ranking TO service_role;

--
-- Name: TABLE vw_companies_completo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_companies_completo TO authenticated;
GRANT ALL ON TABLE public.vw_companies_completo TO service_role;

--
-- Name: TABLE vw_companies_contato; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_companies_contato TO authenticated;
GRANT ALL ON TABLE public.vw_companies_contato TO service_role;

--
-- Name: TABLE vw_companies_cores; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_companies_cores TO authenticated;
GRANT ALL ON TABLE public.vw_companies_cores TO service_role;

--
-- Name: TABLE vw_companies_duplicatas; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_companies_duplicatas TO authenticated;
GRANT ALL ON TABLE public.vw_companies_duplicatas TO service_role;

--
-- Name: TABLE vw_companies_stats; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_companies_stats TO authenticated;
GRANT ALL ON TABLE public.vw_companies_stats TO service_role;

--
-- Name: TABLE vw_company_addresses; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_company_addresses TO authenticated;
GRANT ALL ON TABLE public.vw_company_addresses TO service_role;

--
-- Name: TABLE vw_contacts_completo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_contacts_completo TO authenticated;
GRANT ALL ON TABLE public.vw_contacts_completo TO service_role;

--
-- Name: TABLE vw_contacts_contato; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_contacts_contato TO authenticated;
GRANT ALL ON TABLE public.vw_contacts_contato TO service_role;

--
-- Name: TABLE vw_contacts_full; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_contacts_full TO authenticated;
GRANT ALL ON TABLE public.vw_contacts_full TO service_role;

--
-- Name: TABLE vw_cooperativas_estrutura; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_cooperativas_estrutura TO authenticated;
GRANT ALL ON TABLE public.vw_cooperativas_estrutura TO service_role;

--
-- Name: TABLE vw_customers; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_customers TO authenticated;
GRANT ALL ON TABLE public.vw_customers TO service_role;

--
-- Name: TABLE vw_customers_ativos; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_customers_ativos TO authenticated;
GRANT ALL ON TABLE public.vw_customers_ativos TO service_role;

--
-- Name: TABLE vw_customers_completo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_customers_completo TO authenticated;
GRANT ALL ON TABLE public.vw_customers_completo TO service_role;

--
-- Name: TABLE vw_dashboard_sdr; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_dashboard_sdr TO authenticated;
GRANT ALL ON TABLE public.vw_dashboard_sdr TO service_role;

--
-- Name: TABLE vw_dashboard_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_dashboard_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_dashboard_vendedor TO service_role;

--
-- Name: TABLE vw_dashboard_vendedor_v2; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_dashboard_vendedor_v2 TO authenticated;
GRANT ALL ON TABLE public.vw_dashboard_vendedor_v2 TO service_role;

--
-- Name: TABLE vw_deal_velocity_benchmark; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_deal_velocity_benchmark TO authenticated;
GRANT ALL ON TABLE public.vw_deal_velocity_benchmark TO service_role;

--
-- Name: TABLE vw_deals_full; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_deals_full TO authenticated;
GRANT ALL ON TABLE public.vw_deals_full TO service_role;

--
-- Name: TABLE vw_disc_compatibility; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_disc_compatibility TO authenticated;
GRANT ALL ON TABLE public.vw_disc_compatibility TO service_role;

--
-- Name: TABLE vw_emotional_trend_by_contact; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_emotional_trend_by_contact TO authenticated;
GRANT ALL ON TABLE public.vw_emotional_trend_by_contact TO service_role;

--
-- Name: TABLE vw_empresa_historico_completo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_empresa_historico_completo TO authenticated;
GRANT ALL ON TABLE public.vw_empresa_historico_completo TO service_role;

--
-- Name: TABLE vw_empresa_timeline_completa; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_empresa_timeline_completa TO authenticated;
GRANT ALL ON TABLE public.vw_empresa_timeline_completa TO service_role;

--
-- Name: TABLE vw_empresas_hierarquia; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_empresas_hierarquia TO authenticated;
GRANT ALL ON TABLE public.vw_empresas_hierarquia TO service_role;

--
-- Name: TABLE vw_eq_dashboard; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_eq_dashboard TO authenticated;
GRANT ALL ON TABLE public.vw_eq_dashboard TO service_role;

--
-- Name: TABLE vw_eq_evolution; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_eq_evolution TO authenticated;
GRANT ALL ON TABLE public.vw_eq_evolution TO service_role;

--
-- Name: TABLE vw_forecast_mensal; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_forecast_mensal TO authenticated;
GRANT ALL ON TABLE public.vw_forecast_mensal TO service_role;

--
-- Name: TABLE vw_grupos_economicos_resumo; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_grupos_economicos_resumo TO authenticated;
GRANT ALL ON TABLE public.vw_grupos_economicos_resumo TO service_role;

--
-- Name: TABLE vw_historico_alertas; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_alertas TO authenticated;
GRANT ALL ON TABLE public.vw_historico_alertas TO service_role;

--
-- Name: TABLE vw_historico_carteira; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_carteira TO authenticated;
GRANT ALL ON TABLE public.vw_historico_carteira TO service_role;

--
-- Name: TABLE vw_historico_carteira_empresa; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_carteira_empresa TO authenticated;
GRANT ALL ON TABLE public.vw_historico_carteira_empresa TO service_role;

--
-- Name: TABLE vw_historico_prospects; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_prospects TO authenticated;
GRANT ALL ON TABLE public.vw_historico_prospects TO service_role;

--
-- Name: TABLE vw_historico_sdr_closer; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_sdr_closer TO authenticated;
GRANT ALL ON TABLE public.vw_historico_sdr_closer TO service_role;

--
-- Name: TABLE vw_historico_sdr_empresa; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_historico_sdr_empresa TO authenticated;
GRANT ALL ON TABLE public.vw_historico_sdr_empresa TO service_role;

--
-- Name: TABLE vw_interaction_timeline; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_interaction_timeline TO authenticated;
GRANT ALL ON TABLE public.vw_interaction_timeline TO service_role;

--
-- Name: TABLE vw_leads_full; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_leads_full TO authenticated;
GRANT ALL ON TABLE public.vw_leads_full TO service_role;

--
-- Name: TABLE vw_matriz_filiais; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_matriz_filiais TO authenticated;
GRANT ALL ON TABLE public.vw_matriz_filiais TO service_role;

--
-- Name: TABLE vw_notification_dashboard; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_notification_dashboard TO authenticated;
GRANT ALL ON TABLE public.vw_notification_dashboard TO service_role;

--
-- Name: TABLE vw_pending_notifications; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_pending_notifications TO authenticated;
GRANT ALL ON TABLE public.vw_pending_notifications TO service_role;

--
-- Name: TABLE vw_pipeline_stats; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_pipeline_stats TO authenticated;
GRANT ALL ON TABLE public.vw_pipeline_stats TO service_role;

--
-- Name: TABLE vw_primeiro_ativador; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_primeiro_ativador TO authenticated;
GRANT ALL ON TABLE public.vw_primeiro_ativador TO service_role;

--
-- Name: TABLE vw_quem_ativou; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_quem_ativou TO authenticated;
GRANT ALL ON TABLE public.vw_quem_ativou TO service_role;

--
-- Name: TABLE vw_quem_inativou; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_quem_inativou TO authenticated;
GRANT ALL ON TABLE public.vw_quem_inativou TO service_role;

--
-- Name: TABLE vw_rapport_points; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_rapport_points TO authenticated;
GRANT ALL ON TABLE public.vw_rapport_points TO service_role;

--
-- Name: TABLE vw_recommended_scripts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_recommended_scripts TO authenticated;
GRANT ALL ON TABLE public.vw_recommended_scripts TO service_role;

--
-- Name: TABLE vw_reframe_suggestions; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_reframe_suggestions TO authenticated;
GRANT ALL ON TABLE public.vw_reframe_suggestions TO service_role;

--
-- Name: TABLE vw_resumo_alertas_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_resumo_alertas_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_resumo_alertas_vendedor TO service_role;

--
-- Name: TABLE vw_resumo_diario_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_resumo_diario_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_resumo_diario_vendedor TO service_role;

--
-- Name: TABLE vw_risco_inativacao; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_risco_inativacao TO authenticated;
GRANT ALL ON TABLE public.vw_risco_inativacao TO service_role;

--
-- Name: TABLE vw_satisfaction_trend; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_satisfaction_trend TO authenticated;
GRANT ALL ON TABLE public.vw_satisfaction_trend TO service_role;

--
-- Name: TABLE vw_sdr_closer_atual; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_sdr_closer_atual TO authenticated;
GRANT ALL ON TABLE public.vw_sdr_closer_atual TO service_role;

--
-- Name: TABLE vw_sdr_qtd_closers; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_sdr_qtd_closers TO authenticated;
GRANT ALL ON TABLE public.vw_sdr_qtd_closers TO service_role;

--
-- Name: TABLE vw_search_contacts; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_search_contacts TO authenticated;
GRANT ALL ON TABLE public.vw_search_contacts TO service_role;

--
-- Name: TABLE vw_singu_automation_dashboard; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_automation_dashboard TO authenticated;
GRANT ALL ON TABLE public.vw_singu_automation_dashboard TO service_role;

--
-- Name: TABLE vw_singu_communication_intel; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_communication_intel TO authenticated;
GRANT ALL ON TABLE public.vw_singu_communication_intel TO service_role;

--
-- Name: TABLE vw_singu_contact_360; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_contact_360 TO authenticated;
GRANT ALL ON TABLE public.vw_singu_contact_360 TO service_role;

--
-- Name: TABLE vw_singu_disc_dashboard; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_disc_dashboard TO authenticated;
GRANT ALL ON TABLE public.vw_singu_disc_dashboard TO service_role;

--
-- Name: TABLE vw_singu_emotional_trend; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_emotional_trend TO authenticated;
GRANT ALL ON TABLE public.vw_singu_emotional_trend TO service_role;

--
-- Name: TABLE vw_singu_lux_status; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_lux_status TO authenticated;
GRANT ALL ON TABLE public.vw_singu_lux_status TO service_role;

--
-- Name: TABLE vw_singu_rapport_intel; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_rapport_intel TO authenticated;
GRANT ALL ON TABLE public.vw_singu_rapport_intel TO service_role;

--
-- Name: TABLE vw_singu_readiness; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_readiness TO authenticated;
GRANT ALL ON TABLE public.vw_singu_readiness TO service_role;

--
-- Name: TABLE vw_singu_usage_kpis; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_singu_usage_kpis TO authenticated;
GRANT ALL ON TABLE public.vw_singu_usage_kpis TO service_role;

--
-- Name: TABLE vw_status_clientes; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_status_clientes TO authenticated;
GRANT ALL ON TABLE public.vw_status_clientes TO service_role;

--
-- Name: TABLE vw_timeline_cliente; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_timeline_cliente TO authenticated;
GRANT ALL ON TABLE public.vw_timeline_cliente TO service_role;

--
-- Name: TABLE vw_timeline_empresa; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_timeline_empresa TO authenticated;
GRANT ALL ON TABLE public.vw_timeline_empresa TO service_role;

--
-- Name: TABLE vw_todays_reminders; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_todays_reminders TO authenticated;
GRANT ALL ON TABLE public.vw_todays_reminders TO service_role;

--
-- Name: TABLE vw_top_clientes_vendedor; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_top_clientes_vendedor TO authenticated;
GRANT ALL ON TABLE public.vw_top_clientes_vendedor TO service_role;

--
-- Name: TABLE vw_ultimo_inativador; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_ultimo_inativador TO authenticated;
GRANT ALL ON TABLE public.vw_ultimo_inativador TO service_role;

--
-- Name: TABLE vw_workspace_overview; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,MAINTAIN ON TABLE public.vw_workspace_overview TO authenticated;
GRANT ALL ON TABLE public.vw_workspace_overview TO service_role;

--
-- Name: TABLE webhook_logs; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.webhook_logs TO authenticated;
GRANT ALL ON TABLE public.webhook_logs TO service_role;

--
-- Name: TABLE webhooks; Type: ACL; Schema: public; Owner: -
--

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.webhooks TO authenticated;
GRANT ALL ON TABLE public.webhooks TO service_role;

--
-- PostgreSQL database dump complete
--

\unrestrict 4jgdlfRDtvbv6gotsIKn80g2bLPCa5hDlDkEF9PJdyVnDbAmYG578Lsz3ylUQfJ

