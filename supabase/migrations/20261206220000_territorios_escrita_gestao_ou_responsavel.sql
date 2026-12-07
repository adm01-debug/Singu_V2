-- REV-007 (volta parcial) — a varredura de RLS de 20261205220000 recriou a escrita
-- de public.territories como só-admin (`territories_admin_all`) e reabriu uma
-- leitura redundante (`territories_read_authenticated`). O teste
-- tests/rls/territories_owner_scope.sql provou a regressão: o responsável pelo
-- território (coluna `manager_id`) voltou a não conseguir editar o próprio
-- território.
--
-- O que 20261205220000 acrescentou de bom continua valendo: `ENABLE ROW LEVEL
-- SECURITY` explícito e a leitura para todo autenticado. O que volta é a regra
-- de escrita do REV-007:
--   SELECT  — todo autenticado (território é dado de referência da operação)
--   INSERT  — admin ou manager
--   UPDATE  — admin, manager, ou o responsável do próprio território
--   DELETE  — admin ou manager
--
-- Como as policies permissivas somam com OR, a `territories_admin_all` precisa
-- sair; se ficasse, qualquer conta sem papel continuaria sem escrever só porque
-- as demais policies não valem para ela — mas a leitura duplicada ficaria.

-- run.sh aplica esta migration com 4 personas lendo o banco vivo: sem timeout
-- explicito o ALTER espera para sempre o lock de uma transacao de teste e o step
-- inteiro morre com lock_timeout. 10s basta — o lock e momentaneo.
SET LOCAL lock_timeout = '10s';

ALTER TABLE public.territories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "territories_admin_all" ON public.territories;
DROP POLICY IF EXISTS "territories_read_authenticated" ON public.territories;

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
-- CREATE POLICY "territories_admin_all" ON public.territories FOR ALL TO authenticated
--   USING (public.has_role(auth.uid(), 'admin'))
--   WITH CHECK (public.has_role(auth.uid(), 'admin'));
-- CREATE POLICY "territories_read_authenticated" ON public.territories FOR SELECT TO authenticated USING (true);
