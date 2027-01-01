-- E260: quatro rotinas internas eram recusadas com 401 de meia em meia hora.
--
-- Causa exata, medida em producao:
--   'singu-edge-mql-evaluator'       (*:12) devolvia 401 todos os dias;
--   'singu-edge-abm-account-scorer'  (*:42) devolvia 401 todos os dias.
--   No mesmo minuto, 'intent-aggregator' e 'zapp-messages-sync' rodam e respondem 200.
--   A diferenca nao esta no segredo: os quatro leem 'singu_cron_secret' do Vault.
--
--   Em abm-account-scorer a condicao saiu ao contrario:
--     const cronCaller = await requireCronCaller(req);
--     if (cronCaller === null) {   <-- null = "e o cron", mas aqui entrou no caminho de usuario
--   Resultado: o cron cai no withAuth sem JWT -> 401.
--
--   401 com corpo 'UNAUTHORIZED_NO_AUTH_HEADER' e do gateway (falta o header
--   Authorization). A funcao e deployada com verify_jwt padrao, entao o segredo
--   do cron tem de ir em Authorization: Bearer <singu_cron_secret>. x-cron-secret
--   vai junto para nao quebrar quem depende so dele.
--
-- So o cabecalho muda: o corpo e o tempo limite de cada job sao preservados do
-- proprio comando atual (o mesmo da main). O segredo continua so no Vault; aqui
-- nao ha valor nenhum. Idempotente:
-- reescreve o job homonimo com o mesmo nome, a mesma agenda e a mesma URL.
DO $e260$
DECLARE
  r record;
  comando text;
  v_url text;
  v_headers text;
  v_body text;
  v_timeout text;
BEGIN
  IF to_regclass('cron.job') IS NULL OR to_regclass('vault.decrypted_secrets') IS NULL THEN
    RAISE NOTICE 'E260: sem cron ou sem vault; nada a fazer.';
    RETURN;
  END IF;

  FOR r IN
    SELECT j.jobid, j.jobname, j.schedule,
           (regexp_match(j.command, '/functions/v1/([A-Za-z0-9_-]+)'))[1] AS funcao,
           regexp_replace(coalesce((regexp_match(j.command, E'body\\s*:=\\s*([^\n]+)'))[1], '''{}''::jsonb'), E',\\s*$', '') AS corpo,
           coalesce((regexp_match(j.command, E'timeout_milliseconds\\s*:=\\s*([0-9]+)'))[1], '60000') AS timeout
      FROM cron.job j
     WHERE j.jobname IN (
             'singu-edge-mql-evaluator',
             'singu-edge-abm-account-scorer',
             'singu-edge-connection-anomaly-detector')
  LOOP
    IF r.funcao IS NULL THEN
      RAISE NOTICE 'E260: % nao aponta para functions/v1; deixado como esta.', r.jobname;
      CONTINUE;
    END IF;

    v_url := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/' || r.funcao;
    v_headers := E'jsonb_build_object(\n      ''Content-Type'', ''application/json'',\n      ''Authorization'', ''Bearer '' || coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = ''singu_cron_secret''), ''''),\n      ''x-cron-secret'', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = ''singu_cron_secret''), '''')\n    )';
    v_body := r.corpo;
    v_timeout := r.timeout;
    comando := 'SELECT net.http_post(url := ' || quote_literal(v_url) || ', headers := ' || v_headers || ', body := ' || v_body || ', timeout_milliseconds := ' || v_timeout || ');';
    EXECUTE 'PREPARE e260_check AS ' || comando;
    DEALLOCATE e260_check;
    PERFORM cron.unschedule(r.jobid);
    PERFORM cron.schedule(
      r.jobname,
      r.schedule,
      E'\n  SELECT net.http_post(\n    url     := ' || quote_literal(v_url) || E',\n    headers := ' || v_headers || E',\n    body    := ' || v_body || E',\n    timeout_milliseconds := ' || v_timeout || E'\n  );\n');
    RAISE NOTICE 'E260: % (% ) passou a mandar o segredo em Authorization.', r.jobname, r.schedule;
  END LOOP;
END
$e260$;
