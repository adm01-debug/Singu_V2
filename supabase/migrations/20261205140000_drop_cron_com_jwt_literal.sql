-- A2: encerra o cron 'validation-queue-drain', que carregava um JWT literal (anon/service)
-- no corpo do agendamento e chamava uma URL antiga. Quem faz esse trabalho hoje e
-- 'singu-edge-validation-queue-worker' (20261111210500), autenticado por x-cron-secret
-- lido do Vault. Este arquivo apenas removes o legado; nao reagenda nada.

DO $$
DECLARE
  r record;
BEGIN
  IF to_regclass('cron.job') IS NULL THEN
    RETURN;
  END IF;

  FOR r IN SELECT jobid FROM cron.job WHERE jobname = 'validation-queue-drain' LOOP
    PERFORM cron.unschedule(r.jobid);
  END LOOP;
END $$;
