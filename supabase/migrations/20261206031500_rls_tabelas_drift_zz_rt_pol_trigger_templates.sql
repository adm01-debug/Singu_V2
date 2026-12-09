-- SEGU-034: fecha as 3 tabelas de drift que ficaram fora da cobertura RLS/grants.
--
-- 1) public.zz_rt_pol: tabela orfa (nenhuma migration, nenhuma funcao do banco e
--    nenhum arquivo do repo a referenciam), com RLS DESLIGADA e GRANT de
--    SELECT/INSERT/UPDATE/DELETE para authenticated. Guarda politica de retencao
--    (table_name, date_column, retention_days, is_active, extra_where), ou seja
--    qualquer usuario logado podia ler e reescrever regras de expurgo.
-- 2) public.trigger_templates: a unica policy para authenticated era
--    trigger_templates_owner_access ALL USING true WITH CHECK true -> qualquer
--    logado lia e alterava todos os templates.
-- 3) public._stg_pac_nums: staging de carga com RLS ligada e zero policies
--    (ja negava tudo), mas ainda com GRANT para authenticated.
--
-- Nada e apagado: so RLS, policies e grants mudam. Dados preservados.
--
-- A migration e forward-only: nao recria tabela, so aperta o que ja existe. Num
-- banco novo (replay do CI) o `IF EXISTS` deixa o passo sem efeito — a tabela
-- so nasce no stub porque existe em producao criada fora de migration.
--
-- ROLLBACK (nao recomendado - reabre os buracos):
--   ALTER TABLE public.zz_rt_pol DISABLE ROW LEVEL SECURITY;
--   DROP POLICY IF EXISTS zz_rt_pol_admin_all ON public.zz_rt_pol;
--   GRANT SELECT, INSERT, UPDATE, DELETE ON public.zz_rt_pol TO authenticated;
--   DROP POLICY IF EXISTS trigger_templates_select ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_insert_own ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_update_own ON public.trigger_templates;
--   DROP POLICY IF EXISTS trigger_templates_delete_own ON public.trigger_templates;
--   CREATE POLICY trigger_templates_owner_access ON public.trigger_templates
--     FOR ALL TO authenticated USING (true) WITH CHECK (true);
--   GRANT SELECT, INSERT, UPDATE, DELETE ON public._stg_pac_nums TO authenticated;

-- ---------------------------------------------------------------- zz_rt_pol
DO $$
BEGIN
  IF to_regclass('public.zz_rt_pol') IS NULL THEN
    RETURN;
  END IF;
  ALTER TABLE public.zz_rt_pol ENABLE ROW LEVEL SECURITY;
  REVOKE ALL ON TABLE public.zz_rt_pol FROM authenticated;
  REVOKE ALL ON TABLE public.zz_rt_pol FROM anon;
  EXECUTE $p$DROP POLICY IF EXISTS zz_rt_pol_admin_all ON public.zz_rt_pol$p$;
  EXECUTE $p$CREATE POLICY zz_rt_pol_admin_all ON public.zz_rt_pol
    FOR ALL TO authenticated
    USING (public.has_role(auth.uid(), 'admin'::public.app_role))
    WITH CHECK (public.has_role(auth.uid(), 'admin'::public.app_role))$p$;
  EXECUTE $p$COMMENT ON TABLE public.zz_rt_pol IS
    'Politica de retencao/expurgo por tabela. Orfa em 2026-12: sem produtor e sem consumidor no repo ou no banco. Acesso restrito a admin (SEGU-034).'$p$;
END $$;

-- -------------------------------------------------------- trigger_templates
-- trigger_templates tambem existe em producao fora de migration: num banco novo
-- ela nao nasce, entao o bloco inteiro fica condicionado a ela existir.
DO $$
BEGIN
  IF to_regclass('public.trigger_templates') IS NULL THEN
    RETURN;
  END IF;

  ALTER TABLE IF EXISTS public.trigger_templates ENABLE ROW LEVEL SECURITY;
  CREATE POLICY trigger_templates_select ON public.trigger_templates
    FOR SELECT
    TO authenticated
    USING (true);

  DROP POLICY IF EXISTS trigger_templates_insert_own ON public.trigger_templates;
  CREATE POLICY trigger_templates_insert_own ON public.trigger_templates
    FOR INSERT
    TO authenticated
    WITH CHECK (created_by = (SELECT auth.uid()));

  DROP POLICY IF EXISTS trigger_templates_update_own ON public.trigger_templates;
  CREATE POLICY trigger_templates_update_own ON public.trigger_templates
    FOR UPDATE
    TO authenticated
    USING (created_by = (SELECT auth.uid()) OR public.has_role(auth.uid(), 'admin'::public.app_role))
    WITH CHECK (created_by = (SELECT auth.uid()) OR public.has_role(auth.uid(), 'admin'::public.app_role));

  DROP POLICY IF EXISTS trigger_templates_delete_own ON public.trigger_templates;
  CREATE POLICY trigger_templates_delete_own ON public.trigger_templates
    FOR DELETE
    TO authenticated
    USING (created_by = (SELECT auth.uid()) OR public.has_role(auth.uid(), 'admin'::public.app_role));

  -- ------------------------------------------------------------ _stg_pac_nums
  REVOKE ALL ON TABLE public._stg_pac_nums FROM authenticated;
  REVOKE ALL ON TABLE public._stg_pac_nums FROM anon;

  COMMENT ON TABLE public._stg_pac_nums IS
    'Staging de carga de numeros PAC. RLS ligada sem policy (nega tudo) e sem grant para anon/authenticated (SEGU-034).';
END $$;
