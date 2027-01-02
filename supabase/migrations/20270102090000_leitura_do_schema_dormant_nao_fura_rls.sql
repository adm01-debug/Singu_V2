-- E259: a tela da Fila de Revisão em produção devolvia os 1.789 casos pendentes para
-- QUALQUER usuário logado (inclusive sem papel) e as empresas sem o recorte do papel.
-- Causa medida por leitura em produção (2027-01-01 23:5x), com request.jwt.claims de um
-- usuário sem papel:
--
--   1. public.revisao_fila_listar é SECURITY INVOKER e depende da policy
--      fila_revisao_leitura_por_papel (USING public.fn_pode_ver_reprovadas_ic()). A função
--      não tinha EXECUTE para authenticated, e a policy NÃO falha alto: a chamada que vem de
--      dentro da expressão de policy é tratada como falsa. Resultado medido: fila_revisao
--      devolvia 1789 linhas; a mesma função chamada no WHERE dava 42501 permission denied.
--      (fn_eh_inteligencia_comercial, fn_leads_cuida_da_fila e fn_usuario_app_id já tinham
--      EXECUTE para authenticated; só esta ficou de fora.)
--
--   2. O schema _dormant tem GRANT SELECT para anon e authenticated (20260321202851) e as 147
--      tabelas de lá só barram por policy USING (false). Toda tabela pública que esbarra em
--      nome duplicado em _dormant — companies, leads, user_roles, company_phones etc. — não
--      conseguia avaliar a própria policy: "permission denied for table" virava "condição
--      falsa", abrindo a leitura. Medido com o mesmo claim sem papel: 59.842 empresas,
--      20.202 leads, 88.236 telefones e 1.789 casos na fila.
--
-- Conserto: a função de papel passa a ser executável por quem a policy avalia, e o _dormant
-- sai do caminho de pesquisa das funções públicas (REVOKE USAGE/SELECT do schema). Nenhum
-- dado é alterado.

GRANT EXECUTE ON FUNCTION public.fn_pode_ver_reprovadas_ic() TO authenticated;

REVOKE USAGE ON SCHEMA _dormant FROM anon, authenticated;
REVOKE SELECT ON ALL TABLES IN SCHEMA _dormant FROM anon, authenticated;
ALTER DEFAULT PRIVILEGES IN SCHEMA _dormant REVOKE SELECT ON TABLES FROM anon;
ALTER DEFAULT PRIVILEGES IN SCHEMA _dormant REVOKE SELECT ON TABLES FROM authenticated;