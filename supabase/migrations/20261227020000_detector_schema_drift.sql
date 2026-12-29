-- BANC-020 / INFR-159: detector de divergencia de schema.
-- A tela /admin/schema-drift e o banner leem public.schema_drift_alerts, mas nada gravava nela.
--
-- public.detectar_schema_drift() compara as tabelas de `public` (tabela, coluna, tipo e RLS) com a
-- linha de base em public.schema_drift_baseline, grava um alerta por diferenca e atualiza a linha
-- de base. Cada mudanca e avisada uma unica vez; com um alerta igual ainda aberto, nao duplica.
-- Linha de base vazia = primeira carga: grava o estado atual e nao alerta.
--
-- Fora da comparacao (mudam sozinhas, seriam falso positivo): particoes (criadas e apagadas por
-- cron), tabelas de extensao e tabelas iniciadas por "_" (carga/staging, como no rls-coverage).
--
-- SECURITY INVOKER de proposito: quem executa e o pg_cron, como dono das tabelas.
-- Idempotente: pode ser reaplicada sem erro.

BEGIN;

CREATE TABLE IF NOT EXISTS public.schema_drift_baseline (
  table_name text PRIMARY KEY,
  rls_enabled boolean NOT NULL,
  columns jsonb NOT NULL,
  captured_at timestamptz NOT NULL DEFAULT now()
);

COMMENT ON TABLE public.schema_drift_baseline IS
  'Linha de base do detector de schema drift: uma linha por tabela de public. Interna.';

ALTER TABLE public.schema_drift_baseline ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.schema_drift_baseline FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.schema_drift_baseline TO service_role;

DROP POLICY IF EXISTS schema_drift_baseline_service_only ON public.schema_drift_baseline;
CREATE POLICY schema_drift_baseline_service_only ON public.schema_drift_baseline
  FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE OR REPLACE FUNCTION public.detectar_schema_drift()
RETURNS integer
LANGUAGE plpgsql
SECURITY INVOKER
-- search_path fixo: format_type() qualifica os tipos sempre do mesmo jeito, seja quem for o chamador.
SET search_path = pg_catalog, pg_temp
AS $function$
DECLARE
  v_novos integer;
BEGIN
  -- Duas execucoes simultaneas (cron + chamada manual) duplicariam alertas.
  PERFORM pg_advisory_xact_lock(hashtext('detectar_schema_drift'));

  WITH atual AS (
    SELECT c.relname::text AS table_name,
           c.relrowsecurity AS rls_enabled,
           coalesce(
             jsonb_object_agg(a.attname, format_type(a.atttypid, a.atttypmod))
               FILTER (WHERE a.attname IS NOT NULL),
             '{}'::jsonb
           ) AS columns
      FROM pg_class c
      LEFT JOIN pg_attribute a
        ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
     WHERE c.relnamespace = 'public'::regnamespace
       AND c.relkind IN ('r', 'p')
       AND NOT c.relispartition
       AND left(c.relname, 1) <> '_'
       AND NOT EXISTS (
         SELECT 1 FROM pg_depend d
          WHERE d.classid = 'pg_class'::regclass AND d.objid = c.oid AND d.deptype = 'e'
       )
     GROUP BY c.oid
  ),
  par AS (
    SELECT table_name,
           a.table_name IS NOT NULL AS existe,
           b.table_name IS NOT NULL AS na_base,
           a.rls_enabled AS rls_atual,
           b.rls_enabled AS rls_base,
           a.columns AS colunas_atuais,
           b.columns AS colunas_base
      FROM atual a
      FULL JOIN public.schema_drift_baseline b USING (table_name)
  ),
  mudancas (error_type, entity_type, entity_name, error_message) AS (
    SELECT 'new_table', 'tabela', table_name,
           CASE WHEN rls_atual THEN 'Tabela nova no banco (RLS ativada)'
                ELSE 'Tabela nova no banco (RLS desativada)' END
      FROM par WHERE NOT na_base
    UNION ALL
    SELECT 'missing_table', 'tabela', table_name, 'Tabela não existe mais no banco'
      FROM par WHERE NOT existe
    UNION ALL
    SELECT CASE WHEN rls_atual THEN 'rls_enabled' ELSE 'rls_disabled' END, 'tabela', table_name,
           CASE WHEN rls_atual THEN 'RLS foi ativada' ELSE 'RLS foi desativada' END
      FROM par WHERE existe AND na_base AND rls_atual <> rls_base
    UNION ALL
    SELECT CASE WHEN col.tipo_base IS NULL THEN 'new_column'
                WHEN col.tipo_atual IS NULL THEN 'missing_column'
                ELSE 'type_mismatch' END,
           'coluna',
           p.table_name || '.' || col.nome,
           CASE WHEN col.tipo_base IS NULL THEN 'Coluna nova do tipo ' || col.tipo_atual
                WHEN col.tipo_atual IS NULL THEN 'Coluna removida (era do tipo ' || col.tipo_base || ')'
                ELSE 'Tipo mudou de ' || col.tipo_base || ' para ' || col.tipo_atual END
      FROM par p
     CROSS JOIN LATERAL (
       SELECT key AS nome, b.value AS tipo_base, a.value AS tipo_atual
         FROM jsonb_each_text(p.colunas_base) b
         FULL JOIN jsonb_each_text(p.colunas_atuais) a USING (key)
     ) col
     WHERE p.existe AND p.na_base AND col.tipo_base IS DISTINCT FROM col.tipo_atual
  ),
  alertas AS (
    INSERT INTO public.schema_drift_alerts (error_type, entity_type, entity_name, error_message)
    SELECT m.error_type, m.entity_type, m.entity_name, m.error_message
      FROM mudancas m
     WHERE EXISTS (SELECT 1 FROM public.schema_drift_baseline)
       AND NOT EXISTS (
         SELECT 1 FROM public.schema_drift_alerts x
          WHERE x.resolved IS NOT TRUE
            AND x.error_type = m.error_type
            AND x.entity_type = m.entity_type
            AND x.entity_name = m.entity_name
            AND x.error_message = m.error_message
       )
    RETURNING 1
  ),
  removidas AS (
    DELETE FROM public.schema_drift_baseline b
     WHERE NOT EXISTS (SELECT 1 FROM atual a WHERE a.table_name = b.table_name)
  ),
  gravadas AS (
    INSERT INTO public.schema_drift_baseline AS b (table_name, rls_enabled, columns)
    SELECT table_name, rls_enabled, columns FROM atual
    ON CONFLICT (table_name) DO UPDATE
      SET rls_enabled = excluded.rls_enabled,
          columns = excluded.columns,
          captured_at = now()
      WHERE (b.rls_enabled, b.columns) IS DISTINCT FROM (excluded.rls_enabled, excluded.columns)
  )
  SELECT count(*) INTO v_novos FROM alertas;

  RETURN v_novos;
END
$function$;

REVOKE ALL ON FUNCTION public.detectar_schema_drift() FROM PUBLIC, anon, authenticated;

-- Primeira carga da linha de base (sem alertas). Em reaplicacao, compara normalmente.
SELECT public.detectar_schema_drift();

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-schema-drift';
SELECT cron.schedule('singu-schema-drift', '53 * * * *', $c$SELECT public.detectar_schema_drift();$c$);

COMMIT;

-- DOWN MIGRATION (Rollback)
/*
BEGIN;
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-schema-drift';
DROP FUNCTION IF EXISTS public.detectar_schema_drift();
DROP TABLE IF EXISTS public.schema_drift_baseline;
COMMIT;
*/
