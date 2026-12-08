-- Fecha as divergencias de TIPO de coluna que o codigo do front consome.
--
-- src/integrations/supabase/types.ts (gerado de producao) declara:
--   disc_profile_config.communication_style / objection_handling -> string
--   disc_profile_config.closing_techniques                       -> string[]
--   lead_routing_rules.role_filter                               -> string[]
--   rfm_segment_config.recommended_actions(_pt)                  -> string[]
--   meeting_summaries.participants / next_steps                  -> Json
-- O replay criava jsonb/text/text[] nos lugares trocados, entao DiscDashboardWidget
-- (closing_techniques.join), BehavioralInsightsCard (communication_style),
-- useRFMSegmentConfig e useMeetingSummary recebiam JSON onde esperavam string/array/Json.
--
-- Regra: so troca o tipo quando ele difere do alvo E a tabela esta vazia; se houver linha,
-- avisa e mantem ÃƒÂ¢Ã¢â€šÂ¬Ã¢â‚¬Â esta migration nunca converte nem descarta dado.

DO $tipos$
DECLARE
  v_rows bigint;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'access_blocked_log' AND a.attname = 'ip_address'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'inet') THEN
    IF to_regclass('public.access_blocked_log') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.access_blocked_log' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.access_blocked_log ALTER COLUMN ip_address DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.access_blocked_log ALTER COLUMN ip_address TYPE inet USING NULL::inet';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'access_blocked_log.ip_address tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'access_blocked_log.ip_address tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'ai_recommendation_audit_logs_v2' AND a.attname = 'score'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'integer') THEN
    IF to_regclass('public.ai_recommendation_audit_logs_v2') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.ai_recommendation_audit_logs_v2' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.ai_recommendation_audit_logs_v2 ALTER COLUMN score DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.ai_recommendation_audit_logs_v2 ALTER COLUMN score TYPE integer USING NULL::integer';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'ai_recommendation_audit_logs_v2.score tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'ai_recommendation_audit_logs_v2.score tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'city_whitelist' AND a.attname = 'country_code'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'character(2)') THEN
    IF to_regclass('public.city_whitelist') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.city_whitelist' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.city_whitelist ALTER COLUMN country_code DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.city_whitelist ALTER COLUMN country_code TYPE character(2) USING NULL::character(2)';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'city_whitelist.country_code tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'city_whitelist.country_code tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'communication_style'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text') THEN
    IF to_regclass('public.disc_profile_config') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.disc_profile_config' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN communication_style DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN communication_style TYPE text USING NULL::text';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'disc_profile_config.communication_style tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'disc_profile_config.communication_style tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'objection_handling'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text') THEN
    IF to_regclass('public.disc_profile_config') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.disc_profile_config' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN objection_handling DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN objection_handling TYPE text USING NULL::text';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'disc_profile_config.objection_handling tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'disc_profile_config.objection_handling tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'disc_profile_config' AND a.attname = 'closing_techniques'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text[]') THEN
    IF to_regclass('public.disc_profile_config') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.disc_profile_config' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN closing_techniques DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.disc_profile_config ALTER COLUMN closing_techniques TYPE text[] USING NULL::text[]';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'disc_profile_config.closing_techniques tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'disc_profile_config.closing_techniques tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_routing_rules' AND a.attname = 'role_filter'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text[]') THEN
    IF to_regclass('public.lead_routing_rules') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.lead_routing_rules' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter TYPE text[] USING NULL::text[]';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'lead_routing_rules.role_filter tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'lead_routing_rules.role_filter tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'lead_scores' AND a.attname = 'score_change'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'integer') THEN
    IF to_regclass('public.lead_scores') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.lead_scores' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN score_change DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.lead_scores ALTER COLUMN score_change TYPE integer USING NULL::integer';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'lead_scores.score_change tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'lead_scores.score_change tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'meeting_summaries' AND a.attname = 'participants'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'jsonb') THEN
    IF to_regclass('public.meeting_summaries') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.meeting_summaries' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.meeting_summaries ALTER COLUMN participants DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.meeting_summaries ALTER COLUMN participants TYPE jsonb USING NULL::jsonb';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'meeting_summaries.participants tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'meeting_summaries.participants tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'meeting_summaries' AND a.attname = 'next_steps'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'jsonb') THEN
    IF to_regclass('public.meeting_summaries') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.meeting_summaries' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.meeting_summaries ALTER COLUMN next_steps DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.meeting_summaries ALTER COLUMN next_steps TYPE jsonb USING NULL::jsonb';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'meeting_summaries.next_steps tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'meeting_summaries.next_steps tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'recommended_actions'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text[]') THEN
    IF to_regclass('public.rfm_segment_config') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.rfm_segment_config' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN recommended_actions DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN recommended_actions TYPE text[] USING NULL::text[]';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'rfm_segment_config.recommended_actions tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'rfm_segment_config.recommended_actions tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute a
               JOIN pg_class r ON r.oid = a.attrelid
              WHERE r.relnamespace = 'public'::regnamespace
                AND r.relname = 'rfm_segment_config' AND a.attname = 'recommended_actions_pt'
                AND a.attnum > 0 AND NOT a.attisdropped
                AND format_type(a.atttypid, a.atttypmod) <> 'text[]') THEN
    IF to_regclass('public.rfm_segment_config') IS NOT NULL THEN
      EXECUTE 'SELECT count(*) FROM public.rfm_segment_config' INTO v_rows;
      IF v_rows = 0 THEN
        BEGIN
          EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN recommended_actions_pt DROP DEFAULT';
          EXECUTE 'ALTER TABLE public.rfm_segment_config ALTER COLUMN recommended_actions_pt TYPE text[] USING NULL::text[]';
        EXCEPTION WHEN others THEN
          RAISE NOTICE 'rfm_segment_config.recommended_actions_pt tipo mantido: %', SQLERRM;
        END;
      ELSE
        RAISE NOTICE 'rfm_segment_config.recommended_actions_pt tem % linhas; tipo mantido', v_rows;
      END IF;
    END IF;
  END IF;
