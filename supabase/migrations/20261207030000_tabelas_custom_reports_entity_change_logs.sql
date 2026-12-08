-- Cria public.custom_reports e public.entity_change_logs (referenciadas por funções existentes, mas
-- inexistentes no banco) e remove a auto-criação de tabela por DDL dentro de save_custom_report e
-- log_entity_change (EXCEPTION WHEN undefined_table -> CREATE TABLE sem RLS).
--
-- Rollback (apaga relatórios salvos e histórico, sem volta):
--   DROP TRIGGER IF EXISTS trg_custom_reports_updated_at ON public.custom_reports;
--   DROP TABLE IF EXISTS public.custom_reports;
--   DROP TABLE IF EXISTS public.entity_change_logs;
--   -- e reaplicar as definições antigas das duas funções (bloco EXCEPTION), se necessário.
--
-- Decisões:
--  * Privilégios: o default ACL de public para o criador `postgres` dá a authenticated
--    SELECT/INSERT/UPDATE/DELETE/MAINTAIN e nada a anon. O REVOKE abaixo tira esse excesso e garante
--    que o log seja append-only e escrito só por service_role.
--  * entity_change_logs: leitura só admin (a RPC get_entity_history é histórico multi-autor; escopo
--    por autor a deixaria silenciosamente parcial). Escrita só service_role: log_entity_change é
--    SECURITY INVOKER, portanto chamada por usuário comum recebe 42501 (nenhum consumidor no front hoje).
--    user_id NULL só é gravável por service_role: passe p_user_id explícito em chamada de job.
--  * custom_reports: dono edita/exclui o próprio; is_public=true expõe name/description/query_config/
--    columns a todo usuário autenticado (é o contrato de get_available_reports). owner_name vem de
--    profiles (RLS própria-linha-ou-admin): para não-admin volta NULL em relatório de outra pessoa.
--  * Fora do escopo: video_import_queue (depende de product_videos, inexistente; decisão de modelagem).

-- ---------- custom_reports ----------
CREATE TABLE IF NOT EXISTS public.custom_reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  description text,
  report_type text DEFAULT 'table',
  query_config jsonb DEFAULT '{}'::jsonb,
  columns jsonb DEFAULT '[]'::jsonb,
  is_public boolean DEFAULT false,
  user_id uuid REFERENCES public.profiles(id),
  run_count integer DEFAULT 0,
  last_run_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.custom_reports ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.custom_reports ALTER COLUMN created_at SET NOT NULL;
ALTER TABLE public.custom_reports ALTER COLUMN updated_at SET DEFAULT now();
ALTER TABLE public.custom_reports ALTER COLUMN updated_at SET NOT NULL;

COMMENT ON TABLE public.custom_reports IS
  'Relatórios personalizados (save_custom_report / get_available_reports / run_custom_report). user_id NULL só por service_role (visível só a admin).';

CREATE INDEX IF NOT EXISTS idx_custom_reports_user ON public.custom_reports (user_id);

ALTER TABLE public.custom_reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS custom_reports_select ON public.custom_reports;
CREATE POLICY custom_reports_select ON public.custom_reports
  FOR SELECT TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR is_public
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  );

DROP POLICY IF EXISTS custom_reports_insert ON public.custom_reports;
CREATE POLICY custom_reports_insert ON public.custom_reports
  FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS custom_reports_update ON public.custom_reports;
CREATE POLICY custom_reports_update ON public.custom_reports
  FOR UPDATE TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  )
  WITH CHECK (
    user_id = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  );

DROP POLICY IF EXISTS custom_reports_delete ON public.custom_reports;
CREATE POLICY custom_reports_delete ON public.custom_reports
  FOR DELETE TO authenticated
  USING (
    user_id = (SELECT auth.uid())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  );

REVOKE ALL ON TABLE public.custom_reports FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.custom_reports TO authenticated;
GRANT ALL ON TABLE public.custom_reports TO service_role;

DROP TRIGGER IF EXISTS trg_custom_reports_updated_at ON public.custom_reports;
CREATE TRIGGER trg_custom_reports_updated_at
  BEFORE UPDATE ON public.custom_reports
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();

-- ---------- entity_change_logs ----------
CREATE TABLE IF NOT EXISTS public.entity_change_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  entity_type text NOT NULL,
  entity_id uuid NOT NULL,
  action text NOT NULL,
  old_data jsonb,
  new_data jsonb,
  changed_fields text[],
  user_id uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
ALTER TABLE public.entity_change_logs ALTER COLUMN created_at SET DEFAULT now();
ALTER TABLE public.entity_change_logs ALTER COLUMN created_at SET NOT NULL;

COMMENT ON TABLE public.entity_change_logs IS
  'Histórico de alterações por entidade (log_entity_change / get_entity_history / compare_entity_versions). Append-only; escrita só service_role; leitura só admin. user_id sem FK de propósito.';

CREATE INDEX IF NOT EXISTS idx_change_logs_entity ON public.entity_change_logs (entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_change_logs_date ON public.entity_change_logs (created_at);
CREATE INDEX IF NOT EXISTS idx_change_logs_user ON public.entity_change_logs (user_id);

ALTER TABLE public.entity_change_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS entity_change_logs_insert ON public.entity_change_logs;
DROP POLICY IF EXISTS entity_change_logs_select ON public.entity_change_logs;
CREATE POLICY entity_change_logs_select ON public.entity_change_logs
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

REVOKE ALL ON TABLE public.entity_change_logs FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.entity_change_logs TO authenticated;
GRANT ALL ON TABLE public.entity_change_logs TO service_role;

-- ---------- funções: remove o DDL de auto-criação (assinatura, defaults e demais atributos idênticos) ----------
CREATE OR REPLACE FUNCTION public.save_custom_report(
  p_name text,
  p_description text DEFAULT NULL::text,
  p_report_type text DEFAULT 'table'::text,
  p_query_config jsonb DEFAULT '{}'::jsonb,
  p_columns jsonb DEFAULT '[]'::jsonb,
  p_is_public boolean DEFAULT false,
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_report_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO custom_reports (name, description, report_type, query_config, columns, is_public, user_id)
  VALUES (p_name, p_description, p_report_type, p_query_config, p_columns, p_is_public, p_user_id)
  RETURNING id INTO v_report_id;

  RETURN v_report_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.log_entity_change(
  p_entity_type text,
  p_entity_id uuid,
  p_action text,
  p_old_data jsonb DEFAULT NULL::jsonb,
  p_new_data jsonb DEFAULT NULL::jsonb,
  p_changed_fields text[] DEFAULT NULL::text[],
  p_user_id uuid DEFAULT auth.uid()
)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_log_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO entity_change_logs (entity_type, entity_id, action, old_data, new_data, changed_fields, user_id)
  VALUES (p_entity_type, p_entity_id, p_action, p_old_data, p_new_data, p_changed_fields, p_user_id)
  RETURNING id INTO v_log_id;

  RETURN v_log_id;
END;
$function$;
