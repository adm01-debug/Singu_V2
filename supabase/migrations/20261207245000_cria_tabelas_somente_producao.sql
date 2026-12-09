-- Cria no repositorio as 10 tabelas base que só existiam em producao.
--
-- Precisa vir ANTES de 20261207250000 (que adiciona colunas em trigger_templates)
-- e ANTES de 20261207262000/20261207300000 (views que dependem delas).
-- DDL copiada de pg_dump --schema-only de producao, sem owner nem privilege.

-- ── 10 tabelas base ausentes no repositorio ───────────────────────────────
-- DDL integral de producao (constraints e indices incluidos).


CREATE TABLE IF NOT EXISTS public.contact_communication_style (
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

CREATE TABLE IF NOT EXISTS public.contact_eq_scores (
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

COMMENT ON TABLE public.contact_eq_scores IS 'Scores de Inteligência Emocional (EQ) dos contatos - 4 pilares de Goleman';

CREATE TABLE IF NOT EXISTS public.customer_events (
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

COMMENT ON TABLE public.customer_events IS 'Todos os eventos do ciclo de vida do cliente';

CREATE TABLE IF NOT EXISTS public.disc_assessments (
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

COMMENT ON TABLE public.disc_assessments IS 'SINGU: Avaliações DISC realizadas para contatos';

CREATE TABLE IF NOT EXISTS public.rapport_score_history (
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

CREATE TABLE IF NOT EXISTS public.shared_interests (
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

CREATE TABLE IF NOT EXISTS public.trigger_templates (
    id uuid DEFAULT extensions.uuid_generate_v4() NOT NULL,
    trigger_type_id uuid,
    template_type character varying(50) NOT NULL,
    title character varying(200) NOT NULL,
    content text NOT NULL,
    trigger_application text,
    best_for text[],
    combine_with uuid[],
    is_active boolean DEFAULT true,
    success_rate numeric(5,2) DEFAULT 0,
    usage_count integer DEFAULT 0,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    created_by uuid
);

CREATE TABLE IF NOT EXISTS public.trigger_types (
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

CREATE TABLE IF NOT EXISTS public.user_contacts_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    contact_id uuid NOT NULL,
    permission text DEFAULT 'view'::text,
    shared_by uuid,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT user_contacts_link_permission_check CHECK ((permission = ANY (ARRAY['view'::text, 'edit'::text, 'admin'::text])))
);

CREATE TABLE IF NOT EXISTS public.vak_profiles (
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

COMMENT ON TABLE public.trigger_templates IS 'Templates prontos utilizando gatilhos mentais de Cialdini';

COMMENT ON TABLE public.trigger_types IS 'SINGU: Catálogo de tipos de gatilhos mentais';

COMMENT ON TABLE public.user_contacts_link IS 'SINGU: Vínculo de permissão entre usuários e contatos compartilhados';

COMMENT ON TABLE public.vak_profiles IS 'SINGU: Perfis VAK (Visual, Auditivo, Cinestésico) dos contatos';

-- Constraints e indices das tabelas recuperadas (DDL de producao).
DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_communication_style_pkey' AND conrelid='public.contact_communication_style'::regclass) THEN
    ALTER TABLE ONLY public.contact_communication_style ADD CONSTRAINT contact_communication_style_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_eq_scores_pkey' AND conrelid='public.contact_eq_scores'::regclass) THEN
    ALTER TABLE ONLY public.contact_eq_scores ADD CONSTRAINT contact_eq_scores_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='customer_events_pkey' AND conrelid='public.customer_events'::regclass) THEN
    ALTER TABLE ONLY public.customer_events ADD CONSTRAINT customer_events_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='disc_assessments_pkey' AND conrelid='public.disc_assessments'::regclass) THEN
    ALTER TABLE ONLY public.disc_assessments ADD CONSTRAINT disc_assessments_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='rapport_score_history_pkey' AND conrelid='public.rapport_score_history'::regclass) THEN
    ALTER TABLE ONLY public.rapport_score_history ADD CONSTRAINT rapport_score_history_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='shared_interests_pkey' AND conrelid='public.shared_interests'::regclass) THEN
    ALTER TABLE ONLY public.shared_interests ADD CONSTRAINT shared_interests_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='trigger_templates_pkey' AND conrelid='public.trigger_templates'::regclass) THEN
    ALTER TABLE ONLY public.trigger_templates ADD CONSTRAINT trigger_templates_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='trigger_types_code_key' AND conrelid='public.trigger_types'::regclass) THEN
    ALTER TABLE ONLY public.trigger_types ADD CONSTRAINT trigger_types_code_key UNIQUE (code);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='trigger_types_pkey' AND conrelid='public.trigger_types'::regclass) THEN
    ALTER TABLE ONLY public.trigger_types ADD CONSTRAINT trigger_types_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='user_contacts_link_pkey' AND conrelid='public.user_contacts_link'::regclass) THEN
    ALTER TABLE ONLY public.user_contacts_link ADD CONSTRAINT user_contacts_link_pkey PRIMARY KEY (id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='user_contacts_link_user_id_contact_id_key' AND conrelid='public.user_contacts_link'::regclass) THEN
    ALTER TABLE ONLY public.user_contacts_link ADD CONSTRAINT user_contacts_link_user_id_contact_id_key UNIQUE (user_id, contact_id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='vak_profiles_pkey' AND conrelid='public.vak_profiles'::regclass) THEN
    ALTER TABLE ONLY public.vak_profiles ADD CONSTRAINT vak_profiles_pkey PRIMARY KEY (id);
  END IF;