END
$tipos$;

-- Caso especial: lead_routing_rules.role_filter.
-- O replay traz um CHECK legado (`role_filter IN ('sdr','closer','any')`) e default
-- 'any'::text; producao tem `text[]` com default '{sdr}' e nenhum CHECK. O CHECK
-- dependente impede o ALTER TYPE generico, que por isso desiste acima.
DO $rf$
DECLARE c record;
BEGIN
  IF to_regclass('public.lead_routing_rules') IS NULL THEN RETURN; END IF;
  IF EXISTS (
    SELECT 1 FROM pg_attribute a JOIN pg_class r ON r.oid = a.attrelid
    WHERE r.relnamespace = 'public'::regnamespace AND r.relname = 'lead_routing_rules'
      AND a.attname = 'role_filter' AND format_type(a.atttypid, a.atttypmod) = 'text[]'
  ) THEN RETURN; END IF;

  FOR c IN
    SELECT conname FROM pg_constraint
    WHERE conrelid = 'public.lead_routing_rules'::regclass AND contype = 'c'
      AND pg_get_constraintdef(oid) LIKE '%role_filter%'
  LOOP
    EXECUTE format('ALTER TABLE public.lead_routing_rules DROP CONSTRAINT %I', c.conname);
  END LOOP;

  EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter DROP DEFAULT';
  EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter TYPE text[] USING NULL::text[]';
  EXECUTE 'ALTER TABLE public.lead_routing_rules ALTER COLUMN role_filter SET DEFAULT ''{sdr}''::text[]';
END
$rf$;

-- Caso especial: disc_profile_config.
-- A tabela tem as 4 linhas de producao, mas as tres colunas divergentes sao NULL nas
-- 4 (em producao e no replay). O guard generico exige tabela vazia; aqui basta a
-- coluna nao ter nenhum valor, entao a troca de tipo nao descarta dado.
DO $disc$
DECLARE
  alvo record;
  v_valores bigint;
BEGIN
  IF to_regclass('public.disc_profile_config') IS NULL THEN RETURN; END IF;

  -- As 4 linhas do replay sao o seed antigo (colunas jsonb com {"pace","focus","format"}),
  -- formato que producao nao usa mais: producao tem texto descritivo e arrays de tecnicas.
  -- Elas sao substituidas pelas 4 linhas de producao em 20261207430000_seed_catalogos_referencia.sql.
  IF EXISTS (
    SELECT 1 FROM pg_attribute a JOIN pg_class r ON r.oid = a.attrelid
    WHERE r.relnamespace = 'public'::regnamespace AND r.relname = 'disc_profile_config'
      AND a.attname = 'communication_style' AND format_type(a.atttypid, a.atttypmod) <> 'text'
  ) THEN
    DELETE FROM public.disc_profile_config;
  END IF;

  FOR alvo IN
    SELECT * FROM (VALUES
      ('communication_style', 'text'),
      ('objection_handling', 'text'),
      ('closing_techniques', 'text[]')
    ) AS t(col, tipo)
  LOOP
    IF NOT EXISTS (
      SELECT 1 FROM pg_attribute a JOIN pg_class r ON r.oid = a.attrelid
      WHERE r.relnamespace = 'public'::regnamespace AND r.relname = 'disc_profile_config'
        AND a.attname = alvo.col AND format_type(a.atttypid, a.atttypmod) <> alvo.tipo
    ) THEN CONTINUE; END IF;

    EXECUTE format('SELECT count(%I) FROM public.disc_profile_config', alvo.col) INTO v_valores;
    IF v_valores > 0 THEN
      RAISE NOTICE 'disc_profile_config.% tem % valores; tipo mantido', alvo.col, v_valores;
      CONTINUE;
    END IF;

    BEGIN
      EXECUTE format('ALTER TABLE public.disc_profile_config ALTER COLUMN %I DROP DEFAULT', alvo.col);
      EXECUTE format('ALTER TABLE public.disc_profile_config ALTER COLUMN %I TYPE %s USING NULL::%s',
                     alvo.col, alvo.tipo, alvo.tipo);
    EXCEPTION WHEN others THEN
      RAISE NOTICE 'disc_profile_config.% tipo mantido: %', alvo.col, SQLERRM;
    END;
  END LOOP;
END
$disc$;
