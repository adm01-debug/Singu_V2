-- Etapa 63 do plano da auditoria (16/12/2026): aplica no banco a regra de visibilidade decidida pelo dono
-- em 06/12/2026 (docs/contexto/regras/manual/regras.md, PR #556): o vendedor vê a SUA carteira; gestor e
-- admin veem tudo (policies já existentes); a empresa reprovada pela IC continua escondida (RESTRICTIVE
-- intocada).
-- Até aqui o acesso de companies dependia de companies.user_id, que não é a carteira: 94% das empresas
-- estão sem user_id e quase todas as demais apontam para usuários que não existem. A carteira real é
-- customers.vendedor_id (Bitrix -> profiles.bitrix_user_id), a mesma de carteira_minha_listar(), mais as
-- proteções ativas (carteira_protecoes).
-- O vendedor passa a ver e editar as empresas da carteira, seus endereços/e-mails/telefones e os contatos
-- dessas empresas (com e-mails e telefones). Não ganha DELETE em companies nem em contacts.
BEGIN;

-- Ids das empresas da carteira de quem chama, calculados UMA vez por consulta (a policy usa
-- "id IN (SELECT ...)", que vira subplano com hash) em vez de uma subconsulta por linha.
-- DEFINER porque customers e carteira_protecoes não são legíveis pelo vendedor (só admin/gestor).
CREATE OR REPLACE FUNCTION public.fn_carteira_minhas_empresas()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.company_id
    FROM public.customers c
   WHERE c.vendedor_id = public.fn_usuario_app_id()
     AND c.deleted_at IS NULL
     AND c.company_id IS NOT NULL
  UNION
  SELECT p.company_id
    FROM public.carteira_protecoes p
   WHERE p.vendedor_id = public.fn_usuario_app_id()
     AND p.encerrada_em IS NULL
     AND p.company_id IS NOT NULL
$function$;
REVOKE ALL ON FUNCTION public.fn_carteira_minhas_empresas() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_carteira_minhas_empresas() TO authenticated, service_role;
COMMENT ON FUNCTION public.fn_carteira_minhas_empresas() IS
  'RLS: ids das empresas da carteira do próprio chamador (customers.vendedor_id = fn_usuario_app_id() e proteções ativas). Regra do dono de 06/12/2026.';

-- ── companies ──
-- companies_* e contacts_* "qualquer logado lê/cria/altera/apaga" (auth.uid() IS NOT NULL) existem só no
-- repositório: na produção já tinham sido removidas (medido em 16/12/2026). Contradizem a regra de 06/12;
-- na produção estes DROP não mudam nada. Criar segue pelas policies de dono; apagar, só admin.
DROP POLICY IF EXISTS companies_select ON public.companies;
DROP POLICY IF EXISTS companies_insert ON public.companies;
DROP POLICY IF EXISTS companies_update ON public.companies;
DROP POLICY IF EXISTS companies_delete ON public.companies;
DROP POLICY IF EXISTS contacts_select ON public.contacts;
DROP POLICY IF EXISTS contacts_insert ON public.contacts;
DROP POLICY IF EXISTS contacts_update ON public.contacts;
DROP POLICY IF EXISTS contacts_delete ON public.contacts;
DROP POLICY IF EXISTS companies_carteira_select ON public.companies;
CREATE POLICY companies_carteira_select ON public.companies FOR SELECT TO authenticated USING (id IN (SELECT public.fn_carteira_minhas_empresas()));
DROP POLICY IF EXISTS companies_carteira_update ON public.companies;
CREATE POLICY companies_carteira_update ON public.companies FOR UPDATE TO authenticated USING (id IN (SELECT public.fn_carteira_minhas_empresas())) WITH CHECK (id IN (SELECT public.fn_carteira_minhas_empresas()));

-- ── endereços, e-mails e telefones da empresa ──
DROP POLICY IF EXISTS singu_company_relation_scope ON public.company_addresses;
CREATE POLICY singu_company_relation_scope ON public.company_addresses AS RESTRICTIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_addresses.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_addresses.company_id IN (SELECT public.fn_carteira_minhas_empresas()))
  WITH CHECK ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_addresses.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_addresses.company_id IN (SELECT public.fn_carteira_minhas_empresas()));
