-- Volta de 20261231130000_regras_de_arquivo.
-- A ida acrescenta as colunas de encerramento em admin_grants, aperta a regra ag_admin_read, troca
-- user_can_access_contact e derruba as regras de escrita em logos. A volta devolve as regras e a funcao.
-- As duas colunas ficam: guardam quando e por que uma concessao foi encerrada (mesma decisao da PR original).
-- O schema zapp_history e a tabela admin_grants, que a ida cria quando faltam, NAO caem na volta:
-- derrubar schema apaga concessao que pode estar em uso.
-- Como rodar: psql -v ON_ERROR_STOP=1 --single-transaction -f <este arquivo>

BEGIN;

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

-- As regras de leitura da midia de conversa nascem nesta entrega; a volta as tira (quem dependia delas volta ao
-- estado de antes, em que so o servidor lia).
DROP POLICY IF EXISTS wm_authenticated_read ON storage.objects;
DROP POLICY IF EXISTS am_authenticated_read ON storage.objects;

CREATE POLICY logos_authenticated_insert ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
CREATE POLICY logos_authenticated_update ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL)
  WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);

COMMIT;
