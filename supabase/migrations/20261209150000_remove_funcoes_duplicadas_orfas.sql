-- Remove três funções órfãs que apenas duplicam funções que já têm tela e uso no app:
--   schedule_report                 -> substituída por schedule_recurring_report (/relatorios-agendados);
--                                      só gravava no audit_log, nunca criava o agendamento.
--   mark_notification_read_simples  -> duplica mark_notification_read (central de notificações).
--   create_webhook_simples          -> duplica create_webhook (webhooks de saída); não valida o dono.
-- Nenhum código do app as chama (verificado por busca em src/ e supabase/functions/).
-- ROLLBACK: recriar a partir das migrations que as criaram (as definições estão no histórico do banco).

DROP FUNCTION IF EXISTS public.schedule_report(text, jsonb, text, uuid[], uuid);
DROP FUNCTION IF EXISTS public.mark_notification_read_simples(uuid);
DROP FUNCTION IF EXISTS public.create_webhook_simples(text, text, text[], text, jsonb);
