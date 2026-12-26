-- Pausa as rotinas de expurgo: a regra é guardar tudo, sempre auditável.
-- Nada é apagado, agendamento nenhum é removido e nenhuma tabela muda. Pode rodar mais de uma vez.
--
-- Para religar (só com ordem do dono):
--   SELECT cron.alter_job(jobid, active := true) FROM cron.job
--    WHERE jobname IN ('apply-data-retention-daily', 'ai-gateway-metrics-drop-old', 'cleanup_rpc_perf_samples_daily', 'cleanup-simulated-alerts-weekly');
--
-- Rotinas que continuam rodando e só deixam de apagar. Para religar, recriar a função
-- com o trecho retirado abaixo:
--   capture_degraded_rpc_plans: DELETE FROM public.rpc_plan_snapshots WHERE captured_at < now() - interval '30 days';

DO $pausa$
DECLARE
  r record;
BEGIN
  -- Sem pg_cron (ensaio do zero no CI, banco local) não há o que pausar.
  IF to_regclass('cron.job') IS NULL
     OR NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                     WHERE n.nspname = 'cron' AND p.proname = 'alter_job')
     OR NOT EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = to_regclass('cron.job') AND attname = 'active') THEN
    RETURN;
  END IF;
  FOR r IN
    SELECT jobid FROM cron.job
     WHERE active AND jobname IN (
       'apply-data-retention-daily',
       'ai-gateway-metrics-drop-old',
       'cleanup_rpc_perf_samples_daily',
       'cleanup-simulated-alerts-weekly'
     )
  LOOP
    PERFORM cron.alter_job(r.jobid, active := false);
  END LOOP;
END
$pausa$;

CREATE OR REPLACE FUNCTION public.capture_degraded_rpc_plans()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  r       record;
  v_count integer := 0;
BEGIN
  FOR r IN
    SELECT t.rpc_name FROM public.get_slow_rpc_trend(1, 24, 20) t
     WHERE t.is_degraded
       AND t.rpc_name IN ('get_ai_gateway_health', 'get_ai_gateway_partition_stats',
                          'get_rpc_perf_stats', 'get_top_slow_rpcs', 'get_slow_rpc_trend')
  LOOP
    IF public.capture_rpc_plan(r.rpc_name, 'degradation') IS NOT NULL THEN
      v_count := v_count + 1;
    END IF;
  END LOOP;

  FOR r IN
    SELECT unnest(ARRAY['get_ai_gateway_health', 'get_ai_gateway_partition_stats',
                        'get_rpc_perf_stats', 'get_top_slow_rpcs', 'get_slow_rpc_trend']) AS rpc_name
  LOOP
    IF public.capture_rpc_plan(r.rpc_name, 'scheduled') IS NOT NULL THEN
      v_count := v_count + 1;
    END IF;
  END LOOP;

  -- Guardar tudo: o apagamento por idade foi retirado desta rotina.
  RETURN v_count;
END;
$function$;
