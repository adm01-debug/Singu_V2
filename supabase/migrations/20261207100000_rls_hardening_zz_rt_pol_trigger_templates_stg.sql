-- Hardening de RLS/grants (07/12/2026). Nenhuma linha é apagada; idempotente.
-- ROLLBACK (manual):
--   DROP POLICY IF EXISTS zz_rt_pol_admin_read ON public.zz_rt_pol;
--   ALTER TABLE public.zz_rt_pol DISABLE ROW LEVEL SECURITY;
--   GRANT INSERT, UPDATE, DELETE ON public.zz_rt_pol TO authenticated;
--   DROP POLICY IF EXISTS trigger_templates_read_authenticated ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_insert_admin ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_update_admin ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_delete_admin ON public.trigger_templates;
--   CREATE POLICY trigger_templates_owner_access ON public.trigger_templates FOR ALL TO authenticated USING (true) WITH CHECK (true);
--   GRANT SELECT, INSERT, UPDATE, DELETE ON public._stg_pac_nums TO authenticated;
-- A 20261127000000_legado_dormant_reativado.sql recria trigger_templates_owner_access a cada
-- aplicação da cadeia; esta migration roda depois dela, e a guarda
-- tests/rls/retencao_e_catalogo_grants.sql acusa se a policy voltar.
-- Nota: public.zz_rt_pol existe só no estado de produção (criada fora da cadeia de migrations);
-- em ambiente reconstruído o bloco 1 é no-op por desenho.
DO $m$
BEGIN
  -- 1) zz_rt_pol: fixture de teste sem RLS e com escrita liberada a authenticated.
  IF to_regclass('public.zz_rt_pol') IS NOT NULL THEN
    ALTER TABLE public.zz_rt_pol ENABLE ROW LEVEL SECURITY;
    REVOKE INSERT, UPDATE, DELETE ON public.zz_rt_pol FROM authenticated;
    DROP POLICY IF EXISTS zz_rt_pol_admin_read ON public.zz_rt_pol;
    CREATE POLICY zz_rt_pol_admin_read ON public.zz_rt_pol
      FOR SELECT TO authenticated
      USING (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
  END IF;

  -- 2) trigger_templates: policy FOR ALL (true/true) deixava qualquer logado reescrever o catálogo.
  IF to_regclass('public.trigger_templates') IS NOT NULL THEN
    ALTER TABLE public.trigger_templates ENABLE ROW LEVEL SECURITY;
    DROP POLICY IF EXISTS trigger_templates_owner_access ON public.trigger_templates;
    DROP POLICY IF EXISTS trigger_templates_read_authenticated ON public.trigger_templates;
    CREATE POLICY trigger_templates_read_authenticated ON public.trigger_templates
      FOR SELECT TO authenticated USING (true);
    DROP POLICY IF EXISTS trigger_templates_insert_admin ON public.trigger_templates;
    CREATE POLICY trigger_templates_insert_admin ON public.trigger_templates
      FOR INSERT TO authenticated
      WITH CHECK (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
    DROP POLICY IF EXISTS trigger_templates_update_admin ON public.trigger_templates;
    CREATE POLICY trigger_templates_update_admin ON public.trigger_templates
      FOR UPDATE TO authenticated
      USING (public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
      WITH CHECK (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
    DROP POLICY IF EXISTS trigger_templates_delete_admin ON public.trigger_templates;
    CREATE POLICY trigger_templates_delete_admin ON public.trigger_templates
      FOR DELETE TO authenticated
      USING (public.has_role((SELECT auth.uid()), 'admin'::public.app_role));
  END IF;

  -- 3) _stg_pac_nums: staging vazio, RLS sem policy; remove o privilégio morto de authenticated.
  IF to_regclass('public._stg_pac_nums') IS NOT NULL THEN
    REVOKE ALL ON public._stg_pac_nums FROM authenticated;
  END IF;
END
$m$;
