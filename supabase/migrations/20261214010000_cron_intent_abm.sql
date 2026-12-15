-- VEND-141 / MARK-008: agenda o recalculo periodico de intencao e de ABM.
--
-- Antes: `intent-aggregator` e `abm-account-scorer` so rodavam quando alguem
-- abria a tela (src/hooks/useIntent.ts, src/hooks/useABM.ts). `intent_scores` e
-- `abm_accounts.last_scored_at` envelheciam sem aviso, enquanto a UI mostrava
-- "calculado em ...". O ADR-017 anuncio cron diario que nunca existiu.
--
-- As duas edges ganharam modo `sweep` (chamada autenticada por x-cron-secret):
-- percorrem os usuarios donos dos dados e reaplicam as mesmas regras da
-- chamada manual. O segredo vem do Vault ('singu_cron_secret'), como em
-- 20261111210500_agenda_edge_functions_cron.sql. Idempotente.

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-intent-aggregator';
SELECT cron.schedule('singu-edge-intent-aggregator', '12 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/intent-aggregator',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{"sweep": true}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-abm-account-scorer';
SELECT cron.schedule('singu-edge-abm-account-scorer', '42 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/abm-account-scorer',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{"sweep": true}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);
-- IA_I-066: o detector de anomalias em webhooks existia mas nunca era agendado,
-- entao anomalias so apareciam se alguem abrisse a tela de Connections.
-- A edge ja aceita x-cron-secret (comparado a CRON_SECRET), basta agendar.
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-connection-anomaly-detector';
SELECT cron.schedule('singu-edge-connection-anomaly-detector', '27 */6 * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/connection-anomaly-detector',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{"sweep": true}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);
