-- Crons de saude e de reanalise comportamental (MEM-F09/PLAN-02, G04, IA-009/IA-019).
--
-- 1. system-health: ninguem o agendava; os snapshots so existiam quando alguem
--    abria a tela. O error-budget (SLO 99,5%) assume uma amostra a cada 5 min.
--    A funcao e publica (verify_jwt = false) e nao pede segredo.
-- 2. auto-regen-behavioral-profiles: agendado (reserva duravel, 1x/24h por
--    contato, ate 5 por execucao; sem feedback negativo nao chama IA).
-- 3. auto-rebatch-behavioral: APOSENTADO, nao agendar. Mesma regra do auto-regen
--    (3+ votos negativos em 30 dias), mas sem reserva: os dois juntos gerariam o
--    mesmo perfil (e custo de IA) duas vezes.
-- 4. As funcoes de saude procuravam 'process-behavioral-regen-queue-5min' e
--    'cleanup-behavioral-regen-queue-daily', que nao existem em cron.job.
--    A de leitura tambem estava sem EXECUTE para authenticated, entao o card de
--    /admin recebia "permission denied" (ela continua exigindo admin por dentro).
-- connection-anomaly-detector ja esta versionado em 20261214010000.
-- Idempotente.

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-system-health';
SELECT cron.schedule('singu-edge-system-health', '2-59/5 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/system-health',
    headers := jsonb_build_object('Content-Type', 'application/json'),
    body    := '{}'::jsonb,
    timeout_milliseconds := 60000
  );
$job$);

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-edge-auto-regen-behavioral-profiles';
SELECT cron.schedule('singu-edge-auto-regen-behavioral-profiles', '33 * * * *', $job$
  SELECT net.http_post(
    url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/auto-regen-behavioral-profiles',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
    ),
    body    := '{}'::jsonb,
    timeout_milliseconds := 120000
  );
$job$);

CREATE OR REPLACE FUNCTION public.get_behavioral_regen_cron_health()
RETURNS TABLE (
  jobname text,
  schedule text,
  active boolean,
  last_run_at timestamptz,
  last_status text,
  last_duration_ms integer,
  runs_24h integer,
  failures_24h integer,
  success_rate_pct numeric
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, extensions, cron, pg_temp
AS $$
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin'::app_role) THEN
    RAISE EXCEPTION 'permission denied';
  END IF;

  RETURN QUERY
  WITH jobs AS (
    SELECT j.jobid, j.jobname, j.schedule, j.active
    FROM cron.job j
    WHERE j.jobname IN (
      'singu-edge-process-behavioral-regen-queue',
      'singu-edge-auto-regen-behavioral-profiles'
    )
  ),
  runs AS (
    SELECT
      d.jobid,
      count(*) FILTER (WHERE d.start_time > now() - interval '24 hours') AS runs_24h,
      count(*) FILTER (WHERE d.start_time > now() - interval '24 hours' AND d.status <> 'succeeded') AS fails_24h,
      max(d.start_time) AS last_run,
      (array_agg(d.status ORDER BY d.start_time DESC))[1] AS last_status,
      (array_agg(EXTRACT(EPOCH FROM (d.end_time - d.start_time))*1000 ORDER BY d.start_time DESC))[1]::int AS last_dur_ms
    FROM cron.job_run_details d
    WHERE d.jobid IN (SELECT jobid FROM jobs)
    GROUP BY d.jobid
  )
  SELECT
    j.jobname,
    j.schedule,
    j.active,
    r.last_run,
    r.last_status,
    r.last_dur_ms,
    COALESCE(r.runs_24h, 0)::int,
    COALESCE(r.fails_24h, 0)::int,
    CASE WHEN COALESCE(r.runs_24h,0) = 0 THEN NULL
         ELSE round(100.0 * (r.runs_24h - r.fails_24h)::numeric / r.runs_24h, 1)
    END
  FROM jobs j
  LEFT JOIN runs r ON r.jobid = j.jobid
  ORDER BY j.jobname;
END;
$$;

REVOKE ALL ON FUNCTION public.get_behavioral_regen_cron_health() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_behavioral_regen_cron_health() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.check_behavioral_regen_cron_staleness()
RETURNS TABLE (job text, minutes_since_last_run integer, alert_created boolean)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions, cron, pg_temp
AS $$
DECLARE
  r RECORD;
  mins int;
  expected_max int;
  existing_alert uuid;
  created boolean;
BEGIN
  FOR r IN
    SELECT j.jobid, j.jobname, j.active,
           (SELECT max(d.start_time) FROM cron.job_run_details d WHERE d.jobid = j.jobid) AS last_run
    FROM cron.job j
    WHERE j.jobname IN (
      'singu-edge-process-behavioral-regen-queue',
      'singu-edge-auto-regen-behavioral-profiles'
    )
  LOOP
    -- Job recem-agendado ainda sem execucao: mins fica NULL e nao gera alerta.
    mins := FLOOR(EXTRACT(EPOCH FROM (now() - r.last_run)) / 60)::int;

    expected_max := CASE r.jobname WHEN 'singu-edge-process-behavioral-regen-queue' THEN 30 ELSE 150 END;
    created := false;

    IF r.active AND mins > expected_max THEN
      SELECT id INTO existing_alert
      FROM public.system_alerts
      WHERE alert_type = 'behavioral_regen_cron_stale'
        AND (metadata->>'jobname') = r.jobname
        AND acknowledged_at IS NULL
      LIMIT 1;

      IF existing_alert IS NULL THEN
        INSERT INTO public.system_alerts (
          alert_type, severity, threshold_pct, consumed_pct, message, metadata
        ) VALUES (
          'behavioral_regen_cron_stale',
          CASE WHEN mins > expected_max * 2 THEN 'critical' ELSE 'warning' END,
          expected_max,
          mins,
          format('Cron "%s" sem executar há %s min (esperado ≤ %s min)', r.jobname, mins, expected_max),
          jsonb_build_object('jobname', r.jobname, 'last_run', r.last_run, 'expected_max_min', expected_max)
        );
        created := true;
      END IF;
    END IF;

    job := r.jobname;
    minutes_since_last_run := mins;
    alert_created := created;
    RETURN NEXT;
  END LOOP;
END;
$$;

-- O vigia existia sem chamador.
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-behavioral-regen-cron-watchdog';
SELECT cron.schedule('singu-behavioral-regen-cron-watchdog', '18-59/30 * * * *',
  $job$ SELECT public.check_behavioral_regen_cron_staleness(); $job$);

-- DOWN MIGRATION
-- SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname IN
--   ('singu-edge-system-health', 'singu-edge-auto-regen-behavioral-profiles', 'singu-behavioral-regen-cron-watchdog');
-- REVOKE EXECUTE ON FUNCTION public.get_behavioral_regen_cron_health() FROM authenticated;
-- Corpos anteriores das duas funcoes: 20260713104851_*.sql e 20260713105030_*.sql
-- (reaplicar tambem SECURITY DEFINER e SET search_path = public, extensions, cron, pg_temp).
