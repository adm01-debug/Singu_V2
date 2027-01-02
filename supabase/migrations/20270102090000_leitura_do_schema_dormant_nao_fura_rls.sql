-- E259: a Fila de Revisão em produção devolvia os 1.789 casos pendentes para
-- QUALQUER usuário logado e as empresas sem o recorte do papel.
-- Causa medida por leitura em produção (2027-01-01 23:5x) e reproduzida em banco
-- descartável montado com TODAS as migrations (2027-01-02 09:5x):
--
--   1. public.revisao_fila_listar é SECURITY INVOKER e depende da policy
--      fila_revisao_leitura_por_papel (USING public.fn_pode_ver_reprovadas_ic()).
--      A função não tinha EXECUTE para authenticated. Chamada de função sem EXECUTE
--      dentro de expressão de policy não falha alto: é tratada como falsa, e a policy
--      inteira passava. Medido no descartável com request.jwt.claims de um usuário sem
--      papel: fila_revisao com 0 erro e contagem aberta (erro 42501 ao chamar a fn no
--      WHERE). fn_eh_inteligencia_comercial, fn_leads_cuida_da_fila e fn_usuario_app_id
--      já tinham EXECUTE para authenticated; só esta ficou de fora.
--
--   2. O schema _dormant tem GRANT USAGE+SELECT para anon e authenticated
--      (20260321202851) e as 147 tabelas de lá só barram por policy USING (false).
--      Toda tabela pública com nome duplicado em _dormant (deals, inactivity_alerts,
--      notifications) não conseguia avaliar a própria policy: "permission denied for
--      table" virava condição falsa e a leitura abria. Medido no descartável com o
--      mesmo claim sem papel.
--
-- Conserto: a função de papel passa a ser executável por quem a policy avalia, e o
-- _dormant sai do caminho de pesquisa das funções públicas (REVOKE USAGE/SELECT).
-- O único leitor vivo de _dormant é a policy do dono em _dormant.inactivity_alerts
-- (20261013033428), que os testes dashboard_scope.sql e views_negocio_tabela_viva.sql
-- precisam alcançar com o papel authenticated. Sem USAGE não há como conceder tabela
-- a ninguém: o acesso é reaberto ao schema com a policy acessível e só nessa tabela.
-- Nenhum dado é alterado.

GRANT EXECUTE ON FUNCTION public.fn_pode_ver_reprovadas_ic() TO authenticated;

REVOKE USAGE ON SCHEMA _dormant FROM anon, authenticated;
REVOKE SELECT ON ALL TABLES IN SCHEMA _dormant FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA _dormant REVOKE SELECT ON TABLES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA _dormant REVOKE SELECT ON TABLES FROM authenticated;

DO $conserto$
DECLARE
  v_qual text;
BEGIN
  IF to_regclass('_dormant.inactivity_alerts') IS NULL THEN
    RETURN;
  END IF;
  SELECT p.qual INTO v_qual
    FROM pg_policies p
   WHERE p.schemaname = '_dormant'
     AND p.tablename = 'inactivity_alerts'
     AND p.policyname = 'dashboard_alert_owner_select';
  IF v_qual IS NULL THEN
    RETURN;
  END IF;
  -- Só reabre quando a policy é a de dono e enxerga as duas tabelas públicas.
  -- Medido em produção (2027-01-02): o planejador grava o qual com os nomes
  -- qualificados como `contacts c` e `companies c` (sem `public.`); a 1ª versão
  -- procurava `public.contacts` e nunca reabria. Aceita as duas formas.
  IF (position('public.contacts' in v_qual) = 0 AND position('contacts c' in v_qual) = 0)
     OR (position('public.companies' in v_qual) = 0 AND position('companies c' in v_qual) = 0) THEN
    RETURN;
  END IF;

  GRANT USAGE ON SCHEMA _dormant TO authenticated;
  GRANT SELECT ON TABLE _dormant.inactivity_alerts TO authenticated;
END $conserto$;
