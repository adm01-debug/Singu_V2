-- Volta da 20261231130000_regras_de_arquivo.sql (E180 - registro; nao execute).
-- Segue a volta oficial do ramo da PR (#1177) e acrescenta o que a ida criou e a oficial nao desfaz:
-- public.fn_chave_pix_tem_papel(text[]) nao existia em producao; a volta fecha o EXECUTE para PUBLIC,
-- anon e authenticated e a remove. A ida nao deixa outro objeto dependendo dela (as policies de pasta
-- que a citariam ficaram nas regras de storage do proprio hospedeiro e nao no repo), por isso o DROP
-- e sem CASCADE. O schema zapp_history e a tabela admin_grants NAO caem: guardam concessoes de acesso.
SET lock_timeout TO '5s';
BEGIN;

UPDATE zapp_history.admin_grants SET encerrada_em = NULL, encerrada_motivo = NULL
 WHERE encerrada_em IS NOT NULL AND encerrada_motivo LIKE '%(20261231130000)';

CREATE OR REPLACE FUNCTION zapp_history.user_can_access_contact(p_contact_id uuid, p_user_id uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'zapp_history', 'pg_temp'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = p_contact_id AND c.deleted_at IS NULL
    AND (c.user_id = p_user_id
      OR EXISTS (SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = p_user_id)))
$function$;

ALTER POLICY ag_admin_read ON zapp_history.admin_grants
  USING ((user_id = (SELECT auth.uid())) OR (EXISTS (
    SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = (SELECT auth.uid()))));

DROP POLICY IF EXISTS wm_authenticated_read ON storage.objects;
DROP POLICY IF EXISTS am_authenticated_read ON storage.objects;

DROP POLICY IF EXISTS logos_authenticated_insert ON storage.objects;
CREATE POLICY logos_authenticated_insert ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
DROP POLICY IF EXISTS logos_authenticated_update ON storage.objects;
CREATE POLICY logos_authenticated_update ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL)
  WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);

-- public.fn_chave_pix_tem_papel(text[]) ja existia desde a 20261207015300 (mesmo corpo, SECURITY DEFINER);
-- a ida so repetiu CREATE OR REPLACE e confirmou o REVOKE/GRANT. A volta devolve a permissao a forma
-- anterior: sem EXECUTE para PUBLIC e anon, com authenticated e service_role. A funcao fica.
DO $e180_volta$
BEGIN
  IF to_regprocedure('public.fn_chave_pix_tem_papel(text[])') IS NOT NULL THEN
    REVOKE ALL ON FUNCTION public.fn_chave_pix_tem_papel(text[]) FROM PUBLIC, anon;
    GRANT EXECUTE ON FUNCTION public.fn_chave_pix_tem_papel(text[]) TO authenticated, service_role;
  END IF;
END $e180_volta$;

COMMIT;
