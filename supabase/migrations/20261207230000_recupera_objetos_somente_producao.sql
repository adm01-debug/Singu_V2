-- Objetos que existem em PRODUCAO e nao eram reproduziveis por nenhuma migration.
--
-- CAUSA (auditoria de 2026-12-08: replay completo de 1224 migrations contra
-- supabase/postgres:17.6.1.100, comparado com o catalogo real de producao)
--   Das 209 tabelas/views que `src/` e `supabase/functions/` leem, 7 nao
--   existem no banco vazio montado pelo repo. Das 97 RPCs que o app chama por
--   `.rpc()`, 24 nao existiam no replay. Consequencia: um ambiente novo (ou um
--   restore real) subia com telas quebradas em producao funcionando — o schema
--   vive so no banco vivo.
--
-- O QUE ESTA AQUI (closure de dependencia fechada, sem objeto de fora)
--   Tabelas (10): contact_communication_style, contact_eq_scores,
--     customer_events, customer_health_scores, disc_assessments,
--     rapport_score_history, shared_interests, trigger_types,
--     user_contacts_link, vak_profiles.
--   Views (7): vw_carteira_vendedores, vw_churn_risk_ranking,
--     vw_communication_dashboard, vw_rodizio_bloqueios,
--     vw_rodizio_carga_closers, vw_rodizio_carga_sdrs, vw_rodizio_kpis.
--   Funcoes (24) chamadas pelo app: calculate_all_rfm, calculate_closing_score,
--     get_bottleneck_analysis, get_churn_analysis, get_commission_dashboard,
--     get_companies_without_cnpj, get_customer_concentration, get_executive_kpis,
--     get_funnel_leakage_analysis, get_inactive_companies,
--     get_lead_grade_distribution, get_leads_by_score, get_low_touch_customers,
--     get_month_closing_projection, get_orphan_contacts, get_pareto_customers,
--     get_reactivation_candidates, get_revenue_forecast, get_stale_companies,
--     get_team_quota_status, get_territories, get_territory_performance,
--     get_top_companies_by_interactions, log_audit.
--
-- SEGURANCA
--   As 24 funcoes sao SECURITY INVOKER com `SET search_path TO public` (medido
--   em pg_proc.prosecdef/proconfig) e o EXECUTE e revogado de public/anon,
--   mantido para authenticated e service_role — igual ao ACL medido. As 10
--   tabelas sobem com RLS habilitada e as policies vieram do mesmo dump.
--
-- IDEMPOTENCIA
--   O bloco de relacoes so executa quando `customer_health_scores` ainda nao
--   existe; em producao todos os 17 objetos ja estao la, entao a migration
--   registra o estado sem tocar em nada. As funcoes e os grants usam
--   CREATE OR REPLACE e guarda por to_regprocedure.
--
-- ROLLBACK: nao se aplica (os objetos ja existem em producao; aqui so passam a
-- ser reproduziveis). Para reverter num banco novo, drop os 7 views, as 10
-- tabelas e as 24 funcoes na ordem inversa.

-- ============================ RELACOES ============================
DO $mig$
BEGIN
  IF to_regclass('public.customer_health_scores') IS NULL
     AND to_regclass('public.vak_profiles') IS NULL
     AND to_regclass('public.vw_rodizio_kpis') IS NULL THEN
    EXECUTE $ddl$
-- PostgreSQL database dump


-- Dumped from database version 17.6
-- Dumped by pg_dump version 17.6




-- Name: contact_communication_style; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.contact_communication_style (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    pace character varying(20),
    tone character varying(20),
    detail_preference character varying(20),
    decision_style character varying(30),
    prefers_data boolean DEFAULT false,
    prefers_stories boolean DEFAULT false,
    prefers_visuals boolean DEFAULT false,
    frequent_words text[],
    favorite_expressions text[],
    engagement_triggers text[],
    disengagement_triggers text[],
    mirroring_tips text[],
    confidence_level numeric(5,2) DEFAULT 50,
    analyzed_at timestamp with time zone DEFAULT now(),
    is_current boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);


-- Name: contact_eq_scores; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.contact_eq_scores (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    eq_score integer,
    eq_level character varying(20),
    self_awareness_score integer,
    self_management_score integer,
    social_awareness_score integer,
    relationship_management_score integer,
    communication_style character varying(50),
    preferred_approach text,
    emotional_stability numeric(5,2),
    empathy_level numeric(5,2),
    adaptability numeric(5,2),
    stress_tolerance numeric(5,2),
    sales_implications text[],
    recommended_techniques text[],
    avoid_techniques text[],
    confidence_level numeric(5,2) DEFAULT 50,
    data_points_count integer DEFAULT 0,
    assessed_at timestamp with time zone DEFAULT now(),
    is_current boolean DEFAULT true,
    notes text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT contact_eq_scores_eq_score_check CHECK (((eq_score >= 0) AND (eq_score <= 100))),
    CONSTRAINT contact_eq_scores_relationship_management_score_check CHECK (((relationship_management_score >= 0) AND (relationship_management_score <= 100))),
    CONSTRAINT contact_eq_scores_self_awareness_score_check CHECK (((self_awareness_score >= 0) AND (self_awareness_score <= 100))),
    CONSTRAINT contact_eq_scores_self_management_score_check CHECK (((self_management_score >= 0) AND (self_management_score <= 100))),
    CONSTRAINT contact_eq_scores_social_awareness_score_check CHECK (((social_awareness_score >= 0) AND (social_awareness_score <= 100)))
);


-- Name: customer_events; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.customer_events (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    customer_id uuid NOT NULL,
    data_evento date NOT NULL,
    vendedor_id integer,
    executado_por_id integer,
    motivo text,
    observacoes text,
    dados_extras jsonb,
    created_at timestamp with time zone DEFAULT now(),
    company_id uuid,
    vendedor_nome text,
    executado_por_nome text,
    evento_tipo text
);


-- Name: customer_health_scores; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.customer_health_scores (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    company_id uuid,
    score_date date DEFAULT CURRENT_DATE,
    health_score integer DEFAULT 0,
    engagement_level text,
    satisfaction_score integer,
    product_usage_score integer,
    relationship_score integer,
    payment_score integer,
    risk_factors jsonb DEFAULT '[]'::jsonb,
    opportunities jsonb DEFAULT '[]'::jsonb,
    recommended_actions jsonb DEFAULT '[]'::jsonb,
    created_at timestamp with time zone DEFAULT now()
);


-- Name: disc_assessments; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.disc_assessments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    contact_id uuid NOT NULL,
    d_score integer NOT NULL,
    i_score integer NOT NULL,
    s_score integer NOT NULL,
    c_score integer NOT NULL,
    primary_profile text NOT NULL,
    secondary_profile text,
    combined_profile text,
    confidence numeric(3,2) NOT NULL,
    assessment_method text NOT NULL,
    raw_data jsonb DEFAULT '{}'::jsonb,
    interactions_analyzed integer DEFAULT 0,
    notes text,
    is_current boolean DEFAULT true,
    validated_by uuid,
    validated_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT disc_assessments_assessment_method_check CHECK ((assessment_method = ANY (ARRAY['questionnaire'::text, 'ai_analysis'::text, 'manual'::text, 'imported'::text, 'hybrid'::text]))),
    CONSTRAINT disc_assessments_c_score_check CHECK (((c_score >= 0) AND (c_score <= 100))),
    CONSTRAINT disc_assessments_confidence_check CHECK (((confidence >= (0)::numeric) AND (confidence <= (1)::numeric))),
    CONSTRAINT disc_assessments_d_score_check CHECK (((d_score >= 0) AND (d_score <= 100))),
    CONSTRAINT disc_assessments_i_score_check CHECK (((i_score >= 0) AND (i_score <= 100))),
    CONSTRAINT disc_assessments_primary_profile_check CHECK ((primary_profile = ANY (ARRAY['D'::text, 'I'::text, 'S'::text, 'C'::text]))),
    CONSTRAINT disc_assessments_s_score_check CHECK (((s_score >= 0) AND (s_score <= 100))),
    CONSTRAINT disc_assessments_secondary_profile_check CHECK ((secondary_profile = ANY (ARRAY['D'::text, 'I'::text, 'S'::text, 'C'::text])))
);


-- Name: rapport_score_history; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.rapport_score_history (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    rapport_score integer,
    rapport_level character varying(20),
    trust_level integer,
    comfort_level integer,
    engagement_level integer,
    mutual_understanding integer,
    positive_indicators text[],
    negative_indicators text[],
    improvement_suggestions text[],
    assessed_at timestamp with time zone DEFAULT now(),
    is_current boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT rapport_score_history_rapport_score_check CHECK (((rapport_score >= 0) AND (rapport_score <= 100)))
);


