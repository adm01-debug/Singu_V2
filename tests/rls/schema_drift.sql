-- Contrato do detector de schema drift (20261227020000_detector_schema_drift).
-- Invariantes:
--   1. linha de base e funcao sao internas (nada para anon/authenticated) e o cron esta agendado;
--   2. linha de base vazia e carregada sem alertar;
--   3. tabela, coluna, tipo e RLS geram um alerta cada, uma unica vez;
--   4. alerta igual ainda aberto nao e duplicado; particao nao alerta.
-- Tudo dentro de transacao revertida: a tabela de sonda zz_drift_sonda nao persiste.
\set ON_ERROR_STOP on

BEGIN;

-- Quantos alertas da sonda existem com esse tipo (resolvidos ou nao).
CREATE FUNCTION pg_temp.alertas(_tipo text) RETURNS integer LANGUAGE sql AS $$
  SELECT count(*)::integer FROM public.schema_drift_alerts
   WHERE split_part(entity_name, '.', 1) LIKE 'zz\_drift\_sonda%' AND error_type = _tipo;
$$;

DO $test$
BEGIN
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.schema_drift_baseline'::regclass) THEN
    RAISE EXCEPTION 'RLS desligada em schema_drift_baseline';
  END IF;
  IF has_table_privilege('anon', 'public.schema_drift_baseline', 'select')
     OR has_table_privilege('authenticated', 'public.schema_drift_baseline', 'select, insert, update, delete') THEN
    RAISE EXCEPTION 'anon/authenticated com grant em schema_drift_baseline';
  END IF;
  IF has_function_privilege('anon', 'public.detectar_schema_drift()', 'execute')
     OR has_function_privilege('authenticated', 'public.detectar_schema_drift()', 'execute') THEN
    RAISE EXCEPTION 'anon/authenticated executam detectar_schema_drift';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM cron.job
                  WHERE jobname = 'singu-schema-drift' AND command LIKE '%detectar_schema_drift()%') THEN
    RAISE EXCEPTION 'cron singu-schema-drift ausente';
  END IF;

  -- Linha de base vazia: carrega sem alertar. O lock do detector vem antes do DELETE, na mesma
  -- ordem da funcao, para o cron nao entrar em deadlock com este teste.
  PERFORM pg_advisory_xact_lock(hashtext('detectar_schema_drift'));
  DELETE FROM public.schema_drift_baseline WHERE true;
  IF public.detectar_schema_drift() <> 0 THEN
    RAISE EXCEPTION 'primeira carga gerou alerta';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.schema_drift_baseline WHERE table_name = 'schema_drift_alerts') THEN
    RAISE EXCEPTION 'primeira carga nao gravou a linha de base';
  END IF;
  IF public.detectar_schema_drift() <> 0 THEN
    RAISE EXCEPTION 'alerta sem nenhuma mudanca';
  END IF;

  CREATE TABLE public.zz_drift_sonda (id integer, nome text);
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('new_table') <> 1 THEN
    RAISE EXCEPTION 'tabela nova deveria gerar exatamente 1 alerta';
  END IF;
  IF public.detectar_schema_drift() <> 0 THEN
    RAISE EXCEPTION 'tabela nova alertada duas vezes';
  END IF;

  ALTER TABLE public.zz_drift_sonda ADD COLUMN extra date;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('new_column') <> 1 THEN
    RAISE EXCEPTION 'coluna nova nao alertada';
  END IF;

  ALTER TABLE public.zz_drift_sonda ALTER COLUMN id TYPE bigint;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('type_mismatch') <> 1 THEN
    RAISE EXCEPTION 'mudanca de tipo nao alertada';
  END IF;

  ALTER TABLE public.zz_drift_sonda ENABLE ROW LEVEL SECURITY;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('rls_enabled') <> 1 THEN
    RAISE EXCEPTION 'RLS ativada nao alertada';
  END IF;

  ALTER TABLE public.zz_drift_sonda DISABLE ROW LEVEL SECURITY;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('rls_disabled') <> 1 THEN
    RAISE EXCEPTION 'RLS desativada nao alertada';
  END IF;

  -- Mesma mudanca com o alerta anterior ainda aberto: nao duplica.
  ALTER TABLE public.zz_drift_sonda ENABLE ROW LEVEL SECURITY;
  IF public.detectar_schema_drift() <> 0 OR pg_temp.alertas('rls_enabled') <> 1 THEN
    RAISE EXCEPTION 'alerta aberto foi duplicado';
  END IF;

  -- Depois de resolvido, a mesma mudanca volta a alertar.
  UPDATE public.schema_drift_alerts SET resolved = true WHERE entity_name = 'zz_drift_sonda';
  ALTER TABLE public.zz_drift_sonda DISABLE ROW LEVEL SECURITY;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('rls_disabled') <> 2 THEN
    RAISE EXCEPTION 'mudanca apos resolucao nao alertada';
  END IF;

  ALTER TABLE public.zz_drift_sonda DROP COLUMN extra;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('missing_column') <> 1 THEN
    RAISE EXCEPTION 'coluna removida nao alertada';
  END IF;

  DROP TABLE public.zz_drift_sonda;
  IF public.detectar_schema_drift() <> 1 OR pg_temp.alertas('missing_table') <> 1 THEN
    RAISE EXCEPTION 'tabela removida deveria gerar exatamente 1 alerta';
  END IF;

  -- Particao nova nao alerta (o cron do ai_gateway_metrics cria uma por mes).
  CREATE TABLE public.zz_drift_sonda_pai (dia date) PARTITION BY RANGE (dia);
  PERFORM public.detectar_schema_drift();
  CREATE TABLE public.zz_drift_sonda_filha PARTITION OF public.zz_drift_sonda_pai
    FOR VALUES FROM ('2000-01-01') TO ('2000-02-01');
  IF public.detectar_schema_drift() <> 0 THEN
    RAISE EXCEPTION 'particao nova gerou alerta';
  END IF;
END
$test$;

ROLLBACK;