DROP POLICY IF EXISTS singu_company_relation_scope ON public.company_emails;
CREATE POLICY singu_company_relation_scope ON public.company_emails AS RESTRICTIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_emails.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_emails.company_id IN (SELECT public.fn_carteira_minhas_empresas()))
  WITH CHECK ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_emails.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_emails.company_id IN (SELECT public.fn_carteira_minhas_empresas()));
DROP POLICY IF EXISTS singu_company_relation_scope ON public.company_phones;
CREATE POLICY singu_company_relation_scope ON public.company_phones AS RESTRICTIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_phones.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_phones.company_id IN (SELECT public.fn_carteira_minhas_empresas()))
  WITH CHECK ((EXISTS ( SELECT 1
   FROM public.companies c
  WHERE ((c.id = company_phones.company_id) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR ( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role)
  OR company_phones.company_id IN (SELECT public.fn_carteira_minhas_empresas()));
-- company_phones só tinha permissivas de dono e admin: a carteira precisa de uma própria.
DROP POLICY IF EXISTS company_phones_carteira ON public.company_phones;
CREATE POLICY company_phones_carteira ON public.company_phones FOR ALL TO authenticated USING (company_id IN (SELECT public.fn_carteira_minhas_empresas())) WITH CHECK (company_id IN (SELECT public.fn_carteira_minhas_empresas()));

-- ── contatos das empresas da carteira ──
DROP POLICY IF EXISTS contacts_carteira_select ON public.contacts;
CREATE POLICY contacts_carteira_select ON public.contacts FOR SELECT TO authenticated
  USING (deleted_at IS NULL AND company_id IN (SELECT public.fn_carteira_minhas_empresas()));
DROP POLICY IF EXISTS contacts_carteira_update ON public.contacts;
CREATE POLICY contacts_carteira_update ON public.contacts FOR UPDATE TO authenticated
  USING (deleted_at IS NULL AND company_id IN (SELECT public.fn_carteira_minhas_empresas())) WITH CHECK (company_id IN (SELECT public.fn_carteira_minhas_empresas()));
DROP POLICY IF EXISTS contact_relation_active_owner_or_admin ON public.contact_emails;
CREATE POLICY contact_relation_active_owner_or_admin ON public.contact_emails AS RESTRICTIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE ((c.id = contact_emails.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))
  OR EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL
    AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())))
  WITH CHECK ((EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE ((c.id = contact_emails.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))
  OR EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE c.id = contact_emails.contact_id AND c.deleted_at IS NULL
    AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));
DROP POLICY IF EXISTS contact_relation_active_owner_or_admin ON public.contact_phones;
CREATE POLICY contact_relation_active_owner_or_admin ON public.contact_phones AS RESTRICTIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE ((c.id = contact_phones.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))
  OR EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL
    AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())))
  WITH CHECK ((EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE ((c.id = contact_phones.contact_id) AND (c.deleted_at IS NULL) AND (c.user_id = ( SELECT auth.uid() AS uid))))) OR (( SELECT public.has_role(auth.uid(), 'admin'::public.app_role) AS has_role) AND (( SELECT (auth.jwt() ->> 'aal'::text)) = 'aal2'::text))
  OR EXISTS ( SELECT 1
   FROM public.contacts c
  WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL
    AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));
-- contact_phones só tinha permissivas de dono do contato e admin.
DROP POLICY IF EXISTS contact_phones_carteira ON public.contact_phones;
CREATE POLICY contact_phones_carteira ON public.contact_phones FOR ALL TO authenticated
  USING (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL
                 AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())))
  WITH CHECK (EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = contact_phones.contact_id AND c.deleted_at IS NULL
                 AND c.company_id IN (SELECT public.fn_carteira_minhas_empresas())));

COMMIT;

-- DOWN MIGRATION (Rollback)
/*
BEGIN;
DROP POLICY IF EXISTS companies_carteira_select ON public.companies;
DROP POLICY IF EXISTS companies_carteira_update ON public.companies;
DROP POLICY IF EXISTS company_phones_carteira ON public.company_phones;
DROP POLICY IF EXISTS contacts_carteira_select ON public.contacts;
DROP POLICY IF EXISTS contacts_carteira_update ON public.contacts;
DROP POLICY IF EXISTS contact_phones_carteira ON public.contact_phones;
-- singu_company_relation_scope e contact_relation_active_owner_or_admin: recriar sem o trecho
-- "fn_carteira_minhas_empresas()" (versões anteriores na produção em 16/12/2026).
DROP FUNCTION IF EXISTS public.fn_carteira_minhas_empresas();
COMMIT;
*/
