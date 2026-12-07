-- Gestor comercial vê tudo (regras.md, seção 2: "Gestor comercial | Ver tudo"; dono, 06/12/2026).
--
-- Como era (estrutura de produção, cópia somente leitura de 02/12/2026): o papel do gestor é
-- 'manager' em public.app_role (atribuído em public.user_roles), mas NENHUMA policy o reconhece.
-- companies, contacts, interactions e deals só abrem para o dono da linha (user_id = auth.uid());
-- customers, customer_purchases e customer_rotation_state só para admin; sales_opportunities,
-- customer_events e customer_ownership_history para dono ou admin. Resultado: o gestor via 0 empresas
-- de outros vendedores.
--
-- O que muda: uma policy PERMISSIVE só de leitura para o gestor em cada tabela central do cadastro e da
-- carteira. Permissive soma-se como "OU" às que já existem: o vendedor continua vendo exatamente o que
-- via. Policies RESTRICTIVE continuam valendo para o gestor (ex.: a da empresa reprovada pela IC, que
-- já libera o gestor). Escrita do gestor não muda.
--
-- O papel é lido por public.has_role() (SECURITY DEFINER, STABLE, search_path fixo), chamado como
-- (SELECT ...) para o Postgres avaliar uma vez por consulta, não por linha.
-- sales_opportunities: o admin só lê com MFA (aal2); o gestor segue a mesma exigência.

DROP POLICY IF EXISTS companies_gestor_select ON public.companies;
CREATE POLICY companies_gestor_select ON public.companies
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS contacts_gestor_select ON public.contacts;
CREATE POLICY contacts_gestor_select ON public.contacts
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS customers_gestor_select ON public.customers;
CREATE POLICY customers_gestor_select ON public.customers
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS interactions_gestor_select ON public.interactions;
CREATE POLICY interactions_gestor_select ON public.interactions
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS deals_gestor_select ON public.deals;
CREATE POLICY deals_gestor_select ON public.deals
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS sales_opportunities_gestor_mfa_select ON public.sales_opportunities;
CREATE POLICY sales_opportunities_gestor_mfa_select ON public.sales_opportunities
  FOR SELECT TO authenticated
  USING (
    (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
    AND (SELECT (auth.jwt() ->> 'aal')) = 'aal2'
  );

DROP POLICY IF EXISTS customer_ownership_history_gestor_select ON public.customer_ownership_history;
CREATE POLICY customer_ownership_history_gestor_select ON public.customer_ownership_history
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS customer_events_gestor_select ON public.customer_events;
CREATE POLICY customer_events_gestor_select ON public.customer_events
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS customer_purchases_gestor_select ON public.customer_purchases;
CREATE POLICY customer_purchases_gestor_select ON public.customer_purchases
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

DROP POLICY IF EXISTS customer_rotation_state_gestor_select ON public.customer_rotation_state;
CREATE POLICY customer_rotation_state_gestor_select ON public.customer_rotation_state
  FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- DROP POLICY IF EXISTS customer_rotation_state_gestor_select ON public.customer_rotation_state;
-- DROP POLICY IF EXISTS customer_purchases_gestor_select ON public.customer_purchases;
-- DROP POLICY IF EXISTS customer_events_gestor_select ON public.customer_events;
-- DROP POLICY IF EXISTS customer_ownership_history_gestor_select ON public.customer_ownership_history;
-- DROP POLICY IF EXISTS sales_opportunities_gestor_mfa_select ON public.sales_opportunities;
-- DROP POLICY IF EXISTS deals_gestor_select ON public.deals;
-- DROP POLICY IF EXISTS interactions_gestor_select ON public.interactions;
-- DROP POLICY IF EXISTS customers_gestor_select ON public.customers;
-- DROP POLICY IF EXISTS contacts_gestor_select ON public.contacts;
-- DROP POLICY IF EXISTS companies_gestor_select ON public.companies;
-- COMMIT;