-- Name: shared_interests; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.shared_interests (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    contact_id uuid NOT NULL,
    user_id uuid,
    interest_category character varying(100),
    interest_name character varying(255),
    interest_details text,
    source character varying(50),
    discovered_at timestamp with time zone DEFAULT now(),
    rapport_value character varying(20) DEFAULT 'medium'::character varying,
    times_mentioned integer DEFAULT 0,
    last_mentioned_at timestamp with time zone,
    conversation_starters text[],
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now()
);


-- Name: trigger_types; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.trigger_types (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    name_pt text,
    description text,
    description_pt text,
    category text,
    examples text[] DEFAULT '{}'::text[],
    examples_pt text[] DEFAULT '{}'::text[],
    message_templates jsonb DEFAULT '[]'::jsonb,
    effective_for_disc text[] DEFAULT '{}'::text[],
    avoid_for_disc text[] DEFAULT '{}'::text[],
    use_cases text[] DEFAULT '{}'::text[],
    default_intensity integer DEFAULT 3,
    is_active boolean DEFAULT true,
    sort_order integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT trigger_types_category_check CHECK ((category = ANY (ARRAY['urgency'::text, 'social'::text, 'authority'::text, 'reciprocity'::text, 'commitment'::text, 'liking'::text, 'emotion'::text, 'logic'::text, 'value'::text]))),
    CONSTRAINT trigger_types_default_intensity_check CHECK (((default_intensity >= 1) AND (default_intensity <= 5)))
);


-- Name: user_contacts_link; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.user_contacts_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    permission text DEFAULT 'view'::text,
    shared_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT user_contacts_link_permission_check CHECK ((permission = ANY (ARRAY['view'::text, 'edit'::text, 'admin'::text])))
);


-- Name: vak_profiles; Type: TABLE; Schema: public; Owner: -

CREATE TABLE public.vak_profiles (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid,
    contact_id uuid NOT NULL,
    visual_score integer DEFAULT 0,
    auditory_score integer DEFAULT 0,
    kinesthetic_score integer DEFAULT 0,
    digital_score integer DEFAULT 0,
    primary_modality text,
    secondary_modality text,
    confidence numeric(3,2),
    signals_detected jsonb DEFAULT '[]'::jsonb,
    communication_tips jsonb DEFAULT '{}'::jsonb,
    interactions_analyzed integer DEFAULT 0,
    analyzed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT vak_profiles_auditory_score_check CHECK (((auditory_score >= 0) AND (auditory_score <= 100))),
    CONSTRAINT vak_profiles_confidence_check CHECK (((confidence >= (0)::numeric) AND (confidence <= (1)::numeric))),
    CONSTRAINT vak_profiles_digital_score_check CHECK (((digital_score >= 0) AND (digital_score <= 100))),
    CONSTRAINT vak_profiles_kinesthetic_score_check CHECK (((kinesthetic_score >= 0) AND (kinesthetic_score <= 100))),
    CONSTRAINT vak_profiles_primary_modality_check CHECK ((primary_modality = ANY (ARRAY['visual'::text, 'auditory'::text, 'kinesthetic'::text, 'digital'::text]))),
    CONSTRAINT vak_profiles_secondary_modality_check CHECK ((secondary_modality = ANY (ARRAY['visual'::text, 'auditory'::text, 'kinesthetic'::text, 'digital'::text]))),
    CONSTRAINT vak_profiles_visual_score_check CHECK (((visual_score >= 0) AND (visual_score <= 100)))
);


-- Name: vw_carteira_vendedores; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_carteira_vendedores WITH (security_invoker='true') AS
 SELECT cu.vendedor_id,
    u.name AS vendedor_nome,
    count(*) AS total_clientes,
    sum(
        CASE
            WHEN (cu.cliente_ativado AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS clientes_ativos,
    sum(
        CASE
            WHEN ((NOT cu.cliente_ativado) AND cu.ja_comprou) THEN 1
            ELSE 0
        END) AS ex_clientes,
    sum(
        CASE
            WHEN (NOT cu.ja_comprou) THEN 1
            ELSE 0
        END) AS prospects
   FROM (public.customers cu
     JOIN public.users u ON ((cu.vendedor_id = u.id)))
  WHERE (cu.vendedor_id IS NOT NULL)
  GROUP BY cu.vendedor_id, u.name
  ORDER BY (count(*)) DESC;


-- Name: vw_churn_risk_ranking; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_churn_risk_ranking WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    ( SELECT ce.email
           FROM public.contact_emails ce
          WHERE ((ce.contact_id = c.id) AND (ce.is_primary = true))
         LIMIT 1) AS email,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    co.ramo_atividade AS segment,
    p.full_name AS owner_name,
    cp.churn_probability,
    cp.confidence_level,
    cp.risk_level,
    cp.risk_factors,
    cp.recommended_actions,
    rank() OVER (ORDER BY cp.churn_probability DESC NULLS LAST) AS churn_ranking,
    c.relationship_score,
    ( SELECT count(*) AS count
           FROM public.interactions i
          WHERE ((i.contact_id = c.id) AND (i.created_at > (now() - '30 days'::interval)))) AS interactions_30d,
    ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)) AS last_interaction,
    (EXTRACT(day FROM (now() - ( SELECT max(i.created_at) AS max
           FROM public.interactions i
          WHERE (i.contact_id = c.id)))))::integer AS days_since_contact,
        CASE
            WHEN (cp.churn_probability >= (80)::numeric) THEN '🚨 CRÍTICO: Ação imediata necessária!'::text
            WHEN (cp.churn_probability >= (60)::numeric) THEN '⚠️ ALTO: Risco elevado de perda'::text
            WHEN (cp.churn_probability >= (40)::numeric) THEN '⚡ MÉDIO: Monitorar de perto'::text
            ELSE '✅ BAIXO: Cliente estável'::text
        END AS alert_message
   FROM ((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.user_contacts_link ucl ON ((c.id = ucl.contact_id)))
     LEFT JOIN public.profiles p ON ((ucl.user_id = p.id)))
     LEFT JOIN public.churn_predictions cp ON (((c.id = cp.contact_id) AND (cp.is_current = true))))
  WHERE (cp.churn_probability IS NOT NULL)
  ORDER BY cp.churn_probability DESC;


-- Name: vw_communication_dashboard; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_communication_dashboard WITH (security_invoker='true') AS
 SELECT c.id AS contact_id,
    COALESCE(c.full_name, ((c.first_name || ' '::text) || c.last_name)) AS contact_name,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    da.primary_profile AS disc_type,
    vp.primary_modality AS vak_type,
    eq.eq_level,
    ccs.pace,
    ccs.tone,
    ccs.decision_style,
    rsh.rapport_score,
    rsh.rapport_level,
    ( SELECT count(*) AS count
           FROM public.shared_interests si
          WHERE ((si.contact_id = c.id) AND (si.is_active = true))) AS interests_count,
        CASE
            WHEN (da.primary_profile = 'D'::text) THEN 'Direto, focado em resultados'::text
            WHEN (da.primary_profile = 'I'::text) THEN 'Entusiasta, social'::text
            WHEN (da.primary_profile = 'S'::text) THEN 'Paciente, construa confiança'::text
            WHEN (da.primary_profile = 'C'::text) THEN 'Detalhado, dados e fatos'::text
            ELSE 'Adaptar conforme resposta'::text
        END AS approach_summary,
        CASE
            WHEN ((rsh.rapport_level)::text = ANY (ARRAY[('weak'::character varying)::text, ('none'::character varying)::text])) THEN '🎯 Priorizar rapport'::text
            WHEN ((eq.eq_level)::text = 'very_low'::text) THEN '⚠️ Comunicação cuidadosa'::text
            WHEN ((ccs.pace)::text = 'fast'::text) THEN '⚡ Ser objetivo'::text
            ELSE '✅ Seguir perfil'::text
        END AS communication_action
   FROM ((((((public.contacts c
     LEFT JOIN public.companies co ON ((c.company_id = co.id)))
     LEFT JOIN public.disc_assessments da ON (((c.id = da.contact_id) AND (da.is_current = true))))
     LEFT JOIN public.vak_profiles vp ON ((c.id = vp.contact_id)))
     LEFT JOIN public.contact_eq_scores eq ON (((c.id = eq.contact_id) AND (eq.is_current = true))))
     LEFT JOIN public.contact_communication_style ccs ON (((c.id = ccs.contact_id) AND (ccs.is_current = true))))
     LEFT JOIN public.rapport_score_history rsh ON (((c.id = rsh.contact_id) AND (rsh.is_current = true))))
  ORDER BY rsh.rapport_score NULLS FIRST;


