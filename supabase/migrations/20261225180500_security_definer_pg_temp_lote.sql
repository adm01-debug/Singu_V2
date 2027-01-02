-- 130 das 208 funcoes SECURITY DEFINER de public estavam sem pg_temp no search_path.
--
-- Sem pg_temp na lista, o PostgreSQL procura objetos temporarios da sessao ANTES do schema
-- public. Um chamador autenticado cria `pg_temp.<tabela>` e a funcao, executada com privilegio
-- do dono, le a tabela dele — sequestro de nome. As funcoes afetadas incluem os helpers de RLS
-- da carteira (fn_carteira_minhas_empresas, fn_pode_ver_reprovadas_ic, fn_empresa_reprovada_ic),
-- chave_pix_*, eventos_* e exec_sql.
--
-- O teste tests/rls/security_definer_hardening.sql so exigia que existisse um search_path, nao
-- que pg_temp estivesse nele — por isso a invariante passava.
--
-- Esta migration anexa pg_temp preservando a lista ja configurada de cada funcao (nao troca
-- 'public, pg_catalog' por 'public' e nao mexe em quem ja tinha pg_temp). Idempotente: funcao
-- que ja tem pg_temp fica de fora. Medido em producao apos aplicar: 208/208 com pg_temp.
DO $mig$
DECLARE
  r record;
  sp text;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname, p.proconfig,
           (SELECT c FROM unnest(p.proconfig) c WHERE c ILIKE 'search_path=%') AS cfg
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prosecdef
      AND p.prokind = 'f'
      AND (p.proconfig IS NULL
           OR NOT EXISTS (SELECT 1 FROM unnest(p.proconfig) c WHERE c ILIKE '%pg_temp%'))
  LOOP
    IF r.cfg IS NULL THEN
      sp := 'public';
    ELSE
      sp := btrim(split_part(r.cfg, '=', 2), '"');
      IF sp = '' THEN
        sp := 'public';
      END IF;
    END IF;

    EXECUTE format('ALTER FUNCTION %I.%I(%s) SET search_path TO %s, pg_temp',
                   'public', r.proname, pg_get_function_identity_arguments(r.oid), sp);
  END LOOP;
END $mig$;
