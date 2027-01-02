-- Volta de 20261226233000_cron_envio_campanhas_email: tira o agendamento de envio de campanhas.
-- O agendamento tem nome proprio na base (cron.job), por isso a remocao e por nome e nao mexe em outro job.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

DO $c$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.unschedule(jobid) FROM cron.job WHERE jobname LIKE '%campanha%email%' OR command LIKE '%send-email-campaign%';
  END IF;
END $c$;

COMMIT;
