-- Agenda a replica diaria do catalogo de produtos do ERP (sync-product-catalog).
--
-- Antes: a edge existia (supabase/functions/sync-product-catalog) e nada a
-- disparava — sem invoke no app, sem cron, sem workflow (inventario/estado/
-- edges.json: sem_chamador). public.products, que alimenta o motor de ofertas
-- (generate-offer-suggestions), parou em 2026-11-25 com 7.974 produtos.
--
-- A edge aceita x-cron-secret (requireCronSecretOrAdmin). O segredo vem do
-- Vault ('singu_cron_secret'), como em 20261214010000_cron_intent_abm.sql.
-- 05:17 UTC = 02:17 em Brasilia, fora do horario comercial. Idempotente.
--
-- Rollback:
--   SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-sync-product-catalog';

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-sync-product-catalog';
SELECT cron.schedule('singu-edge-sync-product-catalog', '17 5 * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/sync-product-catalog',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 300000
  );
$job$);
