-- Volta de 20261231148000_leitura_da_gestao.
-- A ida so ALTERA policy de leitura: deixa o gestor (e o administrador com segundo fator) ler telefone, e-mail,
-- contato, negocio e interacao de todos. A volta devolve as quatro tabelas de telefone e e-mail a regra anterior:
-- so o dono do cadastro, o administrador e o servidor da carteira. Nenhuma linha muda.
-- A ida criou tambem as regras _gestor_select e _admin_select; a volta derruba.
DROP POLICY IF EXISTS company_phones_gestor_select ON public.company_phones;
DROP POLICY IF EXISTS contact_phones_gestor_select ON public.contact_phones;
DROP POLICY IF EXISTS contacts_admin_select ON public.contacts;
DROP POLICY IF EXISTS deals_admin_select ON public.deals;
DROP POLICY IF EXISTS interactions_admin_select ON public.interactions;
DROP POLICY IF EXISTS company_emails_gestor_select ON public.company_emails;
DROP POLICY IF EXISTS contact_emails_gestor_select ON public.contact_emails;

-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

ALTER POLICY singu_company_relation_scope ON public.company_phones USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_phones.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));

ALTER POLICY singu_company_relation_scope ON public.company_emails USING (
    EXISTS (SELECT 1 FROM public.companies c WHERE c.id = company_emails.company_id AND c.user_id = (SELECT auth.uid()))
    OR (SELECT public.has_role(auth.uid(), 'admin'::public.app_role))
    OR company_id IN (SELECT public.fn_carteira_minhas_empresas()));

ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_phones USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));

ALTER POLICY contact_relation_active_owner_or_admin ON public.contact_emails USING (
    EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.user_id = (SELECT auth.uid()))
    OR ((SELECT public.has_role(auth.uid(), 'admin'::public.app_role)) AND (SELECT auth.jwt() ->> 'aal') = 'aal2')
    OR EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));

COMMIT;
