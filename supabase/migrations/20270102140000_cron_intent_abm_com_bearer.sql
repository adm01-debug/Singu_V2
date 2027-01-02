-- E180: tres rotinas de edge recusadas pelo gateway em producao (só leitura,
-- 2027-01-02 12:12-12:42 UTC, net._http_response):
--
--   * 'singu-edge-intent-aggregator' (*:12)  401 UNAUTHORIZED_NO_AUTH_HEADER
--   * 'singu-edge-abm-account-scorer' (*:42) 401 UNAUTHORIZED_INVALID_JWT_FORMAT
--       ("Invalid JWT") — o job ja manda Authorization: Bearer <segredo do Vault>
--       e a funcao esta publicada com verify_jwt=true; o segredo nao e JWT e o
--       gateway recusa antes de chegar ao handler (que ja aceita x-cron-secret,
--       ver requireCronCaller em _shared/auth.ts).
--   * 'singu-edge-smart-notify' (0 */4 * * *) 502 "Canal de WhatsApp nao
--       configurado" — funcao publica (verify_jwt=false), canal do Zapp ausente
--       ou invalido em producao. O handler passa a responder 200 skipped sem
--       reservar nada (e o teste provider_config_test cobre), entao a rodada
--       nao e mais falha; o lembrete sai na primeira rodada depois de configurar
--       o canal.
--
-- Conserto: intent-aggregator passa a mandar o segredo do cron tambem no header
-- Authorization: Bearer <singu_cron_secret> (a funcao e verify_jwt=true); a
-- abm-account-scorer, publicada com verify_jwt=true mas com o job a mandar
-- segredo em Bearer, e a smart-notify entram no mesmo formato canonico dos jobs
-- das migrations 20261204004500 e 20261214010000: Bearer + x-cron-secret.
-- O segredo continua so no Vault; nenhum valor aqui. Idempotente: reescreve o
-- job homonimo com a mesma agenda, URL, corpo e tempo limite atuais.
DO $e180$
DECLARE
  r record;
  comando text;
  v_url text;
  v_headers text;
  v_body text;
  v_timeout text;
BEGIN
  IF to_regclass('cron.job') IS NULL OR to_regclass('vault.decrypted_secrets') IS NULL THEN
    RAISE NOTICE 'E180: sem cron ou sem vault; nada a fazer.';
    RETURN;
  END IF;

  FOR r IN
    SELECT j.jobid, j.jobname, j.schedule,
           (regexp_match(j.command, '/functions/v1/([A-Za-z0-9_-]+)'))[1] AS funcao,
           regexp_replace(coalesce((regexp_match(j.command, E'body\\s*:=\\s*([^\n]+)'))[1], '''{}''::jsonb'), E',\\s*$', '') AS corpo,
           coalesce((regexp_match(j.command, E'timeout_milliseconds\\s*:=\\s*([0-9]+)'))[1], '60000') AS timeout
      FROM cron.job j
     WHERE j.jobname IN (
             'singu-edge-intent-aggregator',
             'singu-edge-abm-account-scorer',
             'singu-edge-smart-notify')
  LOOP
    IF r.funcao IS NULL THEN
      RAISE NOTICE 'E180: % nao aponta para functions/v1; deixado como esta.', r.jobname;
      CONTINUE;
    END IF;

    v_url := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/' || r.funcao;
    v_headers := E'jsonb_build_object(\n      ''Content-Type'', ''application/json'',\n      ''Authorization'', ''Bearer '' || coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = ''singu_cron_secret''), ''''),\n      ''x-cron-secret'', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = ''singu_cron_secret''), '''')\n    )';
    v_body := r.corpo;
    v_timeout := r.timeout;
    comando := 'SELECT net.http_post(url := ' || quote_literal(v_url) || ', headers := ' || v_headers || ', body := ' || v_body || ', timeout_milliseconds := ' || v_timeout || ');';
    EXECUTE 'PREPARE e180_check AS ' || comando;
    DEALLOCATE e180_check;
    PERFORM cron.unschedule(r.jobid);
    PERFORM cron.schedule(
      r.jobname,
      r.schedule,
      E'\n  SELECT net.http_post(\n    url     := ' || quote_literal(v_url) || E',\n    headers := ' || v_headers || E',\n    body    := ' || v_body || E',\n    timeout_milliseconds := ' || v_timeout || E'\n  );\n');
    RAISE NOTICE 'E180: % (%) passou a mandar Bearer + x-cron-secret.', r.jobname, r.schedule;
  END LOOP;
END
$e180$;
