-- VEND-077: os geradores de alerta existiam no banco mas nunca eram chamados.
--
-- generate_smart_alerts() (corrigida em 20261207220000_fix_agenda_dashboard_alertas.sql)
-- cria inactivity_warning, follow_up_due e relationship_risk para todos os usuarios,
-- com dedupe por alerta aberto. generate_auto_alerts() cria churn_risk. Nenhuma das
-- duas tinha caller: nenhuma migration as agendava, nenhuma edge as chamava e o front
-- nao as invoca. Por isso public.alerts tinha 3 linhas e nenhuma delas era dos tipos
-- documentados — o alerta so existia se alguem abrisse a tela e o detector de cliente
-- rodasse no navegador.
--
-- Ambas sao SECURITY DEFINER reservadas ao service role (auth.uid() IS NOT NULL =>
-- raise), e o cron roda sem JWT, entao a chamada direta e o caminho previsto.
-- Horarios em UTC, em minutos diferentes para nao disputar o pool.
--
-- Idempotente.
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-generate-smart-alerts-daily';
SELECT cron.schedule('singu-generate-smart-alerts-daily', '10 7 * * *', $c$
  SELECT public.generate_smart_alerts();
$c$);

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-generate-auto-alerts-daily';
SELECT cron.schedule('singu-generate-auto-alerts-daily', '20 7 * * *', $c$
  SELECT public.generate_auto_alerts();
$c$);
