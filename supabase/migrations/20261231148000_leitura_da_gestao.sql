-- A gestão lê o que a regra já dizia que lê.
--
--   * Gestor: telefone e e-mail de empresa e de contato. Contatos, negócios e interações ele já lia.
--   * Administrador com segundo fator: contatos, negócios e interações de todos. Telefones e e-mails ele já lia.
--   * Leads: entram com a 20261231220000 (leads_gestor_select).
-- É só leitura: as regras de gravar não mudam. Nenhuma linha muda.

SET lock_timeout TO '5s';

-- A restrição das quatro tabelas vale para ler e gravar; aqui ela só deixa de barrar o gestor.
ALTER POLICY singu_company_relation_scope ON public.company_phones USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_phones.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas())
    OR (SELECT public.has_role(auth.uid(), 'manager'::public.app_role)));
ALTER POLICY singu_company_relation_scope ON public.company_emails USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_emails.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas())
    OR (SELECT public.has_role(auth.uid(), 'manager'::public.app_role)));
ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_phones USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas()))
    OR (SELECT public.has_role(auth.uid(), 'manager'::public.app_role)));
ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_emails USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas()))
    OR (SELECT public.has_role(auth.uid(), 'manager'::public.app_role)));

-- Alterar e apagar e-mail: a própria regra pede dono, carteira ou administrador. O gestor lê sem gravar, e para os demais nada muda.
ALTER POLICY company_emails_update ON public.company_emails USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_emails.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));
ALTER POLICY company_emails_delete ON public.company_emails USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_emails.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));
ALTER POLICY contact_emails_update ON public.contact_emails USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));
ALTER POLICY contact_emails_delete ON public.contact_emails USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));

DO $leitura$
DECLARE
  t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['company_phones', 'contact_phones'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_gestor_select', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING ((SELECT public.has_role(auth.uid(), ''manager''::public.app_role)))', t || '_gestor_select', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['contacts', 'deals', 'interactions'] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', t || '_admin_select', t);
    EXECUTE format('CREATE POLICY %I ON public.%I FOR SELECT TO authenticated USING ((SELECT public.has_role(auth.uid(), ''admin''::public.app_role)) AND (SELECT auth.jwt() ->> ''aal'') = ''aal2'')', t || '_admin_select', t);
  END LOOP;
END $leitura$;

RESET lock_timeout;

-- DOWN MIGRATION (manual, testada: devolve as regras que valiam em produção em 28/12/2026):
-- DROP POLICY IF EXISTS company_phones_gestor_select ON public.company_phones;
-- DROP POLICY IF EXISTS contact_phones_gestor_select ON public.contact_phones;
-- DROP POLICY IF EXISTS contacts_admin_select ON public.contacts;
-- DROP POLICY IF EXISTS deals_admin_select ON public.deals;
-- DROP POLICY IF EXISTS interactions_admin_select ON public.interactions;
-- ALTER POLICY singu_company_relation_scope ON public.company_phones USING (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_phones.company_id AND c.user_id = (SELECT auth.uid())) OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));
-- ALTER POLICY singu_company_relation_scope ON public.company_emails USING (EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_emails.company_id AND c.user_id = (SELECT auth.uid())) OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));
-- ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_phones USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid())) OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2') OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));
-- ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_emails USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid())) OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2') OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));
-- ALTER POLICY company_emails_update ON public.company_emails USING ((SELECT auth.uid()) IS NOT NULL);
-- ALTER POLICY company_emails_delete ON public.company_emails USING ((SELECT auth.uid()) IS NOT NULL);
-- ALTER POLICY contact_emails_update ON public.contact_emails USING ((SELECT auth.uid()) IS NOT NULL);
-- ALTER POLICY contact_emails_delete ON public.contact_emails USING ((SELECT auth.uid()) IS NOT NULL);
