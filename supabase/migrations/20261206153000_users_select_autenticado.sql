-- Libera leitura de public.users para quem esta logado.
--
-- Causa raiz
-- ----------
-- public.users e a tabela canonica de vendedor/SDR (id integer, name text, is_vendedor,
-- is_sdr, ordem_rodizio, capacidade_max). O RLS dela so permite SELECT para admin
-- (policy admin_select: has_role(auth.uid(), 'admin')). Nao existe policy de leitura
-- para authenticated.
--
-- Como as views do projeto sao todas security_invoker = true, o RLS de users vale
-- dentro delas. Para um vendedor logado (nao-admin) hoje:
--   - vw_rodizio_carga_closers e vw_rodizio_carga_sdrs fazem FROM users -> 0 linhas,
--     logo a tela de Rodizio (src/hooks/useRodizioEquipe.ts) volta vazia;
--   - vw_carteira_vendedores faz JOIN users -> 0 linhas;
--   - vw_dashboard_vendedor_v2, vw_resumo_diario_vendedor e vw_risco_inativacao fazem
--     LEFT JOIN users, entao as linhas aparecem mas vendedor_nome volta NULL
--     (tela Carteira, src/hooks/useCarteira.ts).
-- O mesmo vale para as funcoes de relatorio de vendedor corrigidas na PR #543, que
-- passam a ler public.users.
--
-- O que muda
-- ----------
-- Uma policy de SELECT para o papel authenticated. Nenhum privilegio de escrita e
-- tocado: INSERT/DELETE continuam sem policy e UPDATE segue restrito a admin
-- (policy admin_update), que e o que a tela de rodizio usa para editar participacao.
--
-- Exposicao
-- ---------
-- public.users tem 26 linhas e guarda dados funcionais da equipe interna: nome, email,
-- cargo, departamento, flags de rodizio e a coluna bitrix_data (metadados do usuario no
-- Bitrix). Com esta policy, qualquer usuario logado passa a poder ler essas 26 linhas,
-- bitrix_data incluida. O nome do vendedor ja e visivel hoje em toda a aplicacao, porque
-- customers.vendedor_nome e as demais tabelas guardam o nome desnormalizado.
-- Se o dono quiser esconder bitrix_data, o caminho e grant por coluna
-- (REVOKE SELECT ON users FROM authenticated; GRANT SELECT (<colunas>) ...). Nao foi
-- feito aqui porque quebraria qualquer SELECT * futuro na tabela via PostgREST, e hoje
-- nada no app le bitrix_data (verificado por grep em src/ e supabase/functions/).
--
-- Rollback
-- --------
--   DROP POLICY IF EXISTS users_select_autenticado ON public.users;

DROP POLICY IF EXISTS users_select_autenticado ON public.users;

CREATE POLICY users_select_autenticado
  ON public.users
  FOR SELECT
  TO authenticated
  USING (true);

COMMENT ON POLICY users_select_autenticado ON public.users IS
  'Leitura da equipe interna para qualquer usuario logado. Necessaria para as views vw_rodizio_*, vw_carteira_vendedores, vw_dashboard_vendedor_v2 e para os relatorios de vendedor, que sao security_invoker e por isso herdam o RLS desta tabela. Escrita segue restrita a admin.';

-- Verificacao: a policy tem de existir, ser de SELECT, para authenticated, e a escrita
-- nao pode ter sido afrouxada.
DO $guarda$
DECLARE
  v_qual text;
  v_cmd text;
  v_roles text;
  v_escrita int;
BEGIN
  SELECT p.cmd, p.qual, p.roles::text
    INTO v_cmd, v_qual, v_roles
  FROM pg_policies p
  WHERE p.schemaname = 'public' AND p.tablename = 'users'
    AND p.policyname = 'users_select_autenticado';

  IF v_cmd IS NULL THEN
    RAISE EXCEPTION 'policy users_select_autenticado nao foi criada';
  END IF;

  IF v_cmd <> 'SELECT' THEN
    RAISE EXCEPTION 'policy users_select_autenticado deveria ser de SELECT, e e de %', v_cmd;
  END IF;

  IF v_roles NOT LIKE '%authenticated%' THEN
    RAISE EXCEPTION 'policy users_select_autenticado nao esta ligada ao papel authenticated: %', v_roles;
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
                 WHERE n.nspname = 'public' AND c.relname = 'users' AND c.relrowsecurity) THEN
    RAISE EXCEPTION 'RLS de public.users esta desabilitado';
  END IF;

  -- nenhuma policy de escrita para authenticated pode ser irrestrita.
  -- A unica existente e admin_update, que exige has_role(..., 'admin').
  SELECT count(*) INTO v_escrita
  FROM pg_policies p
  WHERE p.schemaname = 'public' AND p.tablename = 'users'
    AND p.cmd IN ('INSERT', 'UPDATE', 'DELETE', 'ALL')
    AND p.roles::text LIKE '%authenticated%'
    AND COALESCE(p.qual, 'true') = 'true'
    AND COALESCE(p.with_check, 'true') = 'true';

  IF v_escrita > 0 THEN
    RAISE EXCEPTION 'existe policy de escrita irrestrita em public.users para authenticated (%)', v_escrita;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public' AND p.tablename = 'users'
      AND p.policyname = 'admin_update' AND p.cmd = 'UPDATE'
      AND p.qual ~* 'has_role'
  ) THEN
    RAISE EXCEPTION 'admin_update deixou de exigir has_role em public.users';
  END IF;

  RAISE NOTICE 'public.users: leitura liberada para authenticated; escrita segue restrita';
END
$guarda$;
