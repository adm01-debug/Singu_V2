-- Log idempotente de envios de recovery-link pos-migracao.
--
-- Existia apenas em scripts/migration/sql/create-reset-log.sql, fora de
-- supabase/migrations, e portanto nunca foi aplicada: em producao
-- public.migration_password_reset_log nao existe (pg_class, 2026-12-08).
-- A edge function clear-must-reset-flag (index.ts:68-71) faz
-- `.from("migration_password_reset_log").update({ completed_at, status: "sent" })`
-- como best-effort e nao checa o erro, entao a conclusao do reset de senha
-- nunca era registrada e a falha passava em silencio.
--
-- Idempotente: pode rodar mais de uma vez. Em producao ja aplicada, e no-op.

CREATE TABLE IF NOT EXISTS public.migration_password_reset_log (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL,
  email_hash    text NOT NULL,
  status        text NOT NULL CHECK (status IN ('pending','sent','skipped','failed')),
  attempts      int  NOT NULL DEFAULT 0,
  error_code    text,
  error_message text,
  provider      text,
  sent_at       timestamptz,
  completed_at  timestamptz,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT migration_password_reset_log_user_unique UNIQUE (user_id)
);

CREATE INDEX IF NOT EXISTS idx_mprl_status    ON public.migration_password_reset_log (status);
CREATE INDEX IF NOT EXISTS idx_mprl_sent_at   ON public.migration_password_reset_log (sent_at DESC);
CREATE INDEX IF NOT EXISTS idx_mprl_completed ON public.migration_password_reset_log (completed_at DESC);

GRANT SELECT, INSERT, UPDATE ON public.migration_password_reset_log TO authenticated;
GRANT ALL ON public.migration_password_reset_log TO service_role;

ALTER TABLE public.migration_password_reset_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "mprl_admin_read" ON public.migration_password_reset_log;
CREATE POLICY "mprl_admin_read"
  ON public.migration_password_reset_log
  FOR SELECT
  TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));

CREATE OR REPLACE FUNCTION public.tg_mprl_touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

-- Funcao de trigger nasce com EXECUTE para PUBLIC (padrao do CREATE FUNCTION); ela so
-- roda pelo trigger, entao a ACL de producao e owner apenas.
REVOKE ALL ON FUNCTION public.tg_mprl_touch_updated_at() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_mprl_touch ON public.migration_password_reset_log;
CREATE TRIGGER trg_mprl_touch
  BEFORE UPDATE ON public.migration_password_reset_log
  FOR EACH ROW EXECUTE FUNCTION public.tg_mprl_touch_updated_at();