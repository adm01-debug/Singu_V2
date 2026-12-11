-- Torna `user_contacts_link` utilizavel: hoje a tabela existe e nao serve para nada.
--
-- ESTADO: escrita na branch, NAO APLICADA em producao. Decisao do dono (RLS em producao muda
-- quem ve o que: e decisao de seguranca, nao ajuste de coluna).
--
-- Medido em pg_policies e information_schema em 2026-12-09, com a tabela em 0 linhas:
--
-- 1) Compartilhar nao daria acesso a ninguem. Nenhuma das 12 policies de `contacts` consulta
--    `user_contacts_link`. O acesso e `user_id = auth.uid()` (mais um SELECT amplo para quem
--    tem o papel `manager`). Inserir o vinculo criaria a linha e o colega continuaria sem ver
--    o contato -- um botao que "funciona" e nao faz nada.
--
-- 2) Nem seria possivel inserir o vinculo. A unica policy para `authenticated` e
--    `user_contacts_link_owner_access`: ALL com USING **e WITH CHECK** = `user_id = auth.uid()`.
--    Ou seja, so da para criar vinculo em que o proprio autor e o destinatario. Compartilhar
--    com outra pessoa e recusado com 42501. Nao existe policy de admin, e policies permissivas
--    so somam -- nao ha caminho alternativo.
--
-- 3) E o dono do contato nao conseguiria nem ver com quem compartilhou: a mesma policy filtra
--    por `user_id`, nao por `shared_by`.
--
-- As tres policies abaixo resolvem os tres pontos, e nada mais:
--
--   a. `contacts_compartilhado_select`  -- quem recebeu o vinculo passa a VER o contato.
--   b. `contacts_compartilhado_update`  -- e a EDITAR, somente com permission 'edit' ou 'admin'.
--   c. `user_contacts_link_dono_gerencia` -- o dono do contato pode criar, ver e apagar os
--      vinculos daquele contato, sempre com `shared_by = auth.uid()`.
--
-- O que NAO muda, de proposito:
--
--   * `contacts_reprovada_ic_restrita` e **RESTRICTIVE** (conferido em pg_policies.permissive),
--     portanto continua valendo em E com as novas policies: contato de empresa reprovada no IC
--     segue escondido de quem nao pode ver reprovadas, mesmo compartilhado. Compartilhamento
--     nao e furo na regra de IC.
--   * nenhum DELETE de contato para quem recebeu: apagar segue so com o dono.
--   * nenhum INSERT de contato em nome de outro.
--   * `permission = 'admin'` aqui e so o rotulo do CHECK da tabela
--     (`user_contacts_link_permission_check` aceita view | edit | admin); nao concede papel
--     nenhum no sistema, so leitura e escrita naquele contato.
--
-- Sem recursao: a policy de `user_contacts_link` nao referencia `contacts`, e a subconsulta das
-- novas policies de `contacts` procura exatamente a linha `user_id = auth.uid()`, que a policy
-- da propria tabela libera.
--
-- Idempotente: cada policy e criada depois de DROP POLICY IF EXISTS.
--
-- Rollback: DROP POLICY nas tres, pelos mesmos nomes.

-- a) quem recebeu o vinculo passa a ver o contato
DROP POLICY IF EXISTS contacts_compartilhado_select ON public.contacts;
CREATE POLICY contacts_compartilhado_select
  ON public.contacts
  FOR SELECT
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.user_contacts_link ucl
      WHERE ucl.contact_id = contacts.id
        AND ucl.user_id = (SELECT auth.uid())
    )
  );

-- b) e a editar, somente com permissao de edicao
DROP POLICY IF EXISTS contacts_compartilhado_update ON public.contacts;
CREATE POLICY contacts_compartilhado_update
  ON public.contacts
  FOR UPDATE
  TO authenticated
  USING (
    EXISTS (
      SELECT 1
      FROM public.user_contacts_link ucl
      WHERE ucl.contact_id = contacts.id
        AND ucl.user_id = (SELECT auth.uid())
        AND ucl.permission IN ('edit', 'admin')
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1
      FROM public.user_contacts_link ucl
      WHERE ucl.contact_id = contacts.id
        AND ucl.user_id = (SELECT auth.uid())
        AND ucl.permission IN ('edit', 'admin')
    )
  );

-- c) o dono do contato gerencia os vinculos dele
DROP POLICY IF EXISTS user_contacts_link_dono_gerencia ON public.user_contacts_link;
CREATE POLICY user_contacts_link_dono_gerencia
  ON public.user_contacts_link
  FOR ALL
  TO authenticated
  USING (
    shared_by = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.contacts c
      WHERE c.id = user_contacts_link.contact_id
        AND c.user_id = (SELECT auth.uid())
    )
  )
  WITH CHECK (
    shared_by = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.contacts c
      WHERE c.id = user_contacts_link.contact_id
        AND c.user_id = (SELECT auth.uid())
    )
  );

COMMENT ON TABLE public.user_contacts_link IS
  'Compartilhamento de contato entre usuarios, com permissao view/edit/admin. As policies de 20261209170000 sao o que faz o vinculo valer: sem elas a linha existe e nao da acesso a nada.';

-- d) a lista de colegas, estreita de proposito
--
-- Para compartilhar, o dono precisa escolher uma pessoa -- e hoje `profiles` so deixa o usuario
-- ver o PROPRIO registro (`auth.uid() = id`); apenas `admin` ve todos. Abrir uma policy de
-- SELECT em `profiles` para `authenticated` exporia todas as colunas que o GRANT permite,
-- inclusive `email`: RLS e por linha, nao por coluna. Entao a lista vem por funcao, que devolve
-- APENAS id e nome, de quem esta ativo, e nunca o proprio usuario.
--
-- SECURITY DEFINER com `search_path` fixo e sem argumento: nao ha o que injetar, e o retorno nao
-- depende de quem chama alem de excluir a si mesmo.
CREATE OR REPLACE FUNCTION public.fn_listar_colegas()
RETURNS TABLE(id uuid, nome text)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_catalog
AS $$
  SELECT p.id, COALESCE(p.full_name, 'Sem nome') AS nome
  FROM profiles p
  WHERE COALESCE(p.is_active, true) = true
    AND p.id <> (SELECT auth.uid())
  ORDER BY 2;
$$;

COMMENT ON FUNCTION public.fn_listar_colegas() IS
  'Lista id e nome dos usuarios ativos, menos o proprio, para escolher com quem compartilhar um contato. Devolve so essas duas colunas de proposito: abrir SELECT em profiles exporia email, porque RLS e por linha e nao por coluna.';

REVOKE ALL ON FUNCTION public.fn_listar_colegas() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.fn_listar_colegas() TO authenticated;
