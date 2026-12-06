-- F/F54: o agendamento original (`20260512105729`) aponta para o projeto obsoleto
-- `hjhthvzwtvwgdrochcam` e usa `app.settings.service_role_key`, que nao existe mais no
-- projeto atual (`pgxfvjmuubtbowutlide`). Resultado: o job nunca chegou a rodar.
-- Reagenda no projeto correto, com o mesmo padrao das outras edge functions periodicas
-- (`x-cron-secret` lido do Vault) e remove o job antigo para nao deixar chamada morta.
--
-- Fora do horario: smart-notify depende de EVOLUTION_API_* (WhatsApp). Sem esses secrets o
-- handler responde 502/503 registrando a falha — nao inventa sucesso.

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname IN ('smart-notify-automation', 'singu-edge-smart-notify');

SELECT cron.schedule('singu-edge-smart-notify', '0 */4 * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/smart-notify',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);
