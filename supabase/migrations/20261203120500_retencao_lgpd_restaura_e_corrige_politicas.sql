-- Retenção LGPD: restaura o objeto apagado fora do fluxo de migrations e corrige
-- 4 políticas apontando para colunas inexistentes + INSERT inválido em audit_log.
--
-- Diagnóstico (produção, 2026-12-03):
--   * data_retention_policies / apply_retention_policies / cron não existiam, embora a
--     migration 20260723112943 conste em schema_migrations (drop cirúrgico fora do repo).
--   * automation_logs, contact_relatives_audit, life_events_history e notification_logs
--     não têm coluna created_at -> a política nunca funcionaria nelas.
--   * apply_retention_policies fazia INSERT em audit_log(operation, changed_by, changed_at),
--     colunas que não existem, e 'RETENTION_PURGE' viola audit_log_action_check.
--
-- 100% idempotente.

CREATE TABLE IF NOT EXISTS public.data_retention_policies (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  table_name TEXT NOT NULL UNIQUE,
  date_column TEXT NOT NULL DEFAULT 'created_at',
  retention_days INTEGER NOT NULL CHECK (retention_days > 0),
  action TEXT NOT NULL DEFAULT 'delete' CHECK (action IN ('delete','anonymize')),
  extra_where TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  description TEXT,
  last_run_at TIMESTAMPTZ,
  last_deleted_count BIGINT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

GRANT SELECT ON public.data_retention_policies TO authenticated;
GRANT ALL ON public.data_retention_policies TO service_role;

ALTER TABLE public.data_retention_policies ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins view retention policies" ON public.data_retention_policies;
CREATE POLICY "Admins view retention policies"
  ON public.data_retention_policies FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Admins manage retention policies" ON public.data_retention_policies;
CREATE POLICY "Admins manage retention policies"
  ON public.data_retention_policies FOR ALL TO authenticated
  USING (public.has_role(auth.uid(), 'admin'))
  WITH CHECK (public.has_role(auth.uid(), 'admin'));

DROP POLICY IF EXISTS "Service role manages retention policies" ON public.data_retention_policies;
CREATE POLICY "Service role manages retention policies"
  ON public.data_retention_policies FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP TRIGGER IF EXISTS update_data_retention_policies_updated_at ON public.data_retention_policies;
CREATE TRIGGER update_data_retention_policies_updated_at
  BEFORE UPDATE ON public.data_retention_policies
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

INSERT INTO public.data_retention_policies (table_name, date_column, retention_days, description) VALUES
  ('whatsapp_messages',            'created_at',  730, 'Mensagens WhatsApp — 2 anos'),
  ('call_logs',                    'created_at',  730, 'Registros de ligações — 2 anos'),
  -- A última interação de cada contato NUNCA entra na retenção (ver apply_retention_policies):
  -- apagá-la apagava o único elo que atualiza contacts.last_interaction_at (o gatilho
  -- tr_update_relationship_metrics só roda em INSERT/UPDATE, nunca em DELETE) e o contato
  -- ficava para sempre "falado há 3 anos", sem nunca ser reativado pelos lembretes.
  ('interactions',                 'created_at', 1095, 'Interações comerciais — 3 anos; a última de cada contato é preservada'),
  ('social_profiles',              'updated_at',  365, 'Perfis sociais — 1 ano'),
  ('social_behavior_analysis',     'created_at',  365, 'Análise comportamental social — 1 ano'),
  ('ai_chat_messages',             'created_at',  180, 'Mensagens de chat da IA — 6 meses'),
  ('login_attempts',               'created_at',   90, 'Tentativas de login — 90 dias'),
  ('notification_logs',            'sent_at',      90, 'Logs de notificação — 90 dias'),
  ('automation_logs',              'executed_at',  90, 'Logs de automação — 90 dias'),
  ('crm_automation_logs',          'created_at',   90, 'Logs de automação CRM — 90 dias'),
  ('error_logs',                   'created_at',   90, 'Logs de erro — 90 dias'),
  ('incoming_webhook_logs',        'created_at',   90, 'Logs de webhook — 90 dias'),
  ('connection_test_logs',         'created_at',   90, 'Logs de teste de conexão — 90 dias'),
  ('access_blocked_log',           'created_at',   90, 'Log de bloqueios de acesso — 90 dias'),
  ('sequence_events',              'created_at',  365, 'Eventos de sequência — 1 ano'),
  ('sequence_send_log',            'created_at',  365, 'Envios de sequência — 1 ano'),
  ('sms_campaign_recipients',      'created_at',  365, 'Recipientes de campanhas SMS — 1 ano'),
  ('contact_cadence_audit',        'created_at',  730, 'Auditoria de cadência — 2 anos'),
  ('contact_preferences_audit',    'created_at',  730, 'Auditoria de preferências — 2 anos'),
  ('contact_relatives_audit',      'changed_at',  730, 'Auditoria de familiares — 2 anos'),
  ('contact_time_analysis_audit',  'created_at',  730, 'Auditoria de análise de tempo — 2 anos'),
  ('interactions_audit',           'created_at',  730, 'Auditoria de interações — 2 anos'),
  ('disc_analysis_history_audit',  'created_at',  730, 'Auditoria DISC — 2 anos'),
  ('psychographic_audit_log',      'created_at',  730, 'Auditoria psicográfica — 2 anos'),
  ('social_consent_audit',         'created_at',  730, 'Auditoria de consentimento social — 2 anos'),
  ('reframing_analysis_audit',     'created_at',  730, 'Auditoria de reframing — 2 anos'),
  ('life_events_history',          'changed_at',  730, 'Histórico de eventos de vida — 2 anos'),
  ('neuro_behavioral_history',     'created_at',  730, 'Histórico neuro-comportamental — 2 anos'),
  ('social_life_events',           'created_at',   90, 'Eventos sociais descartados — 90 dias'),
  ('audit_log',                    'created_at',  365, 'Trilha de auditoria — 12 meses (ADR-015-1)'),
  ('connection_quotas',            'period_start', 730, 'Cotas de conexão — 24 meses (ADR-015-1)')
ON CONFLICT (table_name) DO UPDATE
  SET date_column = EXCLUDED.date_column,
      retention_days = EXCLUDED.retention_days,
      description = EXCLUDED.description
  WHERE public.data_retention_policies.date_column IS DISTINCT FROM EXCLUDED.date_column
     OR public.data_retention_policies.description IS DISTINCT FROM EXCLUDED.description;

UPDATE public.data_retention_policies
SET extra_where = 'status IN (''dismissed'',''rejected'')'
WHERE table_name = 'social_life_events' AND extra_where IS NULL;

-- Políticas cuja tabela ou coluna de data não existe são desativadas em vez de
-- falharem silenciosamente a cada execução.
UPDATE public.data_retention_policies p
SET is_active = false,
    description = COALESCE(p.description, '') || ' [coluna de data inexistente]'
WHERE p.is_active = true
  AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns c
    WHERE c.table_schema = 'public'
      AND c.table_name = p.table_name
      AND c.column_name = p.date_column
  )
  AND COALESCE(p.description, '') NOT LIKE '%[coluna de data inexistente]%';

