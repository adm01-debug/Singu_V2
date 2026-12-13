-- fn_carrier_cron_endpoint / fn_supplier_cron_endpoint existiam prontas (checam vencimento
-- de homologação e score, geram alertas em public.alerts) mas nunca tinham sido agendadas:
-- 0 linhas em cron.job para 'carrier'/'supplier'. Por isso vw_carrier_alerts/vw_supplier_alerts
-- nunca tinham dado para a UI mostrar.
--
-- Ambas as funções são idempotentes (dedupe de alerta por janela de 7 dias) e não fazem
-- suspensão automática — só corrigem o status factual (vencido) e inserem o alerta.
-- Horários em UTC, minutos distintos do restante da agenda para não disputar o pool.
-- Idempotente.
SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-carrier-daily-check';
SELECT cron.schedule('singu-carrier-daily-check', '45 4 * * *', $c$
  SELECT public.fn_carrier_cron_endpoint();
$c$);

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-supplier-daily-check';
SELECT cron.schedule('singu-supplier-daily-check', '50 4 * * *', $c$
  SELECT public.fn_supplier_cron_endpoint();
$c$);
