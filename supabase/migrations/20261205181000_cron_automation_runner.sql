-- FLX-07: varredura periódica das automações com gatilho de tempo.
--
-- As regras de `automation_rules` nunca eram executadas no backend. A edge
-- function `automation-runner` (modo `sweep`) avalia `no_contact_days` e
-- `follow_up_due` para todos os contatos dos usuários com regras ativas.
-- Gatilhos de evento (interação, estágio, score, tag, sentimento) rodam sob
-- demanda pela própria página de Automações e pelo CRM no clique.
--
-- Regra 8 (infra): aplicação em produção passa pelo dono.

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-automation-runner';
SELECT cron.schedule('singu-edge-automation-runner', '7-59/30 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/automation-runner',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{"sweep": true}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);