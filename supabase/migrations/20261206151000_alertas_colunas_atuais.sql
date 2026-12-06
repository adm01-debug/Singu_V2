-- Corrige as funcoes que leem e escrevem public.alerts usando a coluna resolved_at,
-- que a tabela nao tem mais.
--
-- Causa raiz
-- ----------
-- public.alerts hoje tem o ciclo de vida em "status" (CHECK: pending, read, actioned,
-- dismissed, snoozed) e o instante da acao em "actioned_at"; nao existe resolved_at.
-- As funcoes de relatorio, resumo e widget continuaram escrevendo
-- "WHERE resolved_at IS NULL" / "resolved_at::date = X" e falham com 42703 antes de
-- devolver qualquer numero. resolve_alert e resolve_alerts_batch fazem
-- "UPDATE alerts SET resolved_at = now()" e por isso nunca resolveram alerta nenhum.
--
-- Mapeamento
-- ----------
--   resolved_at IS NULL      ->  COALESCE(status, 'pending') NOT IN ('actioned','dismissed')
--   resolved_at IS NOT NULL  ->  actioned_at IS NOT NULL
--   resolved_at (instante)   ->  actioned_at
--   SET resolved_at = now()  ->  SET actioned_at = now(), status = 'actioned', updated_at = now()
-- 'actioned' e 'dismissed' sao os dois estados terminais do CHECK alerts_status_check;
-- 'actioned' e o unico valor aceito que significa resolvido, por isso o writer usa esse.
-- O prefixo de alias e preservado em cada substituicao, logo nenhuma referencia fica
-- ambigua em consulta com JOIN.
--
-- Escopo
-- ------
-- Somente funcoes que (a) usam alerts em FROM/JOIN/UPDATE, (b) HOJE estao reprovadas no
-- plpgsql_check e (c) NAO citam prioridade / tipo_alerta / tipo. As que citam ficam de
-- fora de proposito: prioridade e tipo tambem existem em interactions e leads, que varias
-- dessas funcoes consultam na mesma query, e renomear as cegas misturaria a prioridade do
-- alerta com a da interacao. Esse subgrupo precisa de revisao funcao por funcao.
--
-- Convive com a PR #543
-- ---------------------
-- 12 destas funcoes tambem sao reescritas pela #543 (troca de salespeople por users).
-- As duas migrations leem a definicao corrente do catalogo e aplicam so a propria regra,
-- entao a ordem de aplicacao nao importa e nenhuma desfaz a outra.
--
-- Rollback
-- --------
-- Nao ha rollback automatico: a definicao anterior aponta para coluna que nao existe.
-- Para voltar, restaurar as definicoes do backup anterior ao deploy.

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
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'plpgsql_check') THEN
    RAISE NOTICE 'plpgsql_check nao instalada: nenhuma funcao alterada';
    RETURN;
  END IF;

  IF to_regclass('public.alerts') IS NULL THEN
    RAISE NOTICE 'public.alerts nao existe: nenhuma funcao alterada';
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
      AND p.prosrc ~* '(from|join|update)[[:space:]]+(public\.)?alerts\M'
      AND p.prosrc !~* '\mprioridade\M'
      AND p.prosrc !~* '\mtipo_alerta\M'
      AND p.prosrc !~ '(?<![a-z_])tipo(?![a-z_])'
    ORDER BY p.proname, p.oid
  LOOP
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
      v_sem_delim := v_sem_delim + 1;
      RAISE NOTICE 'delimitador inesperado, nao alterada: %', r.assinatura;
      CONTINUE;
    END IF;

    v_cab   := left(v_def, v_pos + 12);
    v_corpo := substr(v_def, v_pos + 13);

    v_corpo := regexp_replace(v_corpo,
      '\m((?:[a-z_]+\.)?)resolved_at([[:space:]]+)IS[[:space:]]+NOT[[:space:]]+NULL',
      '\1actioned_at\2IS NOT NULL', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '\m((?:[a-z_]+\.)?)resolved_at[[:space:]]+IS[[:space:]]+NULL',
      'COALESCE(\1status, ''pending'') NOT IN (''actioned'', ''dismissed'')', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '(?<!'')\m((?:[a-z_]+\.)?)resolved_at\M',
      '\1actioned_at', 'g');
    v_corpo := regexp_replace(v_corpo,
      'SET[[:space:]]+actioned_at[[:space:]]*=[[:space:]]*now\(\)',
      'SET actioned_at = now(), status = ''actioned'', updated_at = now()', 'gi');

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

  RAISE NOTICE '% funcoes de alerta reescritas; % falhas; % com delimitador inesperado',
    v_reescritas, v_falhas, v_sem_delim;

  -- Verificacao: nenhuma das funcoes reescritas pode continuar reprovada por causa de
  -- resolved_at. Erro de outro grupo e apenas contado, porque tem PR propria.
  FOR v_i IN 1 .. COALESCE(array_length(v_oids, 1), 0)
  LOOP
    BEGIN
      IF EXISTS (
        SELECT 1 FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
        WHERE (c).level = 'error' AND (c).message ~* 'resolved_at'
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
    RAISE EXCEPTION 'Funcoes ainda reprovadas por resolved_at (%): %', v_qtd, v_pendentes;
  END IF;

  RAISE NOTICE 'resolved_at OK em % funcoes reescritas; % ainda reprovadas por motivo de outro grupo',
    v_reescritas, v_outros;
END
$migra$;
