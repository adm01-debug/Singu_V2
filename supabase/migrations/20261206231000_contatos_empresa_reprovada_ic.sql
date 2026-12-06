-- Contatos de empresa reprovada pela Inteligência Comercial somem para o vendedor
-- (dono, 06/12/2026; regras.md, seção 4: reprovada "continua no banco, mas sem acesso de nenhum vendedor").
--
-- Como era (depois de 20261206210500): companies_reprovada_ic_restrita esconde a EMPRESA reprovada de
-- quem não é admin, gestor ou IC, mas os CONTATOS dela (contacts.user_id = vendedor) e os dados pessoais
-- ligados ao contato (telefone, e-mail, endereço, rede social, parentes) continuavam visíveis e editáveis
-- pelo vendedor dono da linha.
--
-- O que muda: policy RESTRICTIVE (soma-se como "E" às que existem; não muda o que se vê das demais
-- empresas) em contacts e nas filhas com dado pessoal. Mesmo padrão de companies_reprovada_ic_restrita:
-- quem pode ver reprovadas (fn_pode_ver_reprovadas_ic(): admin, gestor, IC) passa; para os demais, linha
-- de contato cuja empresa está reprovada some para leitura e escrita.
--
-- Por que funções SECURITY DEFINER novas: a empresa reprovada já é invisível para o vendedor, então um
-- EXISTS em companies dentro da policy (que roda sob o RLS do próprio vendedor) nunca a encontraria e
-- deixaria o contato visível. As duas funções só respondem sim/não para um id, STABLE, search_path fixo.
-- fn_pode_ver_reprovadas_ic() é chamada como (SELECT ...) e é avaliada uma vez por consulta.
-- Índices: contacts.company_id (idx_contacts_company) e <filha>.contact_id já existem.

CREATE OR REPLACE FUNCTION public.fn_empresa_reprovada_ic(p_company_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_company_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.companies co
    WHERE co.id = p_company_id AND co.ic_reprovada_em IS NOT NULL
  );
$function$;

CREATE OR REPLACE FUNCTION public.fn_contato_de_empresa_reprovada_ic(p_contact_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    JOIN public.companies co ON co.id = c.company_id
    WHERE c.id = p_contact_id AND co.ic_reprovada_em IS NOT NULL
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_empresa_reprovada_ic(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.fn_contato_de_empresa_reprovada_ic(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_empresa_reprovada_ic(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.fn_contato_de_empresa_reprovada_ic(uuid) TO authenticated, service_role;

DROP POLICY IF EXISTS contacts_reprovada_ic_restrita ON public.contacts;
CREATE POLICY contacts_reprovada_ic_restrita ON public.contacts
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_empresa_reprovada_ic(company_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_empresa_reprovada_ic(company_id));

DROP POLICY IF EXISTS contact_phones_reprovada_ic_restrita ON public.contact_phones;
CREATE POLICY contact_phones_reprovada_ic_restrita ON public.contact_phones
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id));

DROP POLICY IF EXISTS contact_emails_reprovada_ic_restrita ON public.contact_emails;
CREATE POLICY contact_emails_reprovada_ic_restrita ON public.contact_emails
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id));

DROP POLICY IF EXISTS contact_addresses_reprovada_ic_restrita ON public.contact_addresses;
CREATE POLICY contact_addresses_reprovada_ic_restrita ON public.contact_addresses
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id));

DROP POLICY IF EXISTS contact_social_media_reprovada_ic_restrita ON public.contact_social_media;
CREATE POLICY contact_social_media_reprovada_ic_restrita ON public.contact_social_media
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id));

DROP POLICY IF EXISTS contact_relatives_reprovada_ic_restrita ON public.contact_relatives;
CREATE POLICY contact_relatives_reprovada_ic_restrita ON public.contact_relatives
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id))
  WITH CHECK ((SELECT public.fn_pode_ver_reprovadas_ic()) OR NOT public.fn_contato_de_empresa_reprovada_ic(contact_id));

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- DROP POLICY IF EXISTS contact_relatives_reprovada_ic_restrita ON public.contact_relatives;
-- DROP POLICY IF EXISTS contact_social_media_reprovada_ic_restrita ON public.contact_social_media;
-- DROP POLICY IF EXISTS contact_addresses_reprovada_ic_restrita ON public.contact_addresses;
-- DROP POLICY IF EXISTS contact_emails_reprovada_ic_restrita ON public.contact_emails;
-- DROP POLICY IF EXISTS contact_phones_reprovada_ic_restrita ON public.contact_phones;
-- DROP POLICY IF EXISTS contacts_reprovada_ic_restrita ON public.contacts;
-- DROP FUNCTION IF EXISTS public.fn_contato_de_empresa_reprovada_ic(uuid);
-- DROP FUNCTION IF EXISTS public.fn_empresa_reprovada_ic(uuid);
-- COMMIT;
