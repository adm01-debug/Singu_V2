-- Reconcilia o schema com o que a UI realmente consome.
--
-- Varredura de todo o src/ cruzando cada .from(t).select(...) com o catalogo
-- real do banco (replay das 1233 migrations) apontou 28 tabelas que a aplicacao
-- consulta e o banco nao serve: 5 telas inteiras em erro 42703 (YourDay,
-- Deal Rooms, ABM, Ficha 360, Mapa) e 4 tabelas que moraram para _dormant sem o
-- front acompanhar (support_tickets, sequences, landing_pages, document_signatures).
--
-- A regra aqui e aditiva e idempotente: nenhuma coluna existente e alterada, so
-- o que falta e criado, sempre com o nome exato que o TypeScript le. Nada e
-- dropado -- o que sobra vira divida mapeada, nunca perda de dado.

-- abm_buying_committee
ALTER TABLE public.abm_buying_committee
  ADD COLUMN IF NOT EXISTS committee_role TEXT;

-- abm_whitespace_opportunities
ALTER TABLE public.abm_whitespace_opportunities
  ADD COLUMN IF NOT EXISTS objectives        JSONB,
  ADD COLUMN IF NOT EXISTS strategies        JSONB,
  ADD COLUMN IF NOT EXISTS milestones        JSONB,
  ADD COLUMN IF NOT EXISTS key_stakeholders  JSONB,
  ADD COLUMN IF NOT EXISTS target_revenue    NUMERIC,
  ADD COLUMN IF NOT EXISTS goal              TEXT,
  ADD COLUMN IF NOT EXISTS start_date        DATE,
  ADD COLUMN IF NOT EXISTS end_date          DATE,
  ADD COLUMN IF NOT EXISTS template_type     TEXT;

-- coaching_scorecards
ALTER TABLE public.coaching_scorecards
  ADD COLUMN IF NOT EXISTS contact_id        UUID,
  ADD COLUMN IF NOT EXISTS interaction_id    UUID,
  ADD COLUMN IF NOT EXISTS coaching_score    INTEGER,
  ADD COLUMN IF NOT EXISTS sentiment_overall TEXT,
  ADD COLUMN IF NOT EXISTS talk_ratio_rep    NUMERIC,
  ADD COLUMN IF NOT EXISTS topics            JSONB,
  ADD COLUMN IF NOT EXISTS objections        JSONB,
  ADD COLUMN IF NOT EXISTS analyzed_at       TIMESTAMPTZ;

-- customer_health_scores: o repo nunca teve esta tabela; a producao ja a criou
-- no formato abaixo (company_id + score_date unicos). Reconstruimos identico.
DO $do$
BEGIN
  IF to_regclass('public.customer_health_scores') IS NULL THEN
    CREATE TABLE public.customer_health_scores (
      id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      company_id          UUID REFERENCES public.companies(id) ON DELETE CASCADE,
      score_date          DATE DEFAULT CURRENT_DATE,
      health_score        INTEGER DEFAULT 0,
      engagement_level    TEXT,
      satisfaction_score  INTEGER,
      product_usage_score INTEGER,
      relationship_score  INTEGER,
      payment_score       INTEGER,
      risk_factors        JSONB DEFAULT '[]'::jsonb,
      opportunities       JSONB DEFAULT '[]'::jsonb,
      recommended_actions JSONB DEFAULT '[]'::jsonb,
      created_at          TIMESTAMPTZ DEFAULT now()
    );
  END IF;
END $do$;
ALTER TABLE public.customer_health_scores
  ADD COLUMN IF NOT EXISTS score_date          DATE DEFAULT CURRENT_DATE,
  ADD COLUMN IF NOT EXISTS health_score        INTEGER DEFAULT 0,
  ADD COLUMN IF NOT EXISTS engagement_level    TEXT,
  ADD COLUMN IF NOT EXISTS satisfaction_score  INTEGER,
  ADD COLUMN IF NOT EXISTS product_usage_score INTEGER,
  ADD COLUMN IF NOT EXISTS relationship_score  INTEGER,
  ADD COLUMN IF NOT EXISTS payment_score       INTEGER,
  ADD COLUMN IF NOT EXISTS risk_factors        JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS opportunities       JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS recommended_actions JSONB DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS user_id             UUID DEFAULT auth.uid();
CREATE INDEX IF NOT EXISTS idx_chs_company ON public.customer_health_scores(company_id);
CREATE INDEX IF NOT EXISTS idx_chs_user    ON public.customer_health_scores(user_id);

-- deal_rooms
ALTER TABLE public.deal_rooms
  ADD COLUMN IF NOT EXISTS due_date          DATE,
  ADD COLUMN IF NOT EXISTS owner_side        TEXT,
  ADD COLUMN IF NOT EXISTS completed_at      TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS completed_by_side TEXT;

