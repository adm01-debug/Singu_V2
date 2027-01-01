-- Envio e abertura de arquivos por pessoa logada: documentos, anexos, áudios e fotos.
-- As regras de leitura passam a olhar só a linha de quem pergunta em zapp_history.admin_grants. Quem enxerga o quê não muda,
-- salvo as concessões encerradas abaixo.
-- A pasta "logos" recebe arquivo só do servidor: nenhuma tela grava nela (o logo da empresa vai para "company-logos").
-- Os logos que já estão lá continuam abrindo.

SET lock_timeout TO '5s';

-- O schema zapp_history nao esta em producao (lista de schemas medida em 31/12/2026: public, _dormant, auth,
-- storage, realtime, vault, pgsodium, storage...; nao ha zapp_history). Ele chegou a este repositorio num lote de
-- ensaio e e o que esta migration emenda. Criar os objetos e o mesmo que a base de ensaio tem, para a emenda nao
-- derrubar a aplicacao das migrations num banco novo: sem este bloco a primeira linha falha com 3F000 e as regras
-- de arquivo (public.fn_chave_pix_tem_papel, a pasta logos) nunca chegam ao banco.
CREATE SCHEMA IF NOT EXISTS zapp_history;
CREATE TABLE IF NOT EXISTS zapp_history.admin_grants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  note text,
  granted_by uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS admin_grants_user_id_uidx ON zapp_history.admin_grants (user_id);
ALTER TABLE zapp_history.admin_grants ENABLE ROW LEVEL SECURITY;
-- Em producao a tabela de concessoes tem privilegio para a pessoa logada (o lote 20260408* dava: so a regra ag_admin_read
-- limita a leitura). Quem cria a tabela na hora, como aqui, precisa dar o mesmo, senao a pessoa nao le nem a propria
-- concessao e a regra de midia perde o efeito.
GRANT USAGE ON SCHEMA zapp_history TO authenticated, service_role;
GRANT SELECT ON zapp_history.admin_grants TO authenticated;
GRANT ALL ON zapp_history.admin_grants TO service_role;
RESET lock_timeout;

-- A regra da propria tabela de concessoes, a que a base de ensaio tem (migration 20261216234000, que emenda a
-- 20260408200219). Fica aqui porque e ela que a emenda abaixo aperta e o desfazer devolve.
DROP POLICY IF EXISTS ag_admin_read ON zapp_history.admin_grants;
CREATE POLICY ag_admin_read ON zapp_history.admin_grants AS PERMISSIVE FOR SELECT TO public
  USING ((user_id = (SELECT auth.uid())) OR (EXISTS (SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = (SELECT auth.uid()))));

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
        OR EXISTS (SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = p_user_id)
      )
  );
$function$;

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

-- As duas pastas de midia de conversa nasceram no lote do zapp_history (20260408201156), que nunca foi aplicado em
-- producao: as regras de leitura delas nao existem la, e por isso quem e dono do contato nao abre o proprio audio.
-- Aqui elas passam a existir de verdade, com a emenda acima: concessao encerrada deixa de abrir a midia.
DROP POLICY IF EXISTS wm_authenticated_read ON storage.objects;
CREATE POLICY wm_authenticated_read ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'whatsapp-media'
    AND (SELECT auth.uid()) IS NOT NULL
    AND (
      (storage.foldername(name))[1] = 'contacts'
      AND zapp_history.user_can_access_contact(((storage.foldername(name))[2])::uuid, (SELECT auth.uid()))
    )
  );

DROP POLICY IF EXISTS am_authenticated_read ON storage.objects;
CREATE POLICY am_authenticated_read ON storage.objects
  FOR SELECT TO authenticated
  USING (
    bucket_id = 'audio-messages'
    AND (SELECT auth.uid()) IS NOT NULL
    AND (
      (storage.foldername(name))[1] = 'contacts'
      AND zapp_history.user_can_access_contact(((storage.foldername(name))[2])::uuid, (SELECT auth.uid()))
    )
  );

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



-- DOWN MIGRATION (manual) -- ver supabase/volta/20261231130000_regras_de_arquivo.volta.sql:
-- UPDATE zapp_history.admin_grants SET encerrada_em = NULL, encerrada_motivo = NULL WHERE encerrada_motivo LIKE '%(20261231130000)';
-- ALTER POLICY ag_admin_read ON zapp_history.admin_grants USING ((user_id = (SELECT auth.uid())) OR (EXISTS (
--   SELECT 1 FROM zapp_history.admin_grants g WHERE g.user_id = (SELECT auth.uid()))));
-- CREATE OR REPLACE FUNCTION zapp_history.user_can_access_contact(...) -- versao antiga, sem encerrada_em
-- (as duas colunas ficam: guardam quando e por que uma concessao foi encerrada)
-- CREATE POLICY logos_authenticated_insert ON storage.objects FOR INSERT TO authenticated
--   WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
-- CREATE POLICY logos_authenticated_update ON storage.objects FOR UPDATE TO authenticated
--   USING (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL) WITH CHECK (bucket_id = 'logos' AND (SELECT auth.uid()) IS NOT NULL);
-- DROP POLICY IF EXISTS wm_authenticated_read ON storage.objects;
-- DROP POLICY IF EXISTS am_authenticated_read ON storage.objects;
-- O schema zapp_history criado aqui NAO cai no desfazer: derrubar um schema apaga concessao de acesso que alguem ja
-- pode estar usando. Se precisar, e com o dono e depois de conferir quem entrou nele.
