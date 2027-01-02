-- Volta de 20261226233000_cron_envio_campanhas_email: tira o agendamento do worker.
-- Nada de dado se apaga: as campanhas em 'sending' continuam no banco, so param de avancar.
DO $v$
BEGIN
  IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'singu-edge-send-email-campaign') THEN
    PERFORM cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-send-email-campaign';
    RAISE NOTICE 'volta: job singu-edge-send-email-campaign removido';
  END IF;
END $v$;