-- deal_room_milestones (o front le como stakeholder do room)
ALTER TABLE public.deal_room_milestones
  ADD COLUMN IF NOT EXISTS contact_id       UUID,
  ADD COLUMN IF NOT EXISTS email            TEXT,
  ADD COLUMN IF NOT EXISTS role_title       TEXT,
  ADD COLUMN IF NOT EXISTS influence        TEXT,
  ADD COLUMN IF NOT EXISTS side             TEXT,
  ADD COLUMN IF NOT EXISTS name             TEXT,
  ADD COLUMN IF NOT EXISTS notes            TEXT,
  ADD COLUMN IF NOT EXISTS engagement_score INTEGER;

-- deal_room_stakeholders (anexos do room)
ALTER TABLE public.deal_room_stakeholders
  ADD COLUMN IF NOT EXISTS title            TEXT,
  ADD COLUMN IF NOT EXISTS file_path        TEXT,
  ADD COLUMN IF NOT EXISTS file_size        BIGINT,
  ADD COLUMN IF NOT EXISTS file_type        TEXT,
  ADD COLUMN IF NOT EXISTS uploaded_by_side TEXT;

-- disc_analysis_history
ALTER TABLE public.disc_analysis_history
  ADD COLUMN IF NOT EXISTS behavior JSONB;

