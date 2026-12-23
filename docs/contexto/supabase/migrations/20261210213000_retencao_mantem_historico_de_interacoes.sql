-- REGRA DE NEGÓCIO DO DONO (10/12/2026): NENHUMA INTERAÇÃO PODE SER APAGADA. NUNCA.
-- Documentada em docs/contexto/regras/manual/regras.md (seção "Interações nunca são apagadas").
--
-- Diagnóstico (produção, 2026-12-10):
--   * O cron apply-data-retention-daily (03:15 UTC) apagou 12.027 linhas de
--     public.interactions em 2026-12-10, todas importadas do Bitrix com created_at
--     entre 2021-07-05 e 2023-12-08 (política 'interactions', 1095 dias).
--   * O Bitrix será desligado; o Singu é a única cópia do histórico de relacionamento.
--   * As linhas apagadas estão íntegras em public.interactions_audit (operation =
--     'DELETE') e são restauradas por script de dados, depois desta migration.
--
-- O que esta migration faz:
--   1. Desliga a retenção por idade de interactions, interactions_audit,
--      whatsapp_messages e call_logs.
--   2. CHECK em data_retention_policies impede religar a retenção dessas tabelas.
--   3. Gatilho BEFORE DELETE e BEFORE TRUNCATE nas 4 tabelas recusa qualquer exclusão,
--      venha da tela, de edge function, de cron ou de script com service_role.
--      Correção de conteúdo continua possível por UPDATE; anonimização LGPD usa UPDATE.
--
-- Idempotente. As migrations 20261202134740 e 20261203120500 não alteram is_active de
-- política existente, então reaplicá-las não religa a retenção.

BEGIN;

SET LOCAL lock_timeout = '10s';

UPDATE public.data_retention_policies
SET is_active = false
WHERE table_name IN ('interactions', 'interactions_audit', 'whatsapp_messages', 'call_logs')
  AND is_active = true;

ALTER TABLE public.data_retention_policies
  DROP CONSTRAINT IF EXISTS data_retention_policies_interacoes_nunca_apagadas;
ALTER TABLE public.data_retention_policies
  ADD CONSTRAINT data_retention_policies_interacoes_nunca_apagadas
  CHECK (NOT is_active OR table_name NOT IN ('interactions', 'interactions_audit', 'whatsapp_messages', 'call_logs'));

CREATE OR REPLACE FUNCTION public.bloqueia_exclusao_de_interacao()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  RAISE EXCEPTION 'Interações não podem ser apagadas (regra de negócio do dono, 10/12/2026). Tabela: %', TG_TABLE_NAME
    USING ERRCODE = 'insufficient_privilege',
          HINT = 'Corrija o conteúdo com UPDATE; para LGPD use a anonimização.';
END;
$$;

REVOKE ALL ON FUNCTION public.bloqueia_exclusao_de_interacao() FROM PUBLIC, anon, authenticated;

DO $$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['interactions', 'interactions_audit', 'whatsapp_messages', 'call_logs'] LOOP
    IF to_regclass('public.' || t) IS NOT NULL THEN
      EXECUTE format('DROP TRIGGER IF EXISTS bloqueia_exclusao ON public.%I', t);
      EXECUTE format('CREATE TRIGGER bloqueia_exclusao BEFORE DELETE ON public.%I FOR EACH ROW EXECUTE FUNCTION public.bloqueia_exclusao_de_interacao()', t);
      EXECUTE format('DROP TRIGGER IF EXISTS bloqueia_truncate ON public.%I', t);
      EXECUTE format('CREATE TRIGGER bloqueia_truncate BEFORE TRUNCATE ON public.%I FOR EACH STATEMENT EXECUTE FUNCTION public.bloqueia_exclusao_de_interacao()', t);
    END IF;
  END LOOP;
END;
$$;

COMMIT;

-- DOWN MIGRATION (Rollback) — só com ordem expressa do dono.
/*
BEGIN;
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['interactions','interactions_audit','whatsapp_messages','call_logs'] LOOP
    EXECUTE format('DROP TRIGGER IF EXISTS bloqueia_exclusao ON public.%I', t);
    EXECUTE format('DROP TRIGGER IF EXISTS bloqueia_truncate ON public.%I', t);
  END LOOP; END $$;
DROP FUNCTION IF EXISTS public.bloqueia_exclusao_de_interacao();
ALTER TABLE public.data_retention_policies DROP CONSTRAINT IF EXISTS data_retention_policies_interacoes_nunca_apagadas;
COMMIT;
*/
