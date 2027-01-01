-- Volta da 20270101191000_cron_rotinas_que_se_recusavam.sql (E260).
-- Devolve os tres jobs ao comando da main (20261214010000_cron_intent_abm.sql): so x-cron-secret, sem Authorization.
DO $e260_volta$
DECLARE
  r record;
BEGIN
  IF to_regclass('cron.job') IS NULL OR to_regclass('vault.decrypted_secrets') IS NULL THEN
    RAISE NOTICE 'E260 volta: sem cron ou sem vault; nada a fazer.';
    RETURN;
  END IF;
  FOR r IN
    SELECT j.jobid, j.jobname, j.schedule,
           (regexp_match(j.command, '/functions/v1/([A-Za-z0-9_-]+)'))[1] AS funcao,
           coalesce((regexp_match(j.command, E'body\\s*:=\\s*([^\n,]+)'))[1], '''{}''::jsonb') AS corpo,
           coalesce((regexp_match(j.command, E'timeout_milliseconds\\s*:=\\s*([0-9]+)'))[1], '60000') AS timeout
      FROM cron.job j
     WHERE j.jobname IN ('singu-edge-mql-evaluator', 'singu-edge-abm-account-scorer',
                         'singu-edge-connection-anomaly-detector')
  LOOP
    IF r.funcao IS NULL THEN
      RAISE NOTICE 'E260 volta: % nao aponta para functions/v1; deixado como esta.', r.jobname;
      CONTINUE;
    END IF;
    PERFORM cron.unschedule(r.jobid);
    PERFORM cron.schedule(
      r.jobname,
      r.schedule,
      format($corpo$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/%1$s',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := %2$s,
    timeout_milliseconds := %3$s
  );
$corpo$, r.funcao, r.corpo, r.timeout));
    RAISE NOTICE 'E260 volta: % voltou ao comando da main (x-cron-secret).', r.jobname;
  END LOOP;
END
$e260_volta$;
