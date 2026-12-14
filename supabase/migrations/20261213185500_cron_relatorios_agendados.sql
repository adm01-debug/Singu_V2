-- =============================================================================
-- Relatórios salvos (`custom_reports`): cron diário que chama a edge
-- `relatorios-agendados`
--
-- Por que existe (medido em produção, pgxfvjmuubtbowutlide, 13/12/2026, só SELECT):
--   * `custom_reports` tem 0 linhas e `report_executions` tem 0 linhas;
--   * nenhum dos 48 jobs do `cron.job` chama a edge `relatorios-agendados`
--     (`SELECT jobname FROM cron.job WHERE command ILIKE '%report%'` = 0 linhas);
--   * a edge existia no repositório mas nunca havia sido publicada — foi publicada
--     em 13/12/2026 (verify_jwt = false; a guarda é o `CRON_SECRET` em
--     `x-cron-secret`, em `_shared/auth.ts`).
--
-- Efeito sem este arquivo: o relatório salvo na tela `/relatorios-agendados`
-- nunca executa e `last_run_at` fica nulo para sempre.
--
-- O que faz: agenda `singu-relatorios-agendados-diario` (06:17 UTC), lendo o
-- segredo `singu_cron_secret` do Vault — mesmo padrão de
-- `20261213231500_barramento_kit_0155_despachante.sql`. Não cria nem altera
-- tabela, função ou policy.
--
-- Por que diário: a edge usa janela de folga de 20h (`HORAS_DE_FOLGA`) para
-- escolher os vencidos. Rodar mais de uma vez ao dia reexecutaria o mesmo
-- relatório e inflaria `run_count`. A condição `WHERE EXISTS` evita chamada de
-- rede quando não há nada vencido (mesma regra que a edge aplica).
--
-- Reverter:
--   SELECT cron.unschedule(jobid) FROM cron.job
--    WHERE jobname = 'singu-relatorios-agendados-diario';
-- =============================================================================

DO $cron$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_catalog.pg_extension WHERE extname = 'pg_cron')
     OR to_regnamespace('net') IS NULL THEN
    RAISE NOTICE 'relatorios-agendados: pg_cron/pg_net ausentes, agendamento não criado';
    RETURN;
  END IF;

  PERFORM cron.unschedule(jobid) FROM cron.job
   WHERE jobname = 'singu-relatorios-agendados-diario';

  PERFORM cron.schedule('singu-relatorios-agendados-diario', '17 6 * * *', $job$
    SELECT net.http_post(
      url     := 'https://pgxfvjmuubtbowutlide.supabase.co/functions/v1/relatorios-agendados',
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'x-cron-secret', coalesce((SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'singu_cron_secret'), '')
      ),
      body    := '{}'::jsonb,
      timeout_milliseconds := 120000
    )
     WHERE EXISTS (SELECT 1 FROM public.custom_reports r
                    WHERE r.last_run_at IS NULL
                       OR r.last_run_at < now() - interval '20 hours');
  $job$);
END
$cron$;

-- Conferência: falha a transação se o agendamento não existir.
DO $confere$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'singu-relatorios-agendados-diario') THEN
    RAISE EXCEPTION 'relatorios-agendados: cron nao agendado';
  END IF;
END
$confere$;
