-- REV-007 — escrita de território deixa de ser livre para qualquer usuário logado.
--
-- Estado conferido em produção (pgxfvjmuubtbowutlide) em 02/12/2026:
--   pg_policies: a ÚNICA policy de public.territories era `territories_all`,
--   cmd = ALL, roles = {authenticated},
--   USING      = ((SELECT auth.uid()) IS NOT NULL)
--   WITH CHECK = ((SELECT auth.uid()) IS NOT NULL)
-- Ou seja: qualquer usuário autenticado podia criar, editar e EXCLUIR qualquer
-- território, inclusive o de outro gestor.
--
-- public.territories NÃO tem coluna `user_id` (information_schema.columns:
-- id, name, description, states[], cities[], manager_id, is_active, metadata,
-- created_at). O responsável por um território é `manager_id`.
--
-- A tabela tem 0 linhas hoje, então nenhuma linha existente perde acesso.
--
-- Regra que passa a valer:
--   SELECT  — todo autenticado (território é dado de referência da operação)
--   INSERT  — admin ou manager
--   UPDATE  — admin, manager, ou o responsável do próprio território
--   DELETE  — admin ou manager
--
-- `auth.uid()` vai dentro de (SELECT ...) porque o Postgres avalia o subselect
-- uma vez por consulta em vez de uma vez por linha — mesmo padrão da policy
-- antiga e recomendação do próprio Supabase.

DROP POLICY IF EXISTS "territories_all" ON public.territories;

DROP POLICY IF EXISTS "territorios_leitura_autenticada" ON public.territories;
CREATE POLICY "territorios_leitura_autenticada"
  ON public.territories FOR SELECT TO authenticated
  USING (true);

DROP POLICY IF EXISTS "territorios_criacao_gestao" ON public.territories;
CREATE POLICY "territorios_criacao_gestao"
  ON public.territories FOR INSERT TO authenticated
  WITH CHECK (
    public.has_role((SELECT auth.uid()), 'admin'::public.app_role)
    OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)
  );

DROP POLICY IF EXISTS "territorios_edicao_gestao_ou_responsavel" ON public.territories;
CREATE POLICY "territorios_edicao_gestao_ou_responsavel"
  ON public.territories FOR UPDATE TO authenticated
  USING (
    public.has_role((SELECT auth.uid()), 'admin'::public.app_role)
    OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)
    OR manager_id = (SELECT auth.uid())
  )
  WITH CHECK (
    public.has_role((SELECT auth.uid()), 'admin'::public.app_role)
    OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)
    OR manager_id = (SELECT auth.uid())
  );

DROP POLICY IF EXISTS "territorios_exclusao_gestao" ON public.territories;
CREATE POLICY "territorios_exclusao_gestao"
  ON public.territories FOR DELETE TO authenticated
  USING (
    public.has_role((SELECT auth.uid()), 'admin'::public.app_role)
    OR public.has_role((SELECT auth.uid()), 'manager'::public.app_role)
  );

-- ROLLBACK (não executar junto com o avanço):
-- DROP POLICY IF EXISTS "territorios_exclusao_gestao" ON public.territories;
-- DROP POLICY IF EXISTS "territorios_edicao_gestao_ou_responsavel" ON public.territories;
-- DROP POLICY IF EXISTS "territorios_criacao_gestao" ON public.territories;
-- DROP POLICY IF EXISTS "territorios_leitura_autenticada" ON public.territories;
-- CREATE POLICY "territories_all" ON public.territories FOR ALL TO authenticated
--   USING ((SELECT auth.uid()) IS NOT NULL)
--   WITH CHECK ((SELECT auth.uid()) IS NOT NULL);
