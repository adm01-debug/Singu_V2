-- Envio e abertura de arquivos por pessoa logada: documentos, anexos, áudios e fotos.
-- As regras de leitura passam a olhar só a linha de quem pergunta em zapp_history.admin_grants. Quem enxerga o quê não muda.
-- A pasta "logos" recebe arquivo só do servidor: nenhuma tela grava nela (o logo da empresa vai para "company-logos").
-- Os logos que já estão lá continuam abrindo.

SET lock_timeout TO '5s';

ALTER POLICY ag_admin_read ON zapp_history.admin_grants USING (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS logos_authenticated_insert ON storage.objects;
DROP POLICY IF EXISTS logos_authenticated_update ON storage.objects;

RESET lock_timeout;

-- DOWN MIGRATION (manual):
-- ALTER POLICY ag_admin_read ON zapp_history.admin_grants USING ((user_id = (SELECT auth.uid())) OR (EXISTS (
--   SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = (SELECT auth.uid()))));
-- CREATE POLICY logos_authenticated_insert ON storage.objects FOR INSERT TO authenticated
--   WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY logos_authenticated_update ON storage.objects FOR UPDATE TO authenticated
--   USING (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL) WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
