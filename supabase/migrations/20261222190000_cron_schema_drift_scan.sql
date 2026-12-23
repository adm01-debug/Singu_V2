-- Agenda o detector de schema drift (INFR-159).
--
-- Antes: /admin/schema-drift e o hook useSchemaDriftAlerts existiam, mas nada
-- gravava em public.schema_drift_alerts — a tela ficava permanentemente vazia
-- (producao: 0 linhas, nenhum cron com 'drift', nenhuma funcao com INSERT).
--
-- Agora a edge external-data tem a acao `schema_drift_scan`, que compara o
-- schema real do banco externo com ALLOWED_TABLES/ALLOWED_RPCS e grava as
-- divergencias. Sem duplicacao: achado identico ja aberto nao e regravado.
--
-- A edge aceita service role ou admin; aqui vai o x-cron-secret do Vault
-- ('singu_cron_secret'), como em 20261214010000_cron_intent_abm.sql.
-- 06:23 UTC = 03:23 em Brasilia, fora do horario comercial.
--
-- Rollback:
--   SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-schema-drift-scan';

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-schema-drift-scan';
SELECT cron.schedule('singu-schema-drift-scan', '23 6 * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/external-data',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{"action":"schema_drift_scan"}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);
