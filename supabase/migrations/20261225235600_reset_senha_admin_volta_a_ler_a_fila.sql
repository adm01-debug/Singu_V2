-- Fila de aprovacao de reset de senha: a policy RESTRICTIVE
-- password_reset_requests_internal_deny_all (USING false) se soma por AND as
-- permissivas e bloqueia ate o admin de ler, aprovar ou rejeitar pedidos
-- (pg_policies de producao, 2026-12-25). Removida ela, valem as permissivas que
-- ja existem: admin gerencia tudo; usuario comum so le os proprios pedidos.
-- anon continua sem GRANT na tabela.

DROP POLICY IF EXISTS "password_reset_requests_internal_deny_all" ON public.password_reset_requests;

-- DOWN MIGRATION
-- CREATE POLICY "password_reset_requests_internal_deny_all" ON public.password_reset_requests
--   AS RESTRICTIVE FOR ALL TO anon, authenticated USING (false);
