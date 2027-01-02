-- Volta da 20270102140000_cron_intent_abm_com_bearer.sql (E180).
-- Devolve os jobs de intent-aggregator, abm-account-scorer e smart-notify ao comando
-- anterior (20261214010000_cron_intent_abm.sql / 20261204004500_cron_smart_notify_canonico.sql):
-- so x-cron-secret, sem Authorization. Arquivo so de registro; nao executar.
DO $e180_volta$
DECLARE
  r record;
  comando text;
  v_url text;
  v_headers text;
  v_body text;
  v_timeout text;
BEGIN
  IF to_regclass('cron.job') IS NULL OR to_regclass('vault.decrypted_secrets') IS NULL THEN
    RAISE NOTICE 'E180 volta: sem cron ou sem vault; nada a fazer.';
    RETURN;
  END IF;
  FOR r IN
    SELECT j.jobid, j.jobname, j.schedule,
           (regexp_match(j.command, '/functions/v1/([A-Za-z0-9_-]+)'))[1] AS funcao,
           regexp_replace(coalesce((regexp_match(j.command, E'body\\s*:=\\s*([^\n]+)'))[1], '''{}''::jsonb'), E',\\s*$', '') AS corpo,
           coalesce((regexp_match(j.command, E'timeout_milliseconds\\s*:=\\s*([0-9]+)'))[1], '60000') AS timeout
      FROM cron.job j
     WHERE j.jobname IN ('singu-edge-intent-aggregator', 'singu-edge-abm-account-scorer',
                         'singu-edge-smart-notify')
  LOOP
    IF r.funcao IS NULL THEN
      RAISE NOTICE 'E180 volta: % nao aponta para functions/v1; deixado como esta.', r.jobname;
      CONTINUE;
    END IF;
    v_url := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/' || r.funcao;
    v_headers := E'jsonb_build_object(\n      ''Content-Type'', ''application/json'',\n      ''x-cron-secret'', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = ''singu_cron_secret''), '''')\n    )';
    v_body := r.corpo;
    v_timeout := r.timeout;
    comando := 'SELECT net.http_post(url := ' || quote_literal(v_url) || ', headers := ' || v_headers || ', body := ' || v_body || ', timeout_milliseconds := ' || v_timeout || ');';
    EXECUTE 'PREPARE e180_volta_check AS ' || comando;
    DEALLOCATE e180_volta_check;
    PERFORM cron.unschedule(r.jobid);
    PERFORM cron.schedule(
      r.jobname,
      r.schedule,
      E'\n  SELECT net.http_post(\n    url     := ' || quote_literal(v_url) || E',\n    headers := ' || v_headers || E',\n    body    := ' || v_body || E',\n    timeout_milliseconds := ' || v_timeout || E'\n  );\n');
    RAISE NOTICE 'E180 volta: % voltou ao comando anterior (x-cron-secret).', r.jobname;
  END LOOP;
END
$e180_volta$;
