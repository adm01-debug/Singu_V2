-- G23: o botão "Reprocessar" do painel de automações CRM insere em
-- crm_automation_reprocess_queue, que só tinha policy de SELECT: o RLS recusava
-- todo enfileiramento. O consumidor é a varredura do automation-runner (cron
-- singu-edge-automation-runner, service_role), então não há cron nem grant novo.
--
-- Rollback:
--   DROP POLICY IF EXISTS "Users can enqueue reprocess of own failed logs" ON public.crm_automation_reprocess_queue;
--   DROP INDEX IF EXISTS public.crm_automation_reprocess_queue_um_ativo_por_log;

ALTER TABLE public.crm_automation_reprocess_queue ENABLE ROW LEVEL SECURITY;

-- Um item em aberto por execução: clique repetido não duplica o trabalho.
CREATE UNIQUE INDEX IF NOT EXISTS crm_automation_reprocess_queue_um_ativo_por_log
  ON public.crm_automation_reprocess_queue (log_id)
  WHERE status IN ('pending', 'retrying');

DROP POLICY IF EXISTS "Users can enqueue reprocess of own failed logs" ON public.crm_automation_reprocess_queue;
CREATE POLICY "Users can enqueue reprocess of own failed logs"
  ON public.crm_automation_reprocess_queue
  FOR INSERT TO authenticated
  WITH CHECK (
    -- O cliente só cria o item no estado inicial; o resto é do consumidor.
    status = 'pending'
    AND retry_count = 0
    AND max_retries = 3
    AND next_retry_at IS NOT NULL
    AND last_error IS NULL
    AND EXISTS (
      SELECT 1 FROM public.crm_automation_logs l
       WHERE l.id = log_id
         AND l.user_id = (SELECT auth.uid())
         AND l.status = 'failed'
         AND l.contact_id IS NOT NULL
    )
  );