-- incoming_webhook_logs
DO $do$
BEGIN
  IF to_regclass('public.incoming_webhook_logs') IS NULL THEN
    CREATE TABLE public.incoming_webhook_logs (
      id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id       UUID NOT NULL DEFAULT auth.uid(),
      webhook_id    UUID REFERENCES public.incoming_webhooks(id) ON DELETE CASCADE,
      status        TEXT NOT NULL DEFAULT 'received',
      http_status   INTEGER,
      latency_ms    INTEGER,
      source_ip     TEXT,
      payload       JSONB,
      response      JSONB,
      error_message TEXT,
      created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  END IF;
END $do$;
CREATE INDEX IF NOT EXISTS idx_iwl_webhook ON public.incoming_webhook_logs(webhook_id, created_at DESC);

-- lead_score_rules
ALTER TABLE public.lead_score_rules
  ADD COLUMN IF NOT EXISTS grade     TEXT,
  ADD COLUMN IF NOT EXISTS min_score INTEGER;

ALTER TABLE public.lead_score_threshold_automations
  ADD COLUMN IF NOT EXISTS fired_at      TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS success       BOOLEAN,
  ADD COLUMN IF NOT EXISTS action_result JSONB;

-- mql_criteria (qualificacao por contato)
ALTER TABLE public.mql_criteria
  ADD COLUMN IF NOT EXISTS contact_id     UUID,
  ADD COLUMN IF NOT EXISTS criteria_id    UUID,
  ADD COLUMN IF NOT EXISTS status         TEXT,
  ADD COLUMN IF NOT EXISTS reason         TEXT,
  ADD COLUMN IF NOT EXISTS notes          TEXT,
  ADD COLUMN IF NOT EXISTS score_snapshot INTEGER,
  ADD COLUMN IF NOT EXISTS qualified_at   TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS handoff_at     TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS handoff_to     TEXT;

-- win_loss_records (taxonomia de motivo)
ALTER TABLE public.win_loss_records
  ADD COLUMN IF NOT EXISTS label        TEXT,
  ADD COLUMN IF NOT EXISTS category     TEXT,
  ADD COLUMN IF NOT EXISTS active       BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS outcome_type TEXT,
  ADD COLUMN IF NOT EXISTS sort_order   INTEGER NOT NULL DEFAULT 0;

-- sequences e sequence_steps
ALTER TABLE public.sequences
  ADD COLUMN IF NOT EXISTS channel            TEXT,
  ADD COLUMN IF NOT EXISTS subject            TEXT,
  ADD COLUMN IF NOT EXISTS message_template   TEXT,
  ADD COLUMN IF NOT EXISTS delay_hours        INTEGER,
  ADD COLUMN IF NOT EXISTS delay_days         INTEGER,
  ADD COLUMN IF NOT EXISTS condition_type     TEXT,
  ADD COLUMN IF NOT EXISTS condition_wait_hours INTEGER,
  ADD COLUMN IF NOT EXISTS branch_on_yes_step INTEGER,
  ADD COLUMN IF NOT EXISTS branch_on_no_step  INTEGER,
  ADD COLUMN IF NOT EXISTS notes              TEXT;

DO $do$
BEGIN
  IF to_regclass('public.sequence_steps') IS NULL THEN
    CREATE TABLE public.sequence_steps (
      id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id          UUID NOT NULL DEFAULT auth.uid(),
      sequence_id      UUID NOT NULL REFERENCES public.sequences(id) ON DELETE CASCADE,
      step_order       INTEGER NOT NULL DEFAULT 1,
      channel          TEXT,
      subject          TEXT,
      message_template TEXT,
      delay_hours      INTEGER,
      condition_type   TEXT,
      created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  END IF;
END $do$;
ALTER TABLE public.sequence_steps
  ADD COLUMN IF NOT EXISTS step_order          INTEGER NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS channel             TEXT,
  ADD COLUMN IF NOT EXISTS subject             TEXT,
  ADD COLUMN IF NOT EXISTS message_template    TEXT,
  ADD COLUMN IF NOT EXISTS delay_hours         INTEGER,
  ADD COLUMN IF NOT EXISTS delay_days          INTEGER,
  ADD COLUMN IF NOT EXISTS condition_type      TEXT,
  ADD COLUMN IF NOT EXISTS condition_wait_hours INTEGER,
  ADD COLUMN IF NOT EXISTS branch_on_yes_step  INTEGER,
  ADD COLUMN IF NOT EXISTS branch_on_no_step   INTEGER,
  ADD COLUMN IF NOT EXISTS notes               TEXT;
CREATE INDEX IF NOT EXISTS idx_sequence_steps_seq ON public.sequence_steps(sequence_id, step_order);

-- ticket_comments
DO $do$
BEGIN
  IF to_regclass('public.ticket_comments') IS NULL THEN
    CREATE TABLE public.ticket_comments (
      id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id     UUID NOT NULL DEFAULT auth.uid(),
      ticket_id   UUID NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
      content     TEXT NOT NULL,
      is_internal BOOLEAN NOT NULL DEFAULT false,
      created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  END IF;
END $do$;
CREATE INDEX IF NOT EXISTS idx_tc_ticket ON public.ticket_comments(ticket_id, created_at);

-- landing_pages e submissoes
ALTER TABLE public.landing_pages
  ADD COLUMN IF NOT EXISTS theme  JSONB,
  ADD COLUMN IF NOT EXISTS blocks JSONB;

DO $do$
BEGIN
  IF to_regclass('public.landing_page_submissions') IS NULL THEN
    CREATE TABLE public.landing_page_submissions (
      id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id         UUID NOT NULL DEFAULT auth.uid(),
      landing_page_id UUID NOT NULL REFERENCES public.landing_pages(id) ON DELETE CASCADE,
      email           TEXT,
      name            TEXT,
      phone           TEXT,
      data            JSONB,
      utm_source      TEXT,
      utm_medium      TEXT,
      utm_campaign    TEXT,
      created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  END IF;
END $do$;
CREATE INDEX IF NOT EXISTS idx_lps_page ON public.landing_page_submissions(landing_page_id, created_at DESC);

-- lead_magnet_downloads
DO $do$
BEGIN
  IF to_regclass('public.lead_magnet_downloads') IS NULL THEN
    CREATE TABLE public.lead_magnet_downloads (
      id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id       UUID NOT NULL DEFAULT auth.uid(),
      magnet_id     UUID NOT NULL REFERENCES public.lead_magnets(id) ON DELETE CASCADE,
      email         TEXT,
      name          TEXT,
      utm_source    TEXT,
      downloaded_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  END IF;
END $do$;
CREATE INDEX IF NOT EXISTS idx_lmd_magnet ON public.lead_magnet_downloads(magnet_id, downloaded_at DESC);

-- document_signatures
ALTER TABLE public.document_signatures
  ADD COLUMN IF NOT EXISTS usage_count INTEGER NOT NULL DEFAULT 0;

-- contact_relatives
ALTER TABLE public.contact_relatives
  ADD COLUMN IF NOT EXISTS trigger_word TEXT;

-- users: flags de rodizio
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS participa_rodizio_closer BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS participa_rodizio_sdr    BOOLEAN NOT NULL DEFAULT false;

-- role_permissions: mapa de permissoes por papel
ALTER TABLE public.role_permissions
  ADD COLUMN IF NOT EXISTS permissions JSONB NOT NULL DEFAULT '{}'::jsonb;

-- interactions.tipo NAO e criada: producao usa a coluna `type` e o front foi
-- corrigido para le-la (useInboundActivityHeatmap). Sinonimo duplicado viraria
-- duas verdades sobre o mesmo campo.

-- RLS + grants das tabelas criadas aqui.
-- incoming_webhook_logs fica de fora: já existe em produção com política propria
-- (service_role insere, admin le) e nao tem user_id por design.
DO $do$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'customer_health_scores','sequence_steps',
    'ticket_comments','landing_page_submissions','lead_magnet_downloads'
  ]
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON public.%I TO authenticated', t);
    EXECUTE format('GRANT ALL ON public.%I TO service_role', t);
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public' AND tablename = t AND policyname = t || '_owner_all'
    ) THEN
      EXECUTE format(
        'CREATE POLICY %I ON public.%I FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid())',
        t || '_owner_all', t
      );
    END IF;
  END LOOP;
END $do$;
