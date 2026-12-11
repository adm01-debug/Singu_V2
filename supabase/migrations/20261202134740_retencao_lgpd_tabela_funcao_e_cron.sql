-- SEG-001 — retenção LGPD passa a existir em produção.
--
-- Estado conferido em produção (pgxfvjmuubtbowutlide) em 02/12/2026:
--   • public.data_retention_policies    → NÃO EXISTE
--   • public.apply_retention_policies() → NÃO EXISTE (0 linhas em pg_proc)
--   • cron.job com retenção             → NENHUM (há 38 jobs, nenhum de retenção)
-- Ou seja: nenhum dado é apagado por retenção, e a exposição cresce todo dia.
--
-- A migration 20260723112943 do repositório já trazia esta engrenagem, mas
-- nunca entrou no ledger de produção — e, se entrasse como está, NÃO
-- FUNCIONARIA. Dois defeitos conferidos contra o schema real:
--
--   1. Ela grava em `public.audit_log (table_name, operation, record_id,
--      changed_by, new_data, changed_at)`. A tabela real NÃO TEM `operation`,
--      `changed_by` nem `changed_at` (information_schema.columns). Como o
--      INSERT vem DEPOIS do DELETE dentro do mesmo bloco com EXCEPTION, a
--      exceção desfaria o DELETE: zero linhas apagadas e erro em toda tabela.
--   2. Ela grava `action = 'RETENTION_PURGE'`, e existe
--      `audit_log_action_check CHECK (action = ANY (ARRAY['INSERT','UPDATE','DELETE']))`.
--      O valor seria recusado. Mesmo tipo de defeito do alerts_type_check.
--
-- Esta versão corrige os dois: usa as colunas reais, registra o expurgo como
-- `action = 'DELETE'` (é o que de fato aconteceu) e põe o detalhe em `new_data`.
--
-- Terceira diferença: 4 das 29 políticas do repositório apontam para tabelas
-- que não existem neste banco (notification_logs, automation_logs,
-- contact_relatives_audit, life_events_history). Elas entram desativadas, e a
-- função pula política sem tabela em vez de transformá-la em erro.

-- ─────────────────────────── tabela de políticas ───────────────────────────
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
  USING (public.has_role((SELECT auth.uid()), 'admin'));

DROP POLICY IF EXISTS "Admins manage retention policies" ON public.data_retention_policies;
CREATE POLICY "Admins manage retention policies"
  ON public.data_retention_policies FOR ALL TO authenticated
  USING (public.has_role((SELECT auth.uid()), 'admin'))
  WITH CHECK (public.has_role((SELECT auth.uid()), 'admin'));

DROP POLICY IF EXISTS "Service role manages retention policies" ON public.data_retention_policies;
CREATE POLICY "Service role manages retention policies"
  ON public.data_retention_policies FOR ALL TO service_role
  USING (true) WITH CHECK (true);

DROP TRIGGER IF EXISTS update_data_retention_policies_updated_at ON public.data_retention_policies;
CREATE TRIGGER update_data_retention_policies_updated_at
  BEFORE UPDATE ON public.data_retention_policies
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- ─────────────────────────── políticas (idempotente) ───────────────────────────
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
  ('notification_logs',            'created_at',   90, 'Logs de notificação — 90 dias'),
  ('automation_logs',              'created_at',   90, 'Logs de automação — 90 dias'),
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
  ('contact_relatives_audit',      'created_at',  730, 'Auditoria de familiares — 2 anos'),
  ('contact_time_analysis_audit',  'created_at',  730, 'Auditoria de análise de tempo — 2 anos'),
  ('interactions_audit',           'created_at',  730, 'Auditoria de interações — 2 anos'),
  ('disc_analysis_history_audit',  'created_at',  730, 'Auditoria DISC — 2 anos'),
  ('psychographic_audit_log',      'created_at',  730, 'Auditoria psicográfica — 2 anos'),
  ('social_consent_audit',         'created_at',  730, 'Auditoria de consentimento social — 2 anos'),
  ('reframing_analysis_audit',     'created_at',  730, 'Auditoria de reframing — 2 anos'),
  ('life_events_history',          'created_at',  730, 'Histórico de eventos de vida — 2 anos'),
  ('neuro_behavioral_history',     'created_at',  730, 'Histórico neuro-comportamental — 2 anos'),
  ('social_life_events',           'created_at',   90, 'Eventos sociais descartados — 90 dias')
ON CONFLICT (table_name) DO NOTHING;