-- Name: vw_rodizio_bloqueios; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_rodizio_bloqueios WITH (security_invoker='true') AS
 SELECT s.customer_id,
    c.company_id,
    co.nome_crm AS company_nome,
    c.vendedor_id,
    c.vendedor_nome,
    s.bloqueado_ate,
    s.bloqueio_motivo,
    s.bloqueado_por_id,
    ub.name AS bloqueado_por_nome,
    s.bloqueio_aprovado_por_id,
    ua.name AS aprovado_por_nome,
        CASE
            WHEN (s.bloqueado_ate IS NULL) THEN 'NENHUM'::text
            WHEN (s.bloqueado_ate < CURRENT_DATE) THEN 'EXPIRADO'::text
            WHEN (s.bloqueio_aprovado_por_id IS NULL) THEN 'PENDENTE_APROVACAO'::text
            ELSE 'ATIVO'::text
        END AS status
   FROM ((((public.customer_rotation_state s
     JOIN public.customers c ON (((c.id = s.customer_id) AND (c.deleted_at IS NULL))))
     JOIN public.companies co ON ((co.id = c.company_id)))
     LEFT JOIN public.users ub ON ((ub.id = s.bloqueado_por_id)))
     LEFT JOIN public.users ua ON ((ua.id = s.bloqueio_aprovado_por_id)))
  WHERE (s.bloqueado_ate IS NOT NULL)
  ORDER BY s.bloqueado_ate DESC;


-- Name: vw_rodizio_carga_closers; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_rodizio_carga_closers WITH (security_invoker='true') AS
 SELECT u.id AS closer_id,
    u.name AS closer_nome,
    u.is_active,
    u.ordem_rodizio,
    u.capacidade_max,
    u.afastado_ate,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)) AS total_ativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'INATIVO'::text)) AS total_inativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'BLOQUEADO'::text)) AS total_bloqueado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'POOL_FRIO'::text)) AS total_pool_frio,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = ANY (ARRAY['NAO_ATIVADO'::text, 'INATIVO'::text]))) AS carga_atual,
    count(c.id) AS total_carteira
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.vendedor_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_closer
  GROUP BY u.id, u.name, u.is_active, u.ordem_rodizio, u.capacidade_max, u.afastado_ate
  ORDER BY u.ordem_rodizio;


-- Name: vw_rodizio_carga_sdrs; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_rodizio_carga_sdrs WITH (security_invoker='true') AS
 SELECT u.id AS sdr_id,
    u.name AS sdr_nome,
    u.is_active,
    u.ordem_rodizio,
    u.capacidade_max,
    u.afastado_ate,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) AS total_carteira
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.sdr_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_sdr
  GROUP BY u.id, u.name, u.is_active, u.ordem_rodizio, u.capacidade_max, u.afastado_ate
  ORDER BY u.ordem_rodizio;


-- Name: vw_rodizio_kpis; Type: VIEW; Schema: public; Owner: -

CREATE VIEW public.vw_rodizio_kpis WITH (security_invoker='true') AS
 SELECT u.id AS closer_id,
    u.name AS closer_nome,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)) AS total_ativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'NAO_ATIVADO'::text)) AS total_nao_ativado,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'INATIVO'::text)) AS total_inativo,
    count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'POOL_FRIO'::text)) AS total_pool_frio,
    round(((100.0 * (count(c.id) FILTER (WHERE (COALESCE(crs.segmento, 'NAO_ATIVADO'::text) = 'ATIVO'::text)))::numeric) / (NULLIF(count(c.id), 0))::numeric), 1) AS taxa_ativacao_pct,
    ( SELECT count(*) AS count
           FROM public.customer_events ev
          WHERE ((ev.evento_tipo = 'RODIZIO_BLOQUEIO'::text) AND (ev.vendedor_id = u.id) AND (ev.data_evento >= date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone)))) AS bloqueios_mes,
    ( SELECT count(*) AS count
           FROM public.customer_ownership_history h
          WHERE ((h.vendedor_id = u.id) AND (h.data_inicio >= (CURRENT_DATE - 30)))) AS clientes_recebidos_30d,
    ( SELECT count(*) AS count
           FROM (public.customer_purchases p
             JOIN public.customer_ownership_history h ON (((h.customer_id = p.customer_id) AND (h.vendedor_id = u.id))))
          WHERE ((p.vendedor_credito_id = u.id) AND (p.data_pedido >= h.data_inicio) AND (h.data_fim IS NULL))) AS vendas_pos_rotacao
   FROM ((public.users u
     LEFT JOIN public.customers c ON (((c.vendedor_id = u.id) AND (c.deleted_at IS NULL))))
     LEFT JOIN public.customer_rotation_state crs ON ((crs.customer_id = c.id)))
  WHERE u.participa_rodizio_closer
  GROUP BY u.id, u.name, u.ordem_rodizio
  ORDER BY u.ordem_rodizio;


-- Name: contact_communication_style contact_communication_style_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_communication_style
    ADD CONSTRAINT contact_communication_style_pkey PRIMARY KEY (id);


-- Name: contact_eq_scores contact_eq_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_eq_scores
    ADD CONSTRAINT contact_eq_scores_pkey PRIMARY KEY (id);


-- Name: customer_events customer_events_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_events
    ADD CONSTRAINT customer_events_pkey PRIMARY KEY (id);


-- Name: customer_health_scores customer_health_scores_company_id_score_date_key; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_health_scores
    ADD CONSTRAINT customer_health_scores_company_id_score_date_key UNIQUE (company_id, score_date);


-- Name: customer_health_scores customer_health_scores_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_health_scores
    ADD CONSTRAINT customer_health_scores_pkey PRIMARY KEY (id);


-- Name: disc_assessments disc_assessments_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.disc_assessments
    ADD CONSTRAINT disc_assessments_pkey PRIMARY KEY (id);


-- Name: rapport_score_history rapport_score_history_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.rapport_score_history
    ADD CONSTRAINT rapport_score_history_pkey PRIMARY KEY (id);


-- Name: shared_interests shared_interests_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.shared_interests
    ADD CONSTRAINT shared_interests_pkey PRIMARY KEY (id);


-- Name: trigger_types trigger_types_code_key; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.trigger_types
    ADD CONSTRAINT trigger_types_code_key UNIQUE (code);


-- Name: trigger_types trigger_types_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.trigger_types
    ADD CONSTRAINT trigger_types_pkey PRIMARY KEY (id);


-- Name: user_contacts_link user_contacts_link_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.user_contacts_link
    ADD CONSTRAINT user_contacts_link_pkey PRIMARY KEY (id);


-- Name: user_contacts_link user_contacts_link_user_id_contact_id_key; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.user_contacts_link
    ADD CONSTRAINT user_contacts_link_user_id_contact_id_key UNIQUE (user_id, contact_id);


-- Name: vak_profiles vak_profiles_pkey; Type: CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.vak_profiles
    ADD CONSTRAINT vak_profiles_pkey PRIMARY KEY (id);


-- Name: idx_customer_events_executado_por_id; Type: INDEX; Schema: public; Owner: -

CREATE INDEX idx_customer_events_executado_por_id ON public.customer_events USING btree (executado_por_id);


-- Name: idx_customer_events_vendedor_id; Type: INDEX; Schema: public; Owner: -

CREATE INDEX idx_customer_events_vendedor_id ON public.customer_events USING btree (vendedor_id);


-- Name: idx_customer_health_scores_company_id; Type: INDEX; Schema: public; Owner: -

CREATE INDEX idx_customer_health_scores_company_id ON public.customer_health_scores USING btree (company_id);


-- Name: idx_events_company; Type: INDEX; Schema: public; Owner: -

CREATE INDEX idx_events_company ON public.customer_events USING btree (company_id);


-- Name: idx_events_customer; Type: INDEX; Schema: public; Owner: -

CREATE INDEX idx_events_customer ON public.customer_events USING btree (customer_id);


-- Name: idx_vak_unique; Type: INDEX; Schema: public; Owner: -

CREATE UNIQUE INDEX idx_vak_unique ON public.vak_profiles USING btree (contact_id);


-- Name: contact_communication_style set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_communication_style FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: contact_eq_scores set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_eq_scores FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: disc_assessments set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.disc_assessments FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: rapport_score_history set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.rapport_score_history FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: shared_interests set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.shared_interests FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: vak_profiles set_owner_from_contact; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.vak_profiles FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();


-- Name: trigger_types set_updated_at; Type: TRIGGER; Schema: public; Owner: -

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.trigger_types FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();


