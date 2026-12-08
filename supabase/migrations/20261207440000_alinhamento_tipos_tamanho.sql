-- Alinhamento de tamanho/precisao de coluna com producao (2026-12-08)
--
-- Medicao (6.355 colunas comuns entre producao e replay): 19 colunas tem
-- limite/precisao no replay que producao nao tem, ou tem menor. Ou seja, o
-- replay REJEITARIA valores que producao ACEITA (nome longo, percentual >
-- 9.99, valor > 9.999.999.999,99). lead_scores.score_change ja foi alinhada
-- para integer em 20261207420000_alinhamento_tipos_pendentes.sql.
--
-- Esta migration APENAS ALARGA tipos (nunca estreita), entao nenhum dado e
-- perdido e nenhum valor passa a ser invalido.
--
-- influence_score: a coluna e citada no trigger trg_sync_social_insight
-- (UPDATE OF ... influence_score), que o Postgres bloqueia a troca de tipo.
-- O trigger e recriado a partir de pg_get_triggerdef, sem copia manual de DDL.
--
-- 3 colunas dependem de view e ficam documentadas como pendencia:
--   contact_preferences.preferred_channel -> vw_singu_communication_intel
--   disc_conversion_metrics.conversion_rate -> vw_singu_disc_dashboard
--   products.unit_price -> vw_produtos
-- Ampliar exigiria DROP VIEW + CREATE VIEW, o que descarta os GRANTs e
-- COMMENTs das views; medido em producao, nenhum dado atual excede os limites
-- atuais dessas 3 colunas (preferred_channel e conversion_rate nao tem
-- valores, unit_price maximo 1776.80), entao a pendencia nao bloqueia nada.

DO $tam$
DECLARE
  r record;
  v_atual text;
  v_trg_ddl text;
BEGIN
  SELECT pg_get_triggerdef(oid) INTO v_trg_ddl
    FROM pg_trigger
   WHERE tgname = 'trg_sync_social_insight'
     AND tgrelid = 'public.social_behavior_analysis'::regclass
     AND NOT tgisinternal;

  IF v_trg_ddl IS NOT NULL THEN
    EXECUTE 'DROP TRIGGER trg_sync_social_insight ON public.social_behavior_analysis';
  END IF;

  FOR r IN
    SELECT * FROM (VALUES
      ('contact_cadence', 'priority', 'character varying'),
      ('contact_preferences', 'preferred_channel', 'character varying'),
      ('disc_conversion_metrics', 'average_compatibility_score', 'numeric'),
      ('disc_conversion_metrics', 'average_relationship_score', 'numeric'),
      ('disc_conversion_metrics', 'conversion_rate', 'numeric'),
      ('products', 'cost_price', 'numeric(15,2)'),
      ('products', 'unit_price', 'numeric(15,2)'),
      ('purchase_history', 'amount', 'numeric'),
      ('rfm_history', 'total_monetary_value', 'numeric'),
      ('rfm_metrics', 'average_monetary_value', 'numeric'),
      ('rfm_metrics', 'average_rfm_score', 'numeric'),
      ('rfm_metrics', 'total_revenue', 'numeric'),
      ('score_history', 'previous_value', 'numeric'),
      ('score_history', 'score_value', 'numeric'),
      ('social_behavior_analysis', 'confidence', 'numeric'),
      ('social_behavior_analysis', 'influence_score', 'numeric'),
      ('social_behavior_analysis', 'sentiment_score', 'numeric'),
      ('social_life_events', 'confidence', 'numeric')
    ) AS v(tab, col, alvo)
  LOOP
    v_atual := NULL;
    SELECT format_type(a.atttypid, a.atttypmod) INTO v_atual
      FROM pg_attribute a
      JOIN pg_class c ON c.oid = a.attrelid
     WHERE c.relname = r.tab
       AND c.relnamespace = 'public'::regnamespace
       AND a.attname = r.col
       AND a.attnum > 0
       AND NOT a.attisdropped
       AND a.attgenerated::text = '';

    IF v_atual IS NULL OR v_atual = r.alvo THEN
      CONTINUE;
    END IF;

    BEGIN
      EXECUTE format('ALTER TABLE public.%I ALTER COLUMN %I DROP DEFAULT', r.tab, r.col);
    EXCEPTION WHEN others THEN
      NULL;
    END;

    BEGIN
      EXECUTE format('ALTER TABLE public.%I ALTER COLUMN %I TYPE %s', r.tab, r.col, r.alvo);
      RAISE NOTICE '% . %: % -> %', r.tab, r.col, v_atual, r.alvo;
    EXCEPTION WHEN others THEN
      RAISE NOTICE '% . % mantido em %: %', r.tab, r.col, v_atual, SQLERRM;
    END;
  END LOOP;

  IF v_trg_ddl IS NOT NULL THEN
    EXECUTE v_trg_ddl;
    RAISE NOTICE 'trigger trg_sync_social_insight recriado';
  END IF;
END
$tam$;