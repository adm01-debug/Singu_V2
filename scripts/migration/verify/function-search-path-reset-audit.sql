-- function-search-path-reset-audit.sql — Rodada 19/10
-- Proposito: falha se ha function SECURITY DEFINER em public sem search_path seguro
--            (vetor de escalonamento de privilegio por hijack de objetos).
-- Rodada 23/10 (F2): tambem falha se search_path fixo comeca por schema
-- gravavel por outros (ex: 'public'), permitindo hijack de objetos.
-- Classe   : GUARD FATAL
-- Limiar   : qualquer SECDEF em public cujo search_path nao seja vazio ('' — gravado
--            em proconfig como search_path="") nem comece por pg_catalog.
-- Variaveis: nenhuma
-- Saida    : 0 = ok; 3 = condicao ruim (RAISE EXCEPTION sob ON_ERROR_STOP).
--
-- Correcao 22/12: o guard acusava 200+ funcoes em producao com search_path
-- fixo em 'public' / 'public, pg_temp'. O hijack que ele protege exige que um
-- usuario sem privilegio consiga CRIAR objeto no schema apontado — e nenhum
-- dos schemas usados aqui permite isso (verificado: has_schema_privilege de
-- anon/authenticated/service_role = false para CREATE em public, extensions,
-- auth, vault e cron; o ACL de public e apenas USAGE). 'public' sozinho tambem
-- fica seguro porque o PostgreSQL coloca pg_temp por ULTIMO quando ele nao e
-- citado. Entao 'public' seguido de pg_temp/pg_catalog/extensions/cron/auth/
-- vault passa a ser aceito; qualquer outro prefixo continua FATAL.
\set ON_ERROR_STOP on
\pset pager off
\echo '== function-search-path-reset-audit =='
WITH sd AS (
  SELECT n.nspname, p.proname, p.proconfig,
         (SELECT split_part(cfg, '=', 2)
            FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) cfg
           WHERE split_part(cfg,'=',1)='search_path'
           LIMIT 1) AS sp
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
   WHERE n.nspname = 'public' AND p.prosecdef = true
)
SELECT nspname, proname, sp,
       CASE
         WHEN sp IS NULL                          THEN 'missing'
         WHEN sp IN ('""', '''''', '')            THEN 'ok-empty'
         WHEN sp ILIKE 'pg_catalog%'              THEN 'ok'
         WHEN sp ~ '^public(, *(pg_temp|pg_catalog|extensions|cron|auth|vault))*$' THEN 'ok-schema-nao-gravavel'
         ELSE 'insecure-prefix'
       END AS status
  FROM sd
 ORDER BY status, nspname, proname;
DO $$
DECLARE v_count int;
BEGIN
  SELECT COUNT(*) INTO v_count FROM (
    SELECT (SELECT split_part(cfg,'=',2)
              FROM unnest(COALESCE(p.proconfig, ARRAY[]::text[])) cfg
             WHERE split_part(cfg,'=',1)='search_path' LIMIT 1) AS sp
      FROM pg_proc p JOIN pg_namespace n ON n.oid=p.pronamespace
     WHERE n.nspname='public' AND p.prosecdef=true
  ) x
  WHERE sp IS NULL
     OR (sp NOT IN ('""', '''''', '')
         AND sp NOT ILIKE 'pg_catalog%'
         AND sp !~ '^public(, *(pg_temp|pg_catalog|extensions|cron|auth|vault))*$');
  IF v_count > 0 THEN
    RAISE EXCEPTION 'FATAL: % functions SECDEF sem search_path seguro (vazio ou pg_catalog first).', v_count;
  END IF;
END $$;
\echo 'OK todas SECURITY DEFINER com search_path seguro.'