-- Name: contact_communication_style contact_communication_style_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_communication_style
    ADD CONSTRAINT contact_communication_style_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: contact_communication_style contact_communication_style_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_communication_style
    ADD CONSTRAINT contact_communication_style_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);


-- Name: contact_eq_scores contact_eq_scores_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_eq_scores
    ADD CONSTRAINT contact_eq_scores_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: contact_eq_scores contact_eq_scores_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.contact_eq_scores
    ADD CONSTRAINT contact_eq_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);


-- Name: customer_events customer_events_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_events
    ADD CONSTRAINT customer_events_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);


-- Name: customer_events customer_events_customer_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_events
    ADD CONSTRAINT customer_events_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;


-- Name: customer_events customer_events_executado_por_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_events
    ADD CONSTRAINT customer_events_executado_por_id_fkey FOREIGN KEY (executado_por_id) REFERENCES public.users(id);


-- Name: customer_events customer_events_vendedor_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_events
    ADD CONSTRAINT customer_events_vendedor_id_fkey FOREIGN KEY (vendedor_id) REFERENCES public.users(id);


-- Name: customer_health_scores customer_health_scores_company_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.customer_health_scores
    ADD CONSTRAINT customer_health_scores_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id) ON DELETE CASCADE;


-- Name: disc_assessments disc_assessments_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.disc_assessments
    ADD CONSTRAINT disc_assessments_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: disc_assessments disc_assessments_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.disc_assessments
    ADD CONSTRAINT disc_assessments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


-- Name: disc_assessments disc_assessments_validated_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.disc_assessments
    ADD CONSTRAINT disc_assessments_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES public.profiles(id);


-- Name: rapport_score_history rapport_score_history_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.rapport_score_history
    ADD CONSTRAINT rapport_score_history_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: rapport_score_history rapport_score_history_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.rapport_score_history
    ADD CONSTRAINT rapport_score_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);


-- Name: shared_interests shared_interests_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.shared_interests
    ADD CONSTRAINT shared_interests_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: shared_interests shared_interests_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.shared_interests
    ADD CONSTRAINT shared_interests_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);


-- Name: user_contacts_link user_contacts_link_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.user_contacts_link
    ADD CONSTRAINT user_contacts_link_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: user_contacts_link user_contacts_link_shared_by_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.user_contacts_link
    ADD CONSTRAINT user_contacts_link_shared_by_fkey FOREIGN KEY (shared_by) REFERENCES public.profiles(id);


-- Name: user_contacts_link user_contacts_link_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.user_contacts_link
    ADD CONSTRAINT user_contacts_link_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


-- Name: vak_profiles vak_profiles_contact_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.vak_profiles
    ADD CONSTRAINT vak_profiles_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;


-- Name: vak_profiles vak_profiles_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -

ALTER TABLE ONLY public.vak_profiles
    ADD CONSTRAINT vak_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;


-- Name: contact_communication_style; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.contact_communication_style ENABLE ROW LEVEL SECURITY;

-- Name: contact_communication_style contact_communication_style_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY contact_communication_style_owner_access ON public.contact_communication_style TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: contact_eq_scores; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.contact_eq_scores ENABLE ROW LEVEL SECURITY;

-- Name: contact_eq_scores contact_eq_scores_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY contact_eq_scores_owner_access ON public.contact_eq_scores TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: customer_events; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.customer_events ENABLE ROW LEVEL SECURITY;

-- Name: customer_events customer_events_admin_mfa_insert; Type: POLICY; Schema: public; Owner: -

CREATE POLICY customer_events_admin_mfa_insert ON public.customer_events FOR INSERT TO authenticated WITH CHECK ((( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text)));


-- Name: customer_events customer_events_gestor_select; Type: POLICY; Schema: public; Owner: -

CREATE POLICY customer_events_gestor_select ON public.customer_events FOR SELECT TO authenticated USING (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'manager'::public.app_role) AS has_role));


-- Name: customer_events customer_events_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -

CREATE POLICY customer_events_owner_or_admin_mfa_select ON public.customer_events FOR SELECT TO authenticated USING (((((customer_id IS NOT NULL) OR (company_id IS NOT NULL)) AND ((customer_id IS NULL) OR (EXISTS ( SELECT 1
   FROM (public.customers cu
     JOIN public.companies co ON ((co.id = cu.company_id)))
  WHERE ((cu.id = customer_events.customer_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid)))))) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1
   FROM public.companies co
  WHERE ((co.id = customer_events.company_id) AND (co.deleted_at IS NULL) AND (co.user_id = ( SELECT auth.uid() AS uid))))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));


-- Name: customer_events customer_events_select_admin; Type: POLICY; Schema: public; Owner: -

CREATE POLICY customer_events_select_admin ON public.customer_events FOR SELECT TO authenticated USING (public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role));


-- Name: customer_health_scores; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.customer_health_scores ENABLE ROW LEVEL SECURITY;

-- Name: customer_health_scores customer_health_scores_owner_or_admin_mfa_select; Type: POLICY; Schema: public; Owner: -

CREATE POLICY customer_health_scores_owner_or_admin_mfa_select ON public.customer_health_scores FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = customer_health_scores.company_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(( SELECT auth.uid() AS uid), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))));


-- Name: disc_assessments; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.disc_assessments ENABLE ROW LEVEL SECURITY;

-- Name: disc_assessments disc_assessments_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY disc_assessments_owner_access ON public.disc_assessments TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: rapport_score_history; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.rapport_score_history ENABLE ROW LEVEL SECURITY;

-- Name: rapport_score_history rapport_score_history_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY rapport_score_history_owner_access ON public.rapport_score_history TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: customer_events service_full; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_full ON public.customer_events TO service_role USING (true) WITH CHECK (true);


-- Name: contact_communication_style service_role_full_contact_communication_style; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_contact_communication_style ON public.contact_communication_style TO service_role USING (true) WITH CHECK (true);


-- Name: contact_eq_scores service_role_full_contact_eq_scores; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_contact_eq_scores ON public.contact_eq_scores TO service_role USING (true) WITH CHECK (true);


-- Name: disc_assessments service_role_full_disc_assessments; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_disc_assessments ON public.disc_assessments TO service_role USING (true) WITH CHECK (true);


-- Name: rapport_score_history service_role_full_rapport_score_history; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_rapport_score_history ON public.rapport_score_history TO service_role USING (true) WITH CHECK (true);


-- Name: shared_interests service_role_full_shared_interests; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_shared_interests ON public.shared_interests TO service_role USING (true) WITH CHECK (true);


-- Name: user_contacts_link service_role_full_user_contacts_link; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_user_contacts_link ON public.user_contacts_link TO service_role USING (true) WITH CHECK (true);


-- Name: vak_profiles service_role_full_vak_profiles; Type: POLICY; Schema: public; Owner: -

CREATE POLICY service_role_full_vak_profiles ON public.vak_profiles TO service_role USING (true) WITH CHECK (true);


-- Name: shared_interests; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.shared_interests ENABLE ROW LEVEL SECURITY;

-- Name: shared_interests shared_interests_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY shared_interests_owner_access ON public.shared_interests TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: trigger_types; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.trigger_types ENABLE ROW LEVEL SECURITY;

-- Name: trigger_types trigger_types_delete; Type: POLICY; Schema: public; Owner: -

CREATE POLICY trigger_types_delete ON public.trigger_types FOR DELETE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));


-- Name: trigger_types trigger_types_insert; Type: POLICY; Schema: public; Owner: -

CREATE POLICY trigger_types_insert ON public.trigger_types FOR INSERT TO authenticated WITH CHECK ((( SELECT auth.uid() AS uid) IS NOT NULL));


-- Name: trigger_types trigger_types_select; Type: POLICY; Schema: public; Owner: -

CREATE POLICY trigger_types_select ON public.trigger_types FOR SELECT TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));


-- Name: trigger_types trigger_types_update; Type: POLICY; Schema: public; Owner: -

CREATE POLICY trigger_types_update ON public.trigger_types FOR UPDATE TO authenticated USING ((( SELECT auth.uid() AS uid) IS NOT NULL));


-- Name: user_contacts_link; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.user_contacts_link ENABLE ROW LEVEL SECURITY;

-- Name: user_contacts_link user_contacts_link_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY user_contacts_link_owner_access ON public.user_contacts_link TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid))) WITH CHECK ((user_id = ( SELECT auth.uid() AS uid)));


-- Name: vak_profiles; Type: ROW SECURITY; Schema: public; Owner: -

ALTER TABLE public.vak_profiles ENABLE ROW LEVEL SECURITY;

-- Name: vak_profiles vak_profiles_owner_access; Type: POLICY; Schema: public; Owner: -

