-- Contato sem empresa deixava de ser escondido de quem nao e admin/gestor/IC.
--
-- A policy RESTRICTIVE contacts_reprovada_ic_restrita (20261206231000) usa
--   fn_pode_ver_reprovadas_ic() OR NOT fn_empresa_reprovada_ic(company_id)
-- e fn_empresa_reprovada_ic(NULL) devolvia FALSE (nao ha empresa reprovada), entao
-- "NOT false" = TRUE e a linha passava. Como a policy e RESTRICTIVE, ela soma por AND as
-- permissivas: o efeito real era liberar TODO contato com company_id nulo para qualquer
-- authenticated, mesmo sem ser dono da linha.
--
-- Medido em producao em 2026-12-24 com o JWT da conta de CI (qa-rls-baseline, sem papel e
-- sem carteira): 8 de 8 contatos visiveis no PostgREST eram exatamente os 8 com
-- company_id nulo; os 15 do mesmo usuario com empresa continuavam escondidos. Prova por
-- policy: contacts_carteira_select 0, contacts_compartilhado_select 0, contacts_gestor_select 0
-- e contacts_reprovada_ic_restrita 8.
--
-- A funcao existe para responder "esta empresa esta reprovada pela IC?"; para contato sem
-- empresa a resposta correta e TRUE (nao ha empresa reprovada a barrar), para que o NOT da
-- policy deixe de conceder acesso. Ela so e usada em contextos onde TRUE (nao esconder)
-- e o neutro, entao o resto continua igual:
--   contacts, contact_phones/emails/addresses/social_media/relatives (company_id/contact_id nulo)
--   carrier_pracas e company_regime_tributario: carrier_id/company_id nulo ja e barrado pela
--   outra metade da policy (EXISTS da empresa/carrier), entao a mudanca nao abre nada.

CREATE OR REPLACE FUNCTION public.fn_empresa_reprovada_ic(p_company_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_company_id IS NULL OR EXISTS (
    SELECT 1 FROM public.companies co
    WHERE co.id = p_company_id AND co.ic_reprovada_em IS NOT NULL
  );
$function$;

-- DOWN MIGRATION (rollback manual; nao roda sozinho)
-- CREATE OR REPLACE FUNCTION public.fn_empresa_reprovada_ic(p_company_id uuid)
-- RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER
-- SET search_path TO 'public', 'pg_catalog'
-- AS $$ SELECT p_company_id IS NOT NULL AND EXISTS (
--   SELECT 1 FROM public.companies co WHERE co.id = p_company_id AND co.ic_reprovada_em IS NOT NULL); $$;
