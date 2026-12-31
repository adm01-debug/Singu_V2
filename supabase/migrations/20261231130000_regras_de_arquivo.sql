-- Envio e abertura de arquivos por pessoa logada: documentos, anexos, áudios e fotos.
-- As regras de leitura passam a olhar só a linha de quem pergunta em zapp_history.admin_grants. Quem enxerga o quê não muda,
-- salvo as concessões encerradas abaixo.
-- A pasta "logos" recebe arquivo só do servidor: nenhuma tela grava nela (o logo da empresa vai para "company-logos").
-- Os logos que já estão lá continuam abrindo.

SET lock_timeout TO '5s';

-- Concessão encerrada fica guardada, com data e motivo, e deixa de valer em toda regra que a consulta.
ALTER TABLE zapp_history.admin_grants ADD COLUMN IF NOT EXISTS encerrada_em timestamptz;
ALTER TABLE zapp_history.admin_grants ADD COLUMN IF NOT EXISTS encerrada_motivo text;
COMMENT ON COLUMN zapp_history.admin_grants.encerrada_em IS 'Quando a concessão deixou de valer. Nulo = valendo. A linha não se apaga.';

ALTER POLICY ag_admin_read ON zapp_history.admin_grants USING (user_id = (SELECT auth.uid()) AND encerrada_em IS NULL);

-- Roda com o acesso do banco, sem passar pela regra acima: confere aqui.
CREATE OR REPLACE FUNCTION zapp_history.user_can_access_contact(p_contact_id uuid, p_user_id uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'zapp_history', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.contacts c
    WHERE c.id = p_contact_id
      AND c.deleted_at IS NULL
      AND (
        c.user_id = p_user_id
        OR EXISTS (SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = p_user_id AND g.encerrada_em IS NULL)
      )
  );
$function$;

-- Concessão de quem não tem papel no sistema e nunca entrou.
UPDATE zapp_history.admin_grants g
   SET encerrada_em = now(), encerrada_motivo = 'conta sem papel e sem nenhum acesso (20261231130000)'
 WHERE g.encerrada_em IS NULL
   AND NOT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = g.user_id)
   AND NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = g.user_id AND u.last_sign_in_at IS NOT NULL);

DROP POLICY IF EXISTS logos_authenticated_insert ON storage.objects;
DROP POLICY IF EXISTS logos_authenticated_update ON storage.objects;

-- A regra de pasta pergunta o papel por public.fn_chave_pix_tem_papel; ela é SECURITY DEFINER porque public.user_roles
-- é fechada para leitura direta (em produção só service_role e a hibernação "dormant" existem). Sem definer, a regra
-- via lista de papéis vazia e recusava o envio legítimo.
CREATE OR REPLACE FUNCTION public.fn_chave_pix_tem_papel(p_papeis text[])
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles ur
     WHERE ur.user_id = auth.uid() AND ur.role::text = ANY (p_papeis)
  );
$function$;
REVOKE ALL ON FUNCTION public.fn_chave_pix_tem_papel(text[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.fn_chave_pix_tem_papel(text[]) TO authenticated, service_role;

RESET lock_timeout;

-- DOWN MIGRATION (manual):
-- UPDATE zapp_history.admin_grants SET encerrada_em = NULL, encerrada_motivo = NULL WHERE encerrada_motivo LIKE '%(20261231130000)';
-- CREATE OR REPLACE FUNCTION zapp_history.user_can_access_contact(p_contact_id uuid, p_user_id uuid DEFAULT auth.uid())
--  RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'public', 'zapp_history', 'pg_temp'
-- AS $function$ SELECT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = p_contact_id AND c.deleted_at IS NULL AND (c.user_id = p_user_id
--    OR EXISTS (SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = p_user_id))) $function$;
-- ALTER POLICY ag_admin_read ON zapp_history.admin_grants USING ((user_id = (SELECT auth.uid())) OR (EXISTS (
--   SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = (SELECT auth.uid()))));
-- (as duas colunas ficam: guardam quando e por que uma concessão foi encerrada)
-- CREATE POLICY logos_authenticated_insert ON storage.objects FOR INSERT TO authenticated
--   WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY logos_authenticated_update ON storage.objects FOR UPDATE TO authenticated
--   USING (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL) WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