END $g$;

CREATE INDEX IF NOT EXISTS idx_customer_events_executado_por_id ON public.customer_events USING btree (executado_por_id);

CREATE INDEX IF NOT EXISTS idx_customer_events_vendedor_id ON public.customer_events USING btree (vendedor_id);

CREATE INDEX IF NOT EXISTS idx_events_company ON public.customer_events USING btree (company_id);

CREATE INDEX IF NOT EXISTS idx_events_customer ON public.customer_events USING btree (customer_id);

CREATE UNIQUE INDEX IF NOT EXISTS idx_vak_unique ON public.vak_profiles USING btree (contact_id);

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.contact_communication_style;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_communication_style FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.contact_eq_scores;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.contact_eq_scores FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.disc_assessments;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.disc_assessments FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.rapport_score_history;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.rapport_score_history FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.shared_interests;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.shared_interests FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_owner_from_contact ON public.vak_profiles;
CREATE TRIGGER set_owner_from_contact BEFORE INSERT OR UPDATE ON public.vak_profiles FOR EACH ROW EXECUTE FUNCTION public.set_owner_from_contact();

DROP TRIGGER IF EXISTS set_updated_at ON public.trigger_types;
CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.trigger_types FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS update_trigger_templates_updated_at ON public.trigger_templates;
CREATE TRIGGER update_trigger_templates_updated_at BEFORE UPDATE ON public.trigger_templates FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_communication_style_contact_id_fkey' AND conrelid='public.contact_communication_style'::regclass) THEN
    ALTER TABLE ONLY public.contact_communication_style ADD CONSTRAINT contact_communication_style_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_communication_style_user_id_fkey' AND conrelid='public.contact_communication_style'::regclass) THEN
    ALTER TABLE ONLY public.contact_communication_style ADD CONSTRAINT contact_communication_style_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_eq_scores_contact_id_fkey' AND conrelid='public.contact_eq_scores'::regclass) THEN
    ALTER TABLE ONLY public.contact_eq_scores ADD CONSTRAINT contact_eq_scores_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='contact_eq_scores_user_id_fkey' AND conrelid='public.contact_eq_scores'::regclass) THEN
    ALTER TABLE ONLY public.contact_eq_scores ADD CONSTRAINT contact_eq_scores_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='customer_events_company_id_fkey' AND conrelid='public.customer_events'::regclass) THEN
    ALTER TABLE ONLY public.customer_events ADD CONSTRAINT customer_events_company_id_fkey FOREIGN KEY (company_id) REFERENCES public.companies(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='customer_events_customer_id_fkey' AND conrelid='public.customer_events'::regclass) THEN
    ALTER TABLE ONLY public.customer_events ADD CONSTRAINT customer_events_customer_id_fkey FOREIGN KEY (customer_id) REFERENCES public.customers(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='customer_events_executado_por_id_fkey' AND conrelid='public.customer_events'::regclass) THEN
    ALTER TABLE ONLY public.customer_events ADD CONSTRAINT customer_events_executado_por_id_fkey FOREIGN KEY (executado_por_id) REFERENCES public.users(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='customer_events_vendedor_id_fkey' AND conrelid='public.customer_events'::regclass) THEN
    ALTER TABLE ONLY public.customer_events ADD CONSTRAINT customer_events_vendedor_id_fkey FOREIGN KEY (vendedor_id) REFERENCES public.users(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='disc_assessments_contact_id_fkey' AND conrelid='public.disc_assessments'::regclass) THEN
    ALTER TABLE ONLY public.disc_assessments ADD CONSTRAINT disc_assessments_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='disc_assessments_user_id_fkey' AND conrelid='public.disc_assessments'::regclass) THEN
    ALTER TABLE ONLY public.disc_assessments ADD CONSTRAINT disc_assessments_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='disc_assessments_validated_by_fkey' AND conrelid='public.disc_assessments'::regclass) THEN
    ALTER TABLE ONLY public.disc_assessments ADD CONSTRAINT disc_assessments_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='rapport_score_history_contact_id_fkey' AND conrelid='public.rapport_score_history'::regclass) THEN
    ALTER TABLE ONLY public.rapport_score_history ADD CONSTRAINT rapport_score_history_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='rapport_score_history_user_id_fkey' AND conrelid='public.rapport_score_history'::regclass) THEN
    ALTER TABLE ONLY public.rapport_score_history ADD CONSTRAINT rapport_score_history_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='shared_interests_contact_id_fkey' AND conrelid='public.shared_interests'::regclass) THEN
    ALTER TABLE ONLY public.shared_interests ADD CONSTRAINT shared_interests_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='shared_interests_user_id_fkey' AND conrelid='public.shared_interests'::regclass) THEN
    ALTER TABLE ONLY public.shared_interests ADD CONSTRAINT shared_interests_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='trigger_templates_created_by_fkey' AND conrelid='public.trigger_templates'::regclass) THEN
    ALTER TABLE ONLY public.trigger_templates ADD CONSTRAINT trigger_templates_created_by_fkey FOREIGN KEY (created_by) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='trigger_templates_trigger_type_id_fkey' AND conrelid='public.trigger_templates'::regclass) THEN
    ALTER TABLE ONLY public.trigger_templates ADD CONSTRAINT trigger_templates_trigger_type_id_fkey FOREIGN KEY (trigger_type_id) REFERENCES public.trigger_types(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='user_contacts_link_contact_id_fkey' AND conrelid='public.user_contacts_link'::regclass) THEN
    ALTER TABLE ONLY public.user_contacts_link ADD CONSTRAINT user_contacts_link_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='user_contacts_link_shared_by_fkey' AND conrelid='public.user_contacts_link'::regclass) THEN
    ALTER TABLE ONLY public.user_contacts_link ADD CONSTRAINT user_contacts_link_shared_by_fkey FOREIGN KEY (shared_by) REFERENCES public.profiles(id);
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='user_contacts_link_user_id_fkey' AND conrelid='public.user_contacts_link'::regclass) THEN
    ALTER TABLE ONLY public.user_contacts_link ADD CONSTRAINT user_contacts_link_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='vak_profiles_contact_id_fkey' AND conrelid='public.vak_profiles'::regclass) THEN
    ALTER TABLE ONLY public.vak_profiles ADD CONSTRAINT vak_profiles_contact_id_fkey FOREIGN KEY (contact_id) REFERENCES public.contacts(id) ON DELETE CASCADE;
  END IF;
END $g$;

DO $g$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname='vak_profiles_user_id_fkey' AND conrelid='public.vak_profiles'::regclass) THEN
    ALTER TABLE ONLY public.vak_profiles ADD CONSTRAINT vak_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;
END $g$;
