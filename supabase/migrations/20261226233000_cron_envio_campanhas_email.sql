-- Agenda o worker das campanhas de e-mail (continua os lotes das campanhas em 'sending').
-- NAO aplicar antes de:
--   1. a edge send-email-campaign estar publicada;
--   2. existir no Vault o item 'singu_anon_key' com a chave anon (JWT, publica) do projeto:
--      SELECT vault.create_secret('<anon key>', 'singu_anon_key');
--      A funcao usa verify_jwt = true, entao o gateway exige um Authorization valido; quem
--      autentica o cron dentro dela continua sendo o x-cron-secret ('singu_cron_secret').
-- Sem EMAIL_CAMPAIGNS_ENABLED="true" e RESEND_API_KEY nos secrets da edge, o job nao envia nada.
-- Idempotente: remove o job homonimo antes de recriar.

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-send-email-campaign';
SELECT cron.schedule('singu-edge-send-email-campaign', '8-59/10 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/send-email-campaign',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' || coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_anon_key'), ''),
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);

-- DOWN MIGRATION
-- SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-send-email-campaign';
