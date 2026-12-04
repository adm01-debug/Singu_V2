-- SEG-011 — o administrador passa a conseguir auditar a operação.
--
-- Estado conferido em produção (pgxfvjmuubtbowutlide) em 02/12/2026:
--   pg_policies / public.audit_log — três policies, nenhuma de admin:
--     "System can insert audit logs"      INSERT  {authenticated}  WITH CHECK (auth.uid() = user_id)
--     "Users can view their own audit logs" SELECT {authenticated}  USING      (auth.uid() = user_id)
--     "audit_log_service"                 ALL     {service_role}    USING/CHECK true
--
-- Consequência: a tela de trilha de auditoria do admin
-- (src/pages/AdminAuditTrail.tsx:71, que lê `.from('audit_log')`) mostra só as
-- ações do PRÓPRIO admin. Não existe forma de auditar outra pessoa — a trilha
-- existe e não serve para o que foi feita.
--
-- Esta migration acrescenta a leitura total para quem tem o papel `admin`.
-- Nenhuma policy existente é removida ou alterada: quem lê o próprio rastro
-- continua lendo.
--
-- Também revoga os grants de UPDATE e DELETE que `authenticated` tinha na
-- tabela (information_schema.role_table_grants: DELETE, INSERT, SELECT, UPDATE).
-- Hoje esses grants NÃO abrem porta — sem policy permissiva de UPDATE/DELETE a
-- RLS já recusa — mas uma trilha de auditoria é append-only por definição, e
-- deixar o grant significa que qualquer policy `ALL` acrescentada no futuro
-- viraria permissão de apagar o próprio rastro sem ninguém perceber.

DROP POLICY IF EXISTS "audit_log_admin_select" ON public.audit_log;
CREATE POLICY "audit_log_admin_select"
  ON public.audit_log FOR SELECT TO authenticated
  USING (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));

REVOKE UPDATE, DELETE ON public.audit_log FROM authenticated;

-- ROLLBACK (não executar junto com o avanço):
-- GRANT UPDATE, DELETE ON public.audit_log TO authenticated;
-- DROP POLICY IF EXISTS "audit_log_admin_select" ON public.audit_log;
