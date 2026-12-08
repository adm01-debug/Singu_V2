-- Alinha o tipo das colunas que existem em producao e cujo tipo o replay das
-- migrations cria diferente (mesmo nome de coluna, tipo divergente).
--
-- Medicao de 2026-12-08 em pgxfvjmuubtbowutlide: 6328 colunas de tabelas de public
-- existem nos dois bancos e 182 delas divergem. A maioria e precisao (numeric sem
-- escala x numeric(15,2), character varying sem limite x character varying(50)),
-- mas ha divergencias que quebram funcionalidade:
--   * companies.cores_marca: producao cor_grupo[], replay text[] -- as funcoes
--     find_companies_by_cor/find_companies_by_cores/get_cores_marca so compilam
--     com o enum. Tratada em 20261207263000 (o enum so existe depois de
--     20261207260000, e a view que le a coluna precisa ser recriada junto);
--   * follow_up_approvals_v2.contact_id: producao text, replay uuid;
--   * rfm_analysis.rfm_score: producao text, replay integer gerado por identity
--     -- coluna gerada nao aceita troca de tipo direta, fica como pendencia;
--   * webauthn_credentials.public_key: producao bytea, replay text;
--   * lead_scores/lead_score_history/vak_analysis_history: producao integer,
--     replay numeric(5,2);
--   * life_events.event_date, purchase_history.purchase_date, tasks.due_date,
--     sales_opportunities.due_date: producao date, replay timestamptz;
--   * *_log/login_attempts/password_reset_requests.ip_address: producao inet,
--     replay text;
--   * visit_checkins.latitude/longitude: producao numeric(10,7), replay double.
--
-- Cada troca e condicional: so executa quando o tipo atual e exatamente o tipo
-- errado do replay. Em producao o tipo ja e o correto, entao o bloco nao faz nada
-- e a migration e no-op -- sem reescrita de tabela em producao.
--
-- Troca tolerante a dependencia: views e triggers que o repo cria antes desta
-- migration referenciam algumas destas colunas; nesses casos o ALTER e ignorado
-- aqui (dependent_objects_still_exist) e a view de producao correspondente,
-- recriada em 20261207262000, ja nasce com o tipo de producao.
--
-- Ficam de fora, de proposito, tres tabelas cujas colunas de producao sao
-- text/text[] e cujo replay cria jsonb:
--   disc_profile_config.communication_style (text), closing_techniques (text[]),
--   objection_handling (text); meeting_summaries.participants/next_steps (jsonb x
--   text[]); rfm_segment_config.recommended_actions (text[] x jsonb).
-- As views de producao que as leem (vw_disc_compatibility, ...) sao tipadas por
-- essas colunas; trocar o tipo exigiria recriar a view com a definicao antiga e
-- voltar para a nova, o que nao cabe numa migration idempotente. Registrado como
-- pendencia: alinhar o tipo dessas 7 colunas e recriar as views dependentes.

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.contact_addresses'::regclass AND a.attname = 'estado'
      AND format_type(a.atttypid, a.atttypmod) = 'bpchar'
  ) THEN
    EXECUTE 'ALTER TABLE public.contact_addresses ALTER COLUMN estado DROP DEFAULT';
    BEGIN
      ALTER TABLE public.contact_addresses ALTER COLUMN estado TYPE character(2) USING estado::character(2);

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.follow_up_approvals_v2'::regclass AND a.attname = 'contact_id'
      AND format_type(a.atttypid, a.atttypmod) = 'uuid'
  ) THEN
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 DROP CONSTRAINT IF EXISTS follow_up_approvals_v2_contact_id_fkey';
    EXECUTE 'ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN contact_id DROP DEFAULT';
    BEGIN
      ALTER TABLE public.follow_up_approvals_v2 ALTER COLUMN contact_id TYPE text USING contact_id::text;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.geo_allowed_countries'::regclass AND a.attname = 'country_code'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.geo_allowed_countries ALTER COLUMN country_code DROP DEFAULT';
    BEGIN
      ALTER TABLE public.geo_allowed_countries ALTER COLUMN country_code TYPE character(2) USING country_code::character(2);

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.interactions'::regclass AND a.attname = 'sentiment'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.interactions ALTER COLUMN sentiment DROP DEFAULT';
    BEGIN
      ALTER TABLE public.interactions ALTER COLUMN sentiment TYPE character varying(20) USING sentiment::character varying(20);

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.ip_whitelist'::regclass AND a.attname = 'ip_address'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.ip_whitelist ALTER COLUMN ip_address DROP DEFAULT';
    BEGIN
      ALTER TABLE public.ip_whitelist ALTER COLUMN ip_address TYPE inet USING ip_address::inet;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.landing_page_submissions'::regclass AND a.attname = 'ip_address'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.landing_page_submissions ALTER COLUMN ip_address DROP DEFAULT';
    BEGIN
      ALTER TABLE public.landing_page_submissions ALTER COLUMN ip_address TYPE inet USING ip_address::inet;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_score_history'::regclass AND a.attname = 'engagement_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN engagement_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_score_history ALTER COLUMN engagement_score TYPE integer USING engagement_score::integer;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_score_history'::regclass AND a.attname = 'fit_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_score_history ALTER COLUMN fit_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_score_history ALTER COLUMN fit_score TYPE integer USING fit_score::integer;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'engagement_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN engagement_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN engagement_score TYPE integer USING engagement_score::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN engagement_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'fit_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN fit_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN fit_score TYPE integer USING fit_score::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN fit_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'intent_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN intent_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN intent_score TYPE integer USING intent_score::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN intent_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'previous_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN previous_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN previous_score TYPE integer USING previous_score::integer;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'relationship_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN relationship_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN relationship_score TYPE integer USING relationship_score::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN relationship_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'score_change'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN score_change DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN score_change TYPE integer USING score_change::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN score_change SET DEFAULT (total_score - COALESCE(previous_score, 0))';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.lead_scores'::regclass AND a.attname = 'total_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN total_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.lead_scores ALTER COLUMN total_score TYPE integer USING total_score::integer;
    EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN total_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.life_events'::regclass AND a.attname = 'event_date'
      AND format_type(a.atttypid, a.atttypmod) = 'timestamp with time zone'
  ) THEN
    EXECUTE 'ALTER TABLE public.life_events ALTER COLUMN event_date DROP DEFAULT';
    BEGIN
      ALTER TABLE public.life_events ALTER COLUMN event_date TYPE date USING event_date::date;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.login_attempts'::regclass AND a.attname = 'ip_address'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.login_attempts ALTER COLUMN ip_address DROP DEFAULT';
    BEGIN
      ALTER TABLE public.login_attempts ALTER COLUMN ip_address TYPE inet USING ip_address::inet;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.password_reset_requests'::regclass AND a.attname = 'ip_address'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.password_reset_requests ALTER COLUMN ip_address DROP DEFAULT';
    BEGIN
      ALTER TABLE public.password_reset_requests ALTER COLUMN ip_address TYPE inet USING ip_address::inet;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.purchase_history'::regclass AND a.attname = 'purchase_date'
      AND format_type(a.atttypid, a.atttypmod) = 'timestamp with time zone'
  ) THEN
    EXECUTE 'ALTER TABLE public.purchase_history ALTER COLUMN purchase_date DROP DEFAULT';
    BEGIN
      ALTER TABLE public.purchase_history ALTER COLUMN purchase_date TYPE date USING purchase_date::date;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;



DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.sales_opportunities'::regclass AND a.attname = 'confidence_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric'
  ) THEN
    EXECUTE 'ALTER TABLE public.sales_opportunities ALTER COLUMN confidence_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.sales_opportunities ALTER COLUMN confidence_score TYPE integer USING confidence_score::integer;
    EXECUTE 'ALTER TABLE public.sales_opportunities ALTER COLUMN confidence_score SET DEFAULT 50';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.sales_opportunities'::regclass AND a.attname = 'due_date'
      AND format_type(a.atttypid, a.atttypmod) = 'timestamp with time zone'
  ) THEN
    EXECUTE 'ALTER TABLE public.sales_opportunities ALTER COLUMN due_date DROP DEFAULT';
    BEGIN
      ALTER TABLE public.sales_opportunities ALTER COLUMN due_date TYPE date USING due_date::date;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.tasks'::regclass AND a.attname = 'due_date'
      AND format_type(a.atttypid, a.atttypmod) = 'timestamp with time zone'
  ) THEN
    EXECUTE 'ALTER TABLE public.tasks ALTER COLUMN due_date DROP DEFAULT';
    BEGIN
      ALTER TABLE public.tasks ALTER COLUMN due_date TYPE date USING due_date::date;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.vak_analysis_history'::regclass AND a.attname = 'auditory_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN auditory_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.vak_analysis_history ALTER COLUMN auditory_score TYPE integer USING auditory_score::integer;
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN auditory_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.vak_analysis_history'::regclass AND a.attname = 'digital_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN digital_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.vak_analysis_history ALTER COLUMN digital_score TYPE integer USING digital_score::integer;
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN digital_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.vak_analysis_history'::regclass AND a.attname = 'kinesthetic_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN kinesthetic_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.vak_analysis_history ALTER COLUMN kinesthetic_score TYPE integer USING kinesthetic_score::integer;
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN kinesthetic_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.vak_analysis_history'::regclass AND a.attname = 'visual_score'
      AND format_type(a.atttypid, a.atttypmod) = 'numeric(5,2)'
  ) THEN
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN visual_score DROP DEFAULT';
    BEGIN
      ALTER TABLE public.vak_analysis_history ALTER COLUMN visual_score TYPE integer USING visual_score::integer;
    EXECUTE 'ALTER TABLE public.vak_analysis_history ALTER COLUMN visual_score SET DEFAULT 0';
    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.visit_checkins'::regclass AND a.attname = 'latitude'
      AND format_type(a.atttypid, a.atttypmod) = 'double precision'
  ) THEN
    EXECUTE 'ALTER TABLE public.visit_checkins ALTER COLUMN latitude DROP DEFAULT';
    BEGIN
      ALTER TABLE public.visit_checkins ALTER COLUMN latitude TYPE numeric(10,7) USING latitude::numeric(10,7);

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.visit_checkins'::regclass AND a.attname = 'longitude'
      AND format_type(a.atttypid, a.atttypmod) = 'double precision'
  ) THEN
    EXECUTE 'ALTER TABLE public.visit_checkins ALTER COLUMN longitude DROP DEFAULT';
    BEGIN
      ALTER TABLE public.visit_checkins ALTER COLUMN longitude TYPE numeric(10,7) USING longitude::numeric(10,7);

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;

DO $do$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_attribute a
    WHERE a.attrelid = 'public.webauthn_credentials'::regclass AND a.attname = 'public_key'
      AND format_type(a.atttypid, a.atttypmod) = 'text'
  ) THEN
    EXECUTE 'ALTER TABLE public.webauthn_credentials ALTER COLUMN public_key DROP DEFAULT';
    BEGIN
      ALTER TABLE public.webauthn_credentials ALTER COLUMN public_key TYPE bytea USING public_key::bytea;

    EXCEPTION WHEN dependent_objects_still_exist OR feature_not_supported OR cannot_coerce THEN NULL;
    END;
  END IF;
END
$do$;