CREATE OR REPLACE FUNCTION public.apply_retention_policies(p_dry_run boolean DEFAULT false)
RETURNS TABLE(tbl TEXT, deleted_count BIGINT, error_message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  pol RECORD;
  del_count BIGINT;
  sql_cmd TEXT;
  where_clause TEXT;
BEGIN
  FOR pol IN SELECT * FROM public.data_retention_policies WHERE is_active = true ORDER BY table_name LOOP
    BEGIN
      where_clause := format('%I < now() - (%s || '' days'')::interval', pol.date_column, pol.retention_days);
      IF pol.extra_where IS NOT NULL AND length(trim(pol.extra_where)) > 0 THEN
        where_clause := where_clause || ' AND (' || pol.extra_where || ')';
      END IF;

      IF p_dry_run THEN
        EXECUTE format('SELECT count(*) FROM public.%I WHERE %s', pol.table_name, where_clause)
          INTO del_count;
      ELSE
        EXECUTE format('DELETE FROM public.%I WHERE %s', pol.table_name, where_clause);
        GET DIAGNOSTICS del_count = ROW_COUNT;

        UPDATE public.data_retention_policies
          SET last_run_at = now(), last_deleted_count = del_count
          WHERE id = pol.id;

        INSERT INTO public.audit_log (table_name, record_id, action, new_data)
        VALUES (pol.table_name, pol.id, 'DELETE',
                jsonb_build_object('deleted', del_count,
                                   'retention_days', pol.retention_days,
                                   'source', 'apply_retention_policies'));
      END IF;

      tbl := pol.table_name; deleted_count := del_count; error_message := NULL;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      tbl := pol.table_name; deleted_count := 0; error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.apply_retention_policies(boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.apply_retention_policies(boolean) TO service_role;

DROP FUNCTION IF EXISTS public.apply_retention_policies();

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'apply-data-retention-daily') THEN
      PERFORM cron.unschedule('apply-data-retention-daily');
    END IF;
    PERFORM cron.schedule('apply-data-retention-daily', '15 3 * * *',
      'SELECT public.apply_retention_policies(false);');
  END IF;
END $$;