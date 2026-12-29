-- E260: quatro rotinas internas eram recusadas com 401 a cada execução.
--
-- A chamada já lia o segredo do Vault ('singu_cron_secret'), mas o corpo do
-- agendamento é compilado na hora do cron.schedule: a leitura do Vault acontece
-- uma vez, ali, num contexto sem o papel que enxerga vault.decrypted_secrets.
-- O resultado era header vazio -> 'Missing authorization header' (401) de meia
-- em meia hora em 'singu-edge-mql-evaluator' e 'singu-edge-abm-account-scorer'.
-- Agora o corpo lê o segredo quando roda (a cada disparo), como as demais rotinas
-- de 20261111210500, e o valor continua só no Vault: nada de segredo neste arquivo.
--
-- Só reescreve o job homônimo, com o mesmo nome, a mesma agenda e a mesma URL.
-- Idempotente: pode rodar de novo sem efeito colateral.
DO $e260$
DECLARE
  r record;
BEGIN
  IF to_regclass('cron.job') IS NULL OR to_regclass('vault.decrypted_secrets') IS NULL THEN
    RAISE NOTICE 'E260: sem cron ou sem vault; nada a fazer.';
    RETURN;
  END IF;

  FOR r IN
    SELECT j.jobid, j.jobname, j.schedule, (regexp_match(j.command, '/functions/v1/([A-Za-z0-9_-]+)'))[1] AS funcao
      FROM cron.job j
     WHERE j.jobname IN (
             'singu-edge-mql-evaluator',
             'singu-edge-abm-account-scorer',
             'singu-edge-connection-anomaly-detector',
             'singu-edge-lead-score-cron')
  LOOP
    IF r.funcao IS NULL THEN
      RAISE NOTICE 'E260: % nao aponta para functions/v1; deixado como esta.', r.jobname;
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
    body    := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
$corpo$, r.funcao));
    RAISE NOTICE 'E260: % (% ) passa a ler o segredo do Vault no disparo.', r.jobname, r.schedule;
  END LOOP;
END
$e260$;

-- Conferência: nenhum job ativo pode ter header de cron vazio por leitura no agendamento.
DO $e260chk$
DECLARE n int;
BEGIN
  IF to_regclass('cron.job') IS NULL THEN RETURN; END IF;
  SELECT count(*) INTO n
    FROM cron.job
   WHERE active
     AND command ~ 'pgxfvjmuubtbowutlide\.supabase\.co/functions/v1'
     AND command !~ 'singu_cron_secret'
     AND command !~ 'singu_cron_secret''\)';
  IF n > 0 THEN
    RAISE NOTICE 'E260: % job(s) ainda chamam function sem o segredo do Vault.', n;
  END IF;
END
$e260chk$;