CREATE POLICY vak_profiles_owner_access ON public.vak_profiles TO authenticated USING ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid))))) WITH CHECK ((contact_id IN ( SELECT c.id
   FROM public.contacts c
  WHERE (c.user_id = ( SELECT auth.uid() AS uid)))));


-- Name: TABLE contact_communication_style; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.contact_communication_style TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_communication_style TO authenticated;


-- Name: TABLE contact_eq_scores; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.contact_eq_scores TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.contact_eq_scores TO authenticated;


-- Name: TABLE customer_events; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.customer_events TO authenticated;
GRANT ALL ON TABLE public.customer_events TO service_role;


-- Name: TABLE customer_health_scores; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.customer_health_scores TO authenticated;
GRANT ALL ON TABLE public.customer_health_scores TO service_role;


-- Name: TABLE disc_assessments; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.disc_assessments TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.disc_assessments TO authenticated;


-- Name: TABLE rapport_score_history; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.rapport_score_history TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.rapport_score_history TO authenticated;


-- Name: TABLE shared_interests; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.shared_interests TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.shared_interests TO authenticated;


-- Name: TABLE trigger_types; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.trigger_types TO authenticated;
GRANT ALL ON TABLE public.trigger_types TO service_role;


-- Name: TABLE user_contacts_link; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.user_contacts_link TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.user_contacts_link TO authenticated;


-- Name: TABLE vak_profiles; Type: ACL; Schema: public; Owner: -

GRANT ALL ON TABLE public.vak_profiles TO service_role;
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.vak_profiles TO authenticated;


-- Name: TABLE vw_carteira_vendedores; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_carteira_vendedores TO authenticated;
GRANT ALL ON TABLE public.vw_carteira_vendedores TO service_role;


-- Name: TABLE vw_churn_risk_ranking; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_churn_risk_ranking TO authenticated;
GRANT ALL ON TABLE public.vw_churn_risk_ranking TO service_role;


-- Name: TABLE vw_communication_dashboard; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_communication_dashboard TO authenticated;
GRANT ALL ON TABLE public.vw_communication_dashboard TO service_role;


-- Name: TABLE vw_rodizio_bloqueios; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_rodizio_bloqueios TO authenticated;
GRANT ALL ON TABLE public.vw_rodizio_bloqueios TO service_role;


-- Name: TABLE vw_rodizio_carga_closers; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_rodizio_carga_closers TO authenticated;
GRANT ALL ON TABLE public.vw_rodizio_carga_closers TO service_role;


-- Name: TABLE vw_rodizio_carga_sdrs; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_rodizio_carga_sdrs TO authenticated;
GRANT ALL ON TABLE public.vw_rodizio_carga_sdrs TO service_role;


-- Name: TABLE vw_rodizio_kpis; Type: ACL; Schema: public; Owner: -

GRANT SELECT,INSERT,DELETE,MAINTAIN,UPDATE ON TABLE public.vw_rodizio_kpis TO authenticated;
GRANT ALL ON TABLE public.vw_rodizio_kpis TO service_role;


-- PostgreSQL database dump complete


$ddl$;
  ELSE
    RAISE NOTICE 'recupera_objetos_somente_producao: relacoes ja existem, nada a fazer';
  END IF;
END
$mig$;

-- ============================ FUNCOES ============================
CREATE OR REPLACE FUNCTION public.calculate_all_rfm()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_count int := 0;
  v_company_id uuid;
BEGIN
  FOR v_company_id IN 
    SELECT id FROM companies WHERE deleted_at IS NULL 
    AND id NOT IN (SELECT company_id FROM company_rfm_scores WHERE calculated_at >= NOW() - interval '7 days')
    LIMIT 1000
  LOOP
    PERFORM recalculate_rfm_for_company(v_company_id);
    v_count := v_count + 1;
  END LOOP;
  RETURN v_count;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.calculate_closing_score(p_contact_id uuid)
 RETURNS TABLE(contact_id uuid, score integer, components jsonb, temperature character varying, recommended_action text)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
    v_score INTEGER := 0;
    v_components JSONB := '{}';
    v_engagement_score INTEGER := 50;
    v_recency_score INTEGER := 0;
    v_frequency_score INTEGER := 0;
    v_relationship_score INTEGER := 50;
    v_profile_completeness INTEGER := 0;
    v_days_since_contact INTEGER;
    v_interaction_count INTEGER;
