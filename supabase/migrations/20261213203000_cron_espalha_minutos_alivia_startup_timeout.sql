-- pg_cron: 29 jobs falhando por dia com "job startup timeout".
--
-- Diagnostico (cron.job_run_details, 72h):
--   * cron.max_running_jobs = 32 e a agenda tem 43 execucoes no SAME minuto nos
--     minutos 0-4, 10, 20, 25, 30, 35, 40, 45, 50, 55 (todos os */3 e */5 caem
--     no mesmo instante);
--   * qualquer run lenta segura worker e o tick seguinte morre com
--     "job startup timeout" -- nao e erro do SQL nem da edge.
--
-- Correcao estrutural: cada job de minuto-critico passa a ter a SUA propria
-- fase dentro do minuto, de modo que nunca ha dois jobs no mesmo instante e o
-- intervalo de frequencia continua o mesmo (*/3 continua de 3 em 3 minutos,
-- */5 continua de 5 em 5).
--
-- Idempotente: usa cron.alter_job por jobname (nao cria job se nao existir).
--
-- Observacao: cron.alter_job faz UPDATE em cron.job e passa de 10 s quando o
-- scheduler esta sob carga (statement_timeout padrao). Aplicar com
-- SET statement_timeout de pelo menos 120 s.

DO $cron$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT * FROM (VALUES
      -- jobname, schedule novo, motivo
      ('singu-edge-zapp-messages-sync',           '0-59/3 * * * *', 'era */3 colidindo com todos os */5 e */15 no minuto 0/15/30/45'),
      ('ai-gateway-alerts-eval',                  '1-59/5 * * * *', 'era */5 no minuto 0'),
      ('singu-edge-validation-queue-worker',      '4-59/5 * * * *', 'era */5 no minuto 0'),
      ('singu-social-dispatch',                   '9-59/5 * * * *', 'era */5 no minuto 0'),
      ('singu-edge-process-behavioral-regen-queue','14-59/5 * * * *','era */5 no minuto 0'),
      ('auto_resolve_ai_gateway_alerts',          '19-59/5 * * * *','era 2-59/5 no minuto 2'),
      ('singu-edge-sequence-processor',           '24-59/5 * * * *','era 2-59/5 no minuto 2'),
      ('singu-edge-process-webhook-dlq',          '29-59/5 * * * *','era 1-59/5 no minuto 1'),
      ('capture-degraded-rpc-plans',              '6-59/15 * * * *','era */15 no minuto 0'),
      ('rate-limit-windows-gc',                   '11-59/15 * * * *','era */15 no minuto 0'),
      ('singu-edge-nurturing-runner',             '16-59/15 * * * *','era 4-59/15 no minuto 4')
    ) AS t(jobname, sched, why)
  LOOP
    IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = r.jobname) THEN
      PERFORM cron.alter_job(jobid, schedule := r.sched)
      FROM cron.job WHERE jobname = r.jobname;
    END IF;
  END LOOP;
END
$cron$;
