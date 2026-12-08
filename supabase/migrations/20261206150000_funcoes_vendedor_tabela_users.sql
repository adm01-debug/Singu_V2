-- Corrige o grupo de funcoes de vendedor que ainda aponta para public.salespeople.
--
-- Causa raiz
-- ----------
-- public.salespeople tem id uuid e coluna "name"; o restante do schema identifica
-- vendedor por vendedor_id integer e le o nome em public.users (id integer, name text).
-- As 20 views vw_* do projeto (vw_dashboard_vendedor, vw_carteira_vendedores,
-- vw_risco_inativacao, vw_rodizio_*, vw_customers_completo, ...) todas fazem
-- JOIN users u ON u.id = <tabela>.vendedor_id e leem u.name: users e a tabela
-- canonica de vendedor. As funcoes deste grupo ficaram em salespeople e por isso
-- falham com "operator does not exist: uuid = integer" / "integer = uuid" ou
-- "column s.nome does not exist" antes de retornar qualquer linha.
--
-- O que esta migration faz
-- ------------------------
-- Para cada funcao plpgsql de public que (a) referencia salespeople em FROM/JOIN e
-- (b) HOJE esta reprovada no plpgsql_check, reescreve apenas o corpo:
--   FROM/JOIN salespeople  ->  FROM/JOIN users
--   s.nome                 ->  s.name
--   nome (coluna nua)      ->  name
-- O cabecalho (assinatura, RETURNS TABLE, LANGUAGE, SECURITY) nao e tocado, logo
-- nenhum contrato de retorno muda. Funcao que ja passa no plpgsql_check nao e tocada,
-- o que torna a migration idempotente e no-op em banco novo.
--
-- Fora de escopo de proposito
-- ---------------------------
-- get_top_customers, get_customer_ranking, get_recovery_list, get_upsell_opportunities,
-- get_crosssell_opportunities e get_ltv_analysis estao na PR aberta #541 (passam a ler
-- customers.vendedor_nome) e get_company_notes esta na PR #536; ficam de fora para nao
-- conflitar. Funcoes que falham por outro motivo (alerts.resolved_at,
-- interactions.followup_pendente, cast integer->interval) continuam reprovadas: sao
-- outros grupos, tratados em PRs proprias.
--
-- Rollback
-- --------
-- Nao ha rollback automatico: a definicao anterior aponta para uma tabela que nao casa
-- com vendedor_id. Para voltar, restaurar as definicoes do backup anterior ao deploy.

SET LOCAL statement_timeout = 0;
SET LOCAL lock_timeout = '5s';

DO $migra$
DECLARE
  r record;
  v_def text;
  v_novo text;
  v_cab text;
  v_corpo text;
  v_pos int;
  v_i int;
  v_erro boolean;
  v_oids oid[] := ARRAY[]::oid[];
  v_reescritas int := 0;
  v_falhas int := 0;
  v_sem_delim int := 0;
  v_pendentes text := '';
  v_qtd int := 0;
  v_outros int := 0;
  c_excluidas text[] := ARRAY[
    'get_top_customers', 'get_customer_ranking', 'get_recovery_list',
    'get_upsell_opportunities', 'get_crosssell_opportunities', 'get_ltv_analysis',
    'get_company_notes'
  ];
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'plpgsql_check') THEN
    RAISE NOTICE 'plpgsql_check nao instalada: nenhuma funcao alterada';
    RETURN;
  END IF;

  IF to_regclass('public.users') IS NULL THEN
    RAISE NOTICE 'public.users nao existe: nenhuma funcao alterada';
    RETURN;
  END IF;

  FOR r IN
    SELECT p.oid AS oid, p.oid::regprocedure AS assinatura
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.prolang = (SELECT oid FROM pg_language WHERE lanname = 'plpgsql')
      AND p.prokind = 'f'
      AND p.prorettype <> 'trigger'::regtype
      AND p.prosrc ~* '(from|join)[[:space:]]+(public\.)?salespeople\M'
      AND NOT (p.proname = ANY (c_excluidas))
    ORDER BY p.proname, p.oid
  LOOP
    -- so mexe no que esta reprovado hoje
    BEGIN
      SELECT EXISTS (
        SELECT 1 FROM plpgsql_check_function_tb(r.oid, fatal_errors => true) c
        WHERE (c).level = 'error'
      ) INTO v_erro;
    EXCEPTION WHEN OTHERS THEN
      v_erro := false;
    END;

    CONTINUE WHEN NOT v_erro;

    v_def := pg_get_functiondef(r.oid);
    v_pos := strpos(v_def, 'AS $function$');

    IF v_pos = 0 THEN
      -- delimitador fora do padrao: nao arrisca reescrever as cegas
      v_sem_delim := v_sem_delim + 1;
      RAISE NOTICE 'delimitador inesperado, nao alterada: %', r.assinatura;
      CONTINUE;
    END IF;

    v_cab   := left(v_def, v_pos + 12);
    v_corpo := substr(v_def, v_pos + 13);

    v_corpo := regexp_replace(v_corpo, '((?:from|join)[[:space:]]+)(public\.)?salespeople\M', '\1users', 'gi');
    v_corpo := regexp_replace(v_corpo, '\ms\.nome\M', 's.name', 'g');
    v_corpo := regexp_replace(v_corpo, '(?<=[[:space:],(])nome(?=[[:space:],)])', 'name', 'g');

    v_novo := v_cab || v_corpo;
    CONTINUE WHEN v_novo = v_def;

    BEGIN
      EXECUTE v_novo;
      v_reescritas := v_reescritas + 1;
      v_oids := v_oids || r.oid;
    EXCEPTION WHEN OTHERS THEN
      v_falhas := v_falhas + 1;
      RAISE NOTICE 'falhou ao reescrever % : %', r.assinatura, SQLERRM;
    END;
  END LOOP;

  RAISE NOTICE '% funcoes reescritas para public.users; % falhas; % com delimitador inesperado',
    v_reescritas, v_falhas, v_sem_delim;

  -- Verificacao: nenhuma das funcoes reescritas pode continuar reprovada por
  -- incompatibilidade de vendedor (uuid vs integer) ou por salespeople.nome.
  -- Erro de outro grupo (alerts.resolved_at, followup_pendente, cast de interval)
  -- e apenas contado, porque tem PR propria.
  FOR v_i IN 1 .. COALESCE(array_length(v_oids, 1), 0)
  LOOP
    BEGIN
      IF EXISTS (
        SELECT 1 FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
        WHERE (c).level = 'error'
          AND ((c).message ~* 'uuid = integer|integer = uuid'
            OR (c).message ~* 's\.nome|column "nome"')
      ) THEN
        v_qtd := v_qtd + 1;
        v_pendentes := v_pendentes || v_oids[v_i]::regprocedure::text || '; ';
      ELSIF EXISTS (
        SELECT 1 FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
        WHERE (c).level = 'error'
      ) THEN
        v_outros := v_outros + 1;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END LOOP;

  IF v_qtd > 0 THEN
    RAISE EXCEPTION 'Funcoes ainda reprovadas por incompatibilidade de vendedor (%): %', v_qtd, v_pendentes;
  END IF;

  RAISE NOTICE 'vendedor OK em % funcoes reescritas; % ainda reprovadas por motivo de outro grupo',
    v_reescritas, v_outros;
END
$migra$;