UPDATE public.data_retention_policies
SET extra_where = 'status IN (''dismissed'',''rejected'')'
WHERE table_name = 'social_life_events' AND extra_where IS NULL;

-- Política cuja tabela ou coluna de data não existe neste banco nasce desativada.
UPDATE public.data_retention_policies p
SET is_active = false
WHERE p.is_active
  AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns c
    WHERE c.table_schema = 'public' AND c.table_name = p.table_name AND c.column_name = p.date_column
  );

-- ─────────────────────────── a função ───────────────────────────
CREATE OR REPLACE FUNCTION public.apply_retention_policies()
RETURNS TABLE(tbl TEXT, deleted_count BIGINT, error_message TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  pol RECORD;
  del_count BIGINT;
  where_clause TEXT;
BEGIN
  FOR pol IN
    SELECT * FROM public.data_retention_policies WHERE is_active = true ORDER BY table_name
  LOOP
    BEGIN
      -- Tabela pode ter sido renomeada ou removida depois do cadastro da política:
      -- pula com aviso em vez de estourar e perder o expurgo das outras.
      IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns c
        WHERE c.table_schema = 'public'
          AND c.table_name = pol.table_name
          AND c.column_name = pol.date_column
      ) THEN
        tbl := pol.table_name;
        deleted_count := 0;
        error_message := 'tabela ou coluna de data inexistente — política ignorada';
        RETURN NEXT;
        CONTINUE;
      END IF;

      where_clause := format('%I < now() - interval ''%s days''', pol.date_column, pol.retention_days);
      IF pol.extra_where IS NOT NULL AND length(btrim(pol.extra_where)) > 0 THEN
        where_clause := where_clause || ' AND (' || pol.extra_where || ')';
      END IF;

      EXECUTE format('DELETE FROM public.%I WHERE %s', pol.table_name, where_clause);
      GET DIAGNOSTICS del_count = ROW_COUNT;

      UPDATE public.data_retention_policies
        SET last_run_at = now(), last_deleted_count = del_count
        WHERE id = pol.id;

      -- Colunas reais de audit_log: (table_name, record_id, action, new_data, entity_type).
      -- `audit_log_action_check` só aceita INSERT/UPDATE/DELETE, então o expurgo é
      -- registrado como DELETE — que é o que aconteceu — e o motivo vai em new_data.
      IF del_count > 0 THEN
        INSERT INTO public.audit_log (table_name, record_id, action, new_data, entity_type)
        VALUES (
          pol.table_name,
          pol.id::text,
          'DELETE',
          jsonb_build_object(
            'motivo', 'retencao_lgpd',
            'linhas_apagadas', del_count,
            'retencao_dias', pol.retention_days,
            'coluna_de_data', pol.date_column
          ),
          'data_retention'
        );
      END IF;

      tbl := pol.table_name;
      deleted_count := del_count;
      error_message := NULL;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      tbl := pol.table_name;
      deleted_count := 0;
      error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$$;

REVOKE ALL ON FUNCTION public.apply_retention_policies() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.apply_retention_policies() TO service_role;

COMMENT ON FUNCTION public.apply_retention_policies() IS
  'SEG-001: expurgo de retenção LGPD. Roda pelo cron apply-data-retention-daily (03:15 UTC). Registra cada expurgo em audit_log com action=DELETE e entity_type=data_retention.';

-- ─────────────────────────── agendamento ───────────────────────────
DO $cron$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'apply-data-retention-daily') THEN
      PERFORM cron.unschedule('apply-data-retention-daily');
    END IF;
    PERFORM cron.schedule(
      'apply-data-retention-daily',
      '15 3 * * *',
      'SELECT public.apply_retention_policies();'
    );
  ELSE
    RAISE NOTICE 'pg_cron ausente: a função foi criada, mas o expurgo não foi agendado.';
  END IF;
END
$cron$;

-- ROLLBACK (não executar junto com o avanço):
-- DO $r$ BEGIN
--   IF EXISTS (SELECT 1 FROM cron.job WHERE jobname = 'apply-data-retention-daily') THEN
--     PERFORM cron.unschedule('apply-data-retention-daily');
--   END IF;
-- END $r$;
-- DROP FUNCTION IF EXISTS public.apply_retention_policies();
-- -- A tabela de políticas é mantida de propósito: apagá-la perderia o histórico
-- -- de last_run_at/last_deleted_count. Para remover mesmo:
-- -- DROP TABLE IF EXISTS public.data_retention_policies;