BEGIN
  PERFORM public.assert_contact_access(p_contact_id);
    -- 1. Recência
    SELECT EXTRACT(DAY FROM NOW() - MAX(i.created_at))::INTEGER
    INTO v_days_since_contact
    FROM interactions i WHERE i.contact_id = p_contact_id;
    
    v_recency_score := CASE 
        WHEN v_days_since_contact IS NULL THEN 0
        WHEN v_days_since_contact <= 7 THEN 100
        WHEN v_days_since_contact <= 14 THEN 80
        WHEN v_days_since_contact <= 30 THEN 60
        WHEN v_days_since_contact <= 60 THEN 40
        WHEN v_days_since_contact <= 90 THEN 20
        ELSE 0
    END;
    
    -- 2. Frequência
    SELECT COUNT(*) INTO v_interaction_count
    FROM interactions i
    WHERE i.contact_id = p_contact_id AND i.created_at > NOW() - INTERVAL '30 days';
    
    v_frequency_score := LEAST(COALESCE(v_interaction_count, 0) * 10, 100);
    
    -- 3. Engajamento
    SELECT COALESCE(AVG(
        CASE WHEN i.sentiment = 'positive' THEN 100 WHEN i.sentiment = 'neutral' THEN 50 ELSE 20 END
    ), 50)::INTEGER INTO v_engagement_score
    FROM interactions i
    WHERE i.contact_id = p_contact_id AND i.created_at > NOW() - INTERVAL '90 days';
    
    -- 4. Relationship score
    SELECT COALESCE(c.relationship_score, 50) INTO v_relationship_score
    FROM contacts c WHERE c.id = p_contact_id;
    
    -- 5. Completude do perfil
    SELECT (
        (CASE WHEN EXISTS (SELECT 1 FROM disc_assessments da WHERE da.contact_id = p_contact_id) THEN 20 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM vak_profiles vp WHERE vp.contact_id = p_contact_id) THEN 20 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM contact_metaprograms cm WHERE cm.contact_id = p_contact_id) THEN 20 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM contact_values cv WHERE cv.contact_id = p_contact_id) THEN 20 ELSE 0 END) +
        (CASE WHEN EXISTS (SELECT 1 FROM communication_preferences cp WHERE cp.contact_id = p_contact_id) THEN 20 ELSE 0 END)
    ) INTO v_profile_completeness;
    
    -- 6. Score final
    v_score := (
        COALESCE(v_recency_score, 0) * 0.25 +
        COALESCE(v_frequency_score, 0) * 0.20 +
        COALESCE(v_engagement_score, 50) * 0.25 +
        COALESCE(v_relationship_score, 50) * 0.20 +
        COALESCE(v_profile_completeness, 0) * 0.10
    )::INTEGER;
    
    v_components := jsonb_build_object(
        'recency', v_recency_score, 'frequency', v_frequency_score,
        'engagement', v_engagement_score, 'relationship', v_relationship_score,
        'profile_completeness', v_profile_completeness,
        'days_since_contact', v_days_since_contact, 'interactions_30d', v_interaction_count
    );
    
    -- 7. Atualizar contato (QUALIFICANDO)
    UPDATE contacts SET relationship_score = v_score 
    WHERE contacts.id = p_contact_id;
    
    -- 8. Registrar histórico
    BEGIN
        INSERT INTO relationship_score_history (contact_id, score, previous_score, measured_at)
        VALUES (p_contact_id, v_score, v_relationship_score, NOW());
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
    
    RETURN QUERY SELECT 
        p_contact_id, v_score, v_components,
        CASE WHEN v_score >= 80 THEN 'HOT 🔥' WHEN v_score >= 60 THEN 'WARM 🌡️' WHEN v_score >= 40 THEN 'COOL 💨' ELSE 'COLD ❄️' END::VARCHAR(20),
        CASE WHEN v_score >= 80 THEN 'Pronto para fechar!' WHEN v_score >= 60 THEN 'Intensificar relacionamento' WHEN v_score >= 40 THEN 'Enviar conteúdo relevante' ELSE 'Campanha de reativação' END::TEXT;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_bottleneck_analysis()
 RETURNS TABLE(stage text, stuck_deals bigint, avg_days_stuck numeric, total_value numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT pipeline_stage, COUNT(*), ROUND(AVG(EXTRACT(EPOCH FROM (NOW() - updated_at))/86400), 1), SUM(valor)
  FROM deals WHERE status NOT IN ('ganho', 'perdido') AND updated_at < NOW() - interval '7 days'
  GROUP BY pipeline_stage ORDER BY 3 DESC;
$function$
;
CREATE OR REPLACE FUNCTION public.get_churn_analysis(p_days_inactive integer DEFAULT 90)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  cutoff_date timestamptz := now() - (p_days_inactive || ' days')::interval;
BEGIN
  SELECT jsonb_build_object(
    'dias_inatividade', p_days_inactive,
    'data_corte', cutoff_date,
    'total_clientes_ativos', (
      SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL
    ),
    'clientes_inativos', (
      SELECT COUNT(*) FROM customers cu
      WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
      AND NOT EXISTS (
        SELECT 1 FROM interactions i 
        WHERE i.company_id = cu.company_id AND i.created_at >= cutoff_date
      )
    ),
    'taxa_churn_potencial', (
      SELECT ROUND(
        (COUNT(*) FILTER (WHERE NOT EXISTS (
          SELECT 1 FROM interactions i 
          WHERE i.company_id = cu.company_id AND i.created_at >= cutoff_date
        ))::numeric / NULLIF(COUNT(*), 0)) * 100, 2
      )
      FROM customers cu
      WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
    ),
    'top_10_risco', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          cu.company_id,
          co.nome_crm,
          cu.valor_total_compras,
          (SELECT MAX(created_at) FROM interactions WHERE company_id = cu.company_id) as ultima_interacao
        FROM customers cu
        JOIN companies co ON co.id = cu.company_id
        WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
        AND NOT EXISTS (
          SELECT 1 FROM interactions i 
          WHERE i.company_id = cu.company_id AND i.created_at >= cutoff_date
        )
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_commission_dashboard(p_user_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN (
    SELECT jsonb_build_object(
      'pending', jsonb_build_object(
        'count', COUNT(*) FILTER (WHERE status = 'pending'),
        'value', COALESCE(SUM(commission_value) FILTER (WHERE status = 'pending'), 0)
      ),
      'approved', jsonb_build_object(
        'count', COUNT(*) FILTER (WHERE status = 'approved'),
        'value', COALESCE(SUM(commission_value) FILTER (WHERE status = 'approved'), 0)
      ),
      'paid_this_month', jsonb_build_object(
        'count', COUNT(*) FILTER (WHERE status = 'paid' AND paid_at >= DATE_TRUNC('month', CURRENT_DATE)),
        'value', COALESCE(SUM(commission_value) FILTER (WHERE status = 'paid' AND paid_at >= DATE_TRUNC('month', CURRENT_DATE)), 0)
      ),
      'paid_total', jsonb_build_object(
        'count', COUNT(*) FILTER (WHERE status = 'paid'),
        'value', COALESCE(SUM(commission_value) FILTER (WHERE status = 'paid'), 0)
      )
    )
    FROM commissions
    WHERE user_id = p_user_id
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_companies_without_cnpj(p_limit integer DEFAULT 100)
 RETURNS TABLE(company_id uuid, nome text, status text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text as nome,
    c.status::text,
    c.created_at
  FROM companies c
  WHERE c.cnpj IS NULL 
    AND c.deleted_at IS NULL
  ORDER BY c.created_at DESC
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_customer_concentration()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  total_valor numeric;
BEGIN
  SELECT COALESCE(SUM(valor_total_compras), 0) INTO total_valor FROM customers WHERE deleted_at IS NULL;
  
  SELECT jsonb_build_object(
    'timestamp', now(),
    'valor_total', total_valor,
    'top_10_percentual', ROUND(
      (SELECT COALESCE(SUM(valor_total_compras), 0) FROM (
        SELECT valor_total_compras FROM customers WHERE deleted_at IS NULL ORDER BY valor_total_compras DESC LIMIT 10
      ) t)::numeric / NULLIF(total_valor, 0) * 100, 2
    ),
    'top_20_percentual', ROUND(
      (SELECT COALESCE(SUM(valor_total_compras), 0) FROM (
        SELECT valor_total_compras FROM customers WHERE deleted_at IS NULL ORDER BY valor_total_compras DESC LIMIT 20
      ) t)::numeric / NULLIF(total_valor, 0) * 100, 2
    ),
    'risco_concentracao', CASE 
      WHEN (SELECT COALESCE(SUM(valor_total_compras), 0) FROM (SELECT valor_total_compras FROM customers WHERE deleted_at IS NULL ORDER BY valor_total_compras DESC LIMIT 10) t)::numeric / NULLIF(total_valor, 0) > 0.5 THEN 'alto'
      WHEN (SELECT COALESCE(SUM(valor_total_compras), 0) FROM (SELECT valor_total_compras FROM customers WHERE deleted_at IS NULL ORDER BY valor_total_compras DESC LIMIT 10) t)::numeric / NULLIF(total_valor, 0) > 0.3 THEN 'medio'
      ELSE 'baixo'
    END,
    'top_5_clientes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT c.nome_crm, cu.valor_total_compras, ROUND(cu.valor_total_compras / NULLIF(total_valor, 0) * 100, 2) as percentual
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        WHERE cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_executive_kpis()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE v_result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'total_companies', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
    'total_customers', (SELECT COUNT(*) FROM companies WHERE is_customer = true AND deleted_at IS NULL),
    'total_contacts', (SELECT COUNT(*) FROM contacts WHERE deleted_at IS NULL),
    'total_deals_open', (SELECT COUNT(*) FROM deals WHERE status NOT IN ('ganho', 'perdido')),
    'pipeline_value', (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE status NOT IN ('ganho', 'perdido')),
    'revenue_mtd', (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())),
    'revenue_ytd', (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE status = 'ganho' AND closed_at >= DATE_TRUNC('year', NOW())),
    'deals_won_mtd', (SELECT COUNT(*) FROM deals WHERE status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())),
    'interactions_mtd', (SELECT COUNT(*) FROM interactions WHERE data_interacao >= DATE_TRUNC('month', NOW())),
    'avg_deal_cycle_days', (SELECT ROUND(AVG(EXTRACT(EPOCH FROM (closed_at - created_at))/86400), 1) FROM deals WHERE status = 'ganho' AND closed_at >= NOW() - interval '90 days'),
    'win_rate', (SELECT ROUND(COUNT(*) FILTER (WHERE status = 'ganho')::numeric / NULLIF(COUNT(*) FILTER (WHERE status IN ('ganho', 'perdido')), 0) * 100, 1) FROM deals WHERE closed_at >= NOW() - interval '90 days'),
    'active_users', (SELECT COUNT(*) FROM profiles WHERE is_active = true),
    'updated_at', NOW()
  ) INTO v_result;
  RETURN v_result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_funnel_leakage_analysis(p_days integer DEFAULT 90)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'empresas_sem_contato', (
      SELECT COUNT(*) FROM companies c
      WHERE c.created_at >= now() - (p_days || ' days')::interval AND c.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id)
    ),
    'contatos_sem_ativacao', (
      SELECT COUNT(DISTINCT i.company_id) FROM interactions i
      WHERE i.created_at >= now() - (p_days || ' days')::interval
      AND NOT EXISTS (SELECT 1 FROM customers cu WHERE cu.company_id = i.company_id AND cu.cliente_ativado = true AND cu.deleted_at IS NULL)
    ),
    'ativados_sem_compra', (
      SELECT COUNT(*) FROM customers cu
      WHERE cu.cliente_ativado = true AND cu.ja_comprou = false AND cu.deleted_at IS NULL
    ),
    'empresas_inativas_30d', (
      SELECT COUNT(*) FROM companies c
      WHERE c.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - interval '30 days')
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_inactive_companies(p_days integer DEFAULT 30, p_limit integer DEFAULT 100)
 RETURNS TABLE(company_id uuid, company_name text, last_interaction_date date, days_inactive integer, is_customer boolean, total_revenue numeric, priority text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    COALESCE(c.nome_fantasia, c.nome_crm)::text,
    (SELECT MAX(i.data_interacao)::date FROM interactions i WHERE i.company_id = c.id),
    EXTRACT(DAY FROM NOW() - COALESCE((SELECT MAX(i.data_interacao) FROM interactions i WHERE i.company_id = c.id), c.created_at))::int,
    c.is_customer,
    COALESCE((SELECT SUM(d.valor) FROM deals d WHERE d.company_id = c.id AND d.status = 'ganho'), 0),
    CASE 
      WHEN c.is_customer AND COALESCE((SELECT SUM(d.valor) FROM deals d WHERE d.company_id = c.id AND d.status = 'ganho'), 0) > 10000 THEN 'CRÍTICA'
      WHEN c.is_customer THEN 'ALTA'
      WHEN COALESCE(c.lead_score, 0) >= 50 THEN 'MÉDIA'
      ELSE 'BAIXA'
    END::text
  FROM companies c
  WHERE c.deleted_at IS NULL
    AND c.status = 'ativo'
    AND (
      NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id)
      OR (SELECT MAX(i.data_interacao) FROM interactions i WHERE i.company_id = c.id) < NOW() - (p_days || ' days')::interval
    )
  ORDER BY 
    CASE WHEN c.is_customer THEN 0 ELSE 1 END,
    6 DESC, 4 DESC
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_lead_grade_distribution()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN (
    SELECT jsonb_build_object(
      'grade_a', COUNT(*) FILTER (WHERE COALESCE(lead_score, 0) >= 80),
      'grade_b', COUNT(*) FILTER (WHERE COALESCE(lead_score, 0) >= 60 AND COALESCE(lead_score, 0) < 80),
      'grade_c', COUNT(*) FILTER (WHERE COALESCE(lead_score, 0) >= 40 AND COALESCE(lead_score, 0) < 60),
      'grade_d', COUNT(*) FILTER (WHERE COALESCE(lead_score, 0) >= 20 AND COALESCE(lead_score, 0) < 40),
      'grade_f', COUNT(*) FILTER (WHERE COALESCE(lead_score, 0) < 20),
      'total', COUNT(*),
      'avg_score', ROUND(AVG(COALESCE(lead_score, 0))::numeric, 1)
    )
    FROM companies
    WHERE deleted_at IS NULL AND status = 'ativo'
  );
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_leads_by_score(p_min_score integer DEFAULT 0, p_grade text DEFAULT NULL::text, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, lead_score integer, grade text, status company_status, is_customer boolean, last_interaction timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    COALESCE(c.lead_score, 0)::integer,
    CASE 
      WHEN COALESCE(c.lead_score, 0) >= 80 THEN 'A'
      WHEN COALESCE(c.lead_score, 0) >= 60 THEN 'B'
      WHEN COALESCE(c.lead_score, 0) >= 40 THEN 'C'
      WHEN COALESCE(c.lead_score, 0) >= 20 THEN 'D'
      ELSE 'F'
    END,
    c.status,
    c.is_customer,
    (SELECT MAX(data_interacao) FROM interactions WHERE interactions.company_id = c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
    AND COALESCE(c.lead_score, 0) >= p_min_score
    AND (p_grade IS NULL OR 
      CASE 
        WHEN COALESCE(c.lead_score, 0) >= 80 THEN 'A'
        WHEN COALESCE(c.lead_score, 0) >= 60 THEN 'B'
        WHEN COALESCE(c.lead_score, 0) >= 40 THEN 'C'
        WHEN COALESCE(c.lead_score, 0) >= 20 THEN 'D'
        ELSE 'F'
      END = p_grade)
  ORDER BY c.lead_score DESC NULLS LAST
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_low_touch_customers(p_min_days integer DEFAULT 14)
 RETURNS TABLE(company_id uuid, name text, days_since_touch integer, touchpoints_total bigint, revenue numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT c.id, COALESCE(c.nome_fantasia, c.nome_crm),
    EXTRACT(DAY FROM NOW() - (SELECT MAX(i.data_interacao) FROM interactions i WHERE i.company_id = c.id))::int,
    (SELECT COUNT(*) FROM interactions i WHERE i.company_id = c.id),
    (SELECT COALESCE(SUM(d.valor), 0) FROM deals d WHERE d.company_id = c.id AND d.status = 'ganho')
  FROM companies c WHERE c.is_customer = true AND c.deleted_at IS NULL
    AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.data_interacao >= NOW() - (p_min_days || ' days')::interval)
  ORDER BY 5 DESC LIMIT 100;
$function$
;
CREATE OR REPLACE FUNCTION public.get_month_closing_projection()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  dias_passados int;
  dias_mes int;
  valor_atual numeric;
  taxa_diaria numeric;
BEGIN
  dias_passados := EXTRACT(DAY FROM now())::int;
  dias_mes := EXTRACT(DAY FROM (date_trunc('month', now()) + interval '1 month' - interval '1 day'))::int;
  
  SELECT COALESCE(SUM(valor_total_compras), 0) INTO valor_atual
  FROM customers WHERE ja_comprou = true AND updated_at >= date_trunc('month', now()) AND deleted_at IS NULL;
  
  taxa_diaria := valor_atual / NULLIF(dias_passados, 0);
  
  SELECT jsonb_build_object(
    'mes_atual', TO_CHAR(now(), 'Month YYYY'),
    'dias_passados', dias_passados,
    'dias_restantes', dias_mes - dias_passados,
    'valor_realizado', ROUND(valor_atual, 2),
    'taxa_diaria', ROUND(taxa_diaria, 2),
    'projecao_final', ROUND(taxa_diaria * dias_mes, 2),
    'empresas_no_mes', (SELECT COUNT(*) FROM companies WHERE created_at >= date_trunc('month', now()) AND deleted_at IS NULL),
    'clientes_no_mes', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= date_trunc('month', now()) AND deleted_at IS NULL)
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_orphan_contacts(p_limit integer DEFAULT 100)
 RETURNS TABLE(contact_id uuid, nome text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    ct.id as contact_id,
    COALESCE(ct.full_name, ct.first_name)::text as nome,
    ct.created_at
  FROM contacts ct
  WHERE ct.company_id IS NULL 
    AND ct.deleted_at IS NULL
  ORDER BY ct.created_at DESC
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_pareto_customers()
 RETURNS TABLE(company_id uuid, name text, revenue numeric, cumulative_pct numeric, pareto_group text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH revenue_data AS (
    SELECT c.id, COALESCE(c.nome_fantasia, c.nome_crm) as name, COALESCE(SUM(d.valor), 0) as revenue
    FROM companies c LEFT JOIN deals d ON d.company_id = c.id AND d.status = 'ganho'
    WHERE c.is_customer = true AND c.deleted_at IS NULL
    GROUP BY c.id, c.nome_fantasia, c.nome_crm HAVING SUM(d.valor) > 0
  ), ranked AS (
    SELECT *, SUM(revenue) OVER (ORDER BY revenue DESC) as cumulative, SUM(revenue) OVER () as total
    FROM revenue_data
  )
  SELECT id, name, revenue, ROUND(cumulative / total * 100, 1), 
    CASE WHEN cumulative / total <= 0.8 THEN 'Top 20%' ELSE 'Outros 80%' END
  FROM ranked ORDER BY revenue DESC;
$function$
;
CREATE OR REPLACE FUNCTION public.get_reactivation_candidates(p_days integer DEFAULT 60, p_limit integer DEFAULT 100)
 RETURNS TABLE(company_id uuid, name text, days_inactive integer, revenue numeric)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT c.id, COALESCE(c.nome_fantasia, c.nome_crm),
    EXTRACT(DAY FROM NOW() - (SELECT MAX(i.data_interacao) FROM interactions i WHERE i.company_id = c.id))::int,
    (SELECT COALESCE(SUM(d.valor), 0) FROM deals d WHERE d.company_id = c.id AND d.status = 'ganho')
  FROM companies c WHERE c.is_customer = true AND c.deleted_at IS NULL
    AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.data_interacao >= NOW() - (p_days || ' days')::interval)
  ORDER BY 4 DESC LIMIT p_limit;
$function$
;
CREATE OR REPLACE FUNCTION public.get_revenue_forecast(p_months_ahead integer DEFAULT 3)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  media_mensal numeric;
BEGIN
  SELECT ROUND(AVG(val), 2) INTO media_mensal
  FROM (
    SELECT COALESCE(SUM(valor_total_compras), 0) as val
    FROM customers
    WHERE ja_comprou = true AND updated_at >= now() - interval '6 months' AND deleted_at IS NULL
    GROUP BY date_trunc('month', updated_at)
  ) t;
  
  SELECT jsonb_build_object(
    'meses_projetados', p_months_ahead,
    'media_mensal_historica', media_mensal,
    'projecao', (
      SELECT jsonb_agg(jsonb_build_object(
        'mes', date_trunc('month', now() + ((n || ' months')::interval)),
        'valor_projetado', media_mensal
      ))
      FROM generate_series(1, p_months_ahead) as n
    ),
    'total_projetado', media_mensal * p_months_ahead,
    'metodologia', 'Media móvel 6 meses'
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_stale_companies(p_days integer DEFAULT 30, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, company_name text, user_name text, days_stale integer, last_activity timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    COALESCE(c.nome_fantasia, c.nome_crm)::text,
    COALESCE(p.full_name, p.email, 'Sem responsável')::text,
    EXTRACT(DAY FROM NOW() - COALESCE(MAX(i.data_interacao), c.created_at))::int,
    COALESCE(MAX(i.data_interacao), c.created_at)
  FROM companies c
  LEFT JOIN profiles p ON p.id = c.user_id
  LEFT JOIN interactions i ON i.company_id = c.id
  WHERE c.deleted_at IS NULL
  GROUP BY c.id, c.nome_fantasia, c.nome_crm, p.full_name, p.email, c.created_at
  HAVING COALESCE(MAX(i.data_interacao), c.created_at) < NOW() - (p_days || ' days')::interval
  ORDER BY COALESCE(MAX(i.data_interacao), c.created_at)
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_team_quota_status()
 RETURNS TABLE(user_name text, quota numeric, achieved numeric, pct_achieved numeric, status text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT COALESCE(p.full_name, p.email),
    COALESCE((SELECT target_value FROM user_goals WHERE user_id = p.id AND goal_type = 'revenue' AND period_end >= CURRENT_DATE LIMIT 1), 100000),
    (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE user_id = p.id AND status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())),
    ROUND((SELECT COALESCE(SUM(valor), 0) FROM deals WHERE user_id = p.id AND status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())) / 
      NULLIF(COALESCE((SELECT target_value FROM user_goals WHERE user_id = p.id AND goal_type = 'revenue' AND period_end >= CURRENT_DATE LIMIT 1), 100000), 0) * 100, 1),
    CASE 
      WHEN (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE user_id = p.id AND status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())) >= 
        COALESCE((SELECT target_value FROM user_goals WHERE user_id = p.id AND goal_type = 'revenue' AND period_end >= CURRENT_DATE LIMIT 1), 100000) THEN '🏆 Atingida'
      WHEN (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE user_id = p.id AND status = 'ganho' AND closed_at >= DATE_TRUNC('month', NOW())) >= 
        COALESCE((SELECT target_value FROM user_goals WHERE user_id = p.id AND goal_type = 'revenue' AND period_end >= CURRENT_DATE LIMIT 1), 100000) * 0.7 THEN '✅ No Caminho'
      ELSE '⚠️ Atenção'
    END
  FROM profiles p WHERE p.is_active = true ORDER BY 4 DESC;
$function$
;
CREATE OR REPLACE FUNCTION public.get_territories(p_manager_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(territory_id uuid, territory_name text, manager_name text, states text[], company_count bigint, total_revenue numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    t.id,
    t.name::text,
    p.full_name::text,
    t.states,
    COUNT(DISTINCT ct.company_id),
    COALESCE(SUM(d.valor), 0)
  FROM territories t
  LEFT JOIN profiles p ON p.id = t.manager_id
  LEFT JOIN company_territories ct ON ct.territory_id = t.id
  LEFT JOIN deals d ON d.company_id = ct.company_id AND d.status = 'ganho'
  WHERE t.is_active = true
    AND (p_manager_id IS NULL OR t.manager_id = p_manager_id)
  GROUP BY t.id, t.name, p.full_name, t.states
  ORDER BY t.name;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_territory_performance(p_territory_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'territory_id', t.id,
    'name', t.name,
    'manager', p.full_name,
    'companies', (SELECT COUNT(*) FROM company_territories WHERE territory_id = t.id),
    'active_deals', (SELECT COUNT(*) FROM deals d JOIN company_territories ct ON ct.company_id = d.company_id WHERE ct.territory_id = t.id AND d.status NOT IN ('ganho', 'perdido')),
    'pipeline_value', (SELECT COALESCE(SUM(valor), 0) FROM deals d JOIN company_territories ct ON ct.company_id = d.company_id WHERE ct.territory_id = t.id AND d.status NOT IN ('ganho', 'perdido')),
    'won_deals_month', (SELECT COUNT(*) FROM deals d JOIN company_territories ct ON ct.company_id = d.company_id WHERE ct.territory_id = t.id AND d.status = 'ganho' AND d.closed_at >= DATE_TRUNC('month', CURRENT_DATE)),
    'revenue_month', (SELECT COALESCE(SUM(valor), 0) FROM deals d JOIN company_territories ct ON ct.company_id = d.company_id WHERE ct.territory_id = t.id AND d.status = 'ganho' AND d.closed_at >= DATE_TRUNC('month', CURRENT_DATE))
  ) INTO v_result
  FROM territories t
  LEFT JOIN profiles p ON p.id = t.manager_id
  WHERE t.id = p_territory_id;
  
  RETURN v_result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_top_companies_by_interactions(p_limit integer DEFAULT 10, p_days integer DEFAULT 30)
 RETURNS TABLE(ranking bigint, company_id uuid, nome_crm text, total_interacoes bigint, ultima_interacao timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    ROW_NUMBER() OVER (ORDER BY COUNT(i.id) DESC) as ranking,
    c.id as company_id,
    c.nome_crm,
    COUNT(i.id) as total_interacoes,
    MAX(i.created_at) as ultima_interacao
  FROM companies c
  JOIN interactions i ON i.company_id = c.id
  WHERE c.deleted_at IS NULL
  AND i.created_at >= now() - (p_days || ' days')::interval
  GROUP BY c.id, c.nome_crm
  ORDER BY COUNT(i.id) DESC
  LIMIT p_limit;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.log_audit(p_action text, p_table_name text, p_record_id text, p_old_data jsonb DEFAULT NULL::jsonb, p_new_data jsonb DEFAULT NULL::jsonb, p_user_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE v_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO audit_log (action, table_name, record_id, old_data, new_data, user_id)
  VALUES (p_action, p_table_name, p_record_id, p_old_data, p_new_data, p_user_id)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$
;

-- ============================ GRANTS ============================
DO $gr$ BEGIN IF to_regprocedure('calculate_all_rfm()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.calculate_all_rfm() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.calculate_all_rfm() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.calculate_all_rfm() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('calculate_closing_score(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.calculate_closing_score(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.calculate_closing_score(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.calculate_closing_score(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_bottleneck_analysis()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_bottleneck_analysis() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_bottleneck_analysis() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_bottleneck_analysis() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_churn_analysis(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_churn_analysis(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_churn_analysis(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_churn_analysis(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_commission_dashboard(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_commission_dashboard(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_commission_dashboard(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_commission_dashboard(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_companies_without_cnpj(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_companies_without_cnpj(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_companies_without_cnpj(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_companies_without_cnpj(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_customer_concentration()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_customer_concentration() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_customer_concentration() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_customer_concentration() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_executive_kpis()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_executive_kpis() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_executive_kpis() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_executive_kpis() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_funnel_leakage_analysis(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_funnel_leakage_analysis(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_funnel_leakage_analysis(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_funnel_leakage_analysis(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_inactive_companies(integer,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_inactive_companies(integer,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_inactive_companies(integer,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_inactive_companies(integer,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_lead_grade_distribution()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_lead_grade_distribution() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_lead_grade_distribution() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_lead_grade_distribution() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_leads_by_score(integer,text,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_leads_by_score(integer,text,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_leads_by_score(integer,text,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_leads_by_score(integer,text,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_low_touch_customers(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_low_touch_customers(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_low_touch_customers(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_low_touch_customers(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_month_closing_projection()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_month_closing_projection() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_month_closing_projection() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_month_closing_projection() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_orphan_contacts(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_orphan_contacts(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_orphan_contacts(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_orphan_contacts(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_pareto_customers()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_pareto_customers() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_pareto_customers() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_pareto_customers() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_reactivation_candidates(integer,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_reactivation_candidates(integer,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_reactivation_candidates(integer,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_reactivation_candidates(integer,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_revenue_forecast(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_revenue_forecast(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_revenue_forecast(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_revenue_forecast(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_stale_companies(integer,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_stale_companies(integer,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_stale_companies(integer,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_stale_companies(integer,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_team_quota_status()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_team_quota_status() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_team_quota_status() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_team_quota_status() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_territories(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_territories(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_territories(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_territories(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_territory_performance(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_territory_performance(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_territory_performance(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_territory_performance(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_top_companies_by_interactions(integer,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.get_top_companies_by_interactions(integer,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.get_top_companies_by_interactions(integer,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.get_top_companies_by_interactions(integer,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('log_audit(text,text,text,jsonb,jsonb,uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION public.log_audit(text,text,text,jsonb,jsonb,uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION public.log_audit(text,text,text,jsonb,jsonb,uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION public.log_audit(text,text,text,jsonb,jsonb,uuid) TO authenticated, service_role$q$; END IF; END $gr$;
