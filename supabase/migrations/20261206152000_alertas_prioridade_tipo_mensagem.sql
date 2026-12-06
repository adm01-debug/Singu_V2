-- Corrige as 10 funcoes de LEITURA de public.alerts que ainda usam os nomes antigos
-- das colunas: prioridade, tipo, tipo_alerta, mensagem, titulo e resolved_at.
--
-- Causa raiz
-- ----------
-- public.alerts hoje tem priority, type, message, title, status e actioned_at.
-- Estas funcoes ficaram com os nomes em portugues e falham com 42703 antes de
-- devolver qualquer linha: analise de alertas, relatorio de alertas, agenda do dia,
-- acoes urgentes, notificacoes pendentes, lista de alertas pendentes, widget de
-- alertas, contadores por status, resumo executivo e health check do CRM.
--
-- Mapeamento
-- ----------
--   prioridade -> priority     (valores 'high'/'medium' conferem com alerts_priority_check)
--   tipo, tipo_alerta -> type
--   mensagem -> message
--   titulo -> title
--   resolved_at IS NULL     -> COALESCE(status, 'pending') NOT IN ('actioned','dismissed')
--   resolved_at IS NOT NULL -> actioned_at IS NOT NULL
--   resolved_at (instante)  -> actioned_at
--
-- Por que a troca e ancorada e nao global
-- ---------------------------------------
-- "prioridade" tambem existe DE VERDADE em interactions e leads, e varias destas
-- funcoes consultam essas tabelas na mesma query; e aparece dentro de texto em
-- portugues ('Mais de 10 alertas de alta prioridade pendentes') e como chave de
-- retorno jsonb ('prioridade', 'tipo', 'mensagem'). Por isso a substituicao so
-- acontece em duas formas inequivocas:
--   1. qualificada pelo alias de alerts: a.prioridade, a.tipo, a.mensagem, a.titulo;
--   2. precedida de palavra-chave SQL: AND / SELECT / GROUP BY / BY / CASE / COALESCE(.
-- Nenhuma das duas formas pode aparecer dentro de frase em portugues nem em chave
-- jsonb entre apostrofos. Verificado que em nenhuma das 10 funcoes o alias "a" esta
-- ligado a outra tabela.
--
-- Escopo
-- ------
-- Somente funcoes que (a) leem alerts em FROM/JOIN, (b) NAO fazem INSERT INTO alerts e
-- (c) HOJE estao reprovadas no plpgsql_check. Os writers (create_auto_alert,
-- generate_auto_alerts, generate_smart_alerts) ficam de fora: o INSERT deles alem dos
-- nomes antigos tambem omite user_id e title, que sao NOT NULL, e type tem CHECK com
-- lista fechada de valores. Precisam de correcao escrita a mao, em PR propria.
--
-- Convive com as PRs #543 e #544
-- ------------------------------
-- As tres migrations leem a definicao corrente do catalogo e aplicam so a propria
-- regra, entao a ordem de aplicacao nao importa e nenhuma desfaz a outra.
--
-- Rollback
-- --------
-- Nao ha rollback automatico: a definicao anterior aponta para colunas que nao existem.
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
      AND p.prosrc ~* '(from|join)[[:space:]]+(public\.)?alerts\M'
      AND p.prosrc !~* 'insert[[:space:]]+into[[:space:]]+(public\.)?alerts\M'
      AND (p.prosrc ~ '(?<![a-z_''])prioridade(?![a-z_''])'
        OR p.prosrc ~ '(?<![a-z_''])tipo_alerta(?![a-z_''])'
        OR p.prosrc ~ '(?<![a-z_''])tipo(?![a-z_''])')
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

    -- 1. referencias qualificadas pelo alias de alerts
    v_corpo := regexp_replace(v_corpo, '\ma\.tipo_alerta\M', 'a.type', 'g');
    v_corpo := regexp_replace(v_corpo, '\ma\.tipo\M', 'a.type', 'g');
    v_corpo := regexp_replace(v_corpo, '\ma\.prioridade\M', 'a.priority', 'g');
    v_corpo := regexp_replace(v_corpo, '\ma\.mensagem\M', 'a.message', 'g');
    v_corpo := regexp_replace(v_corpo, '\ma\.titulo\M', 'a.title', 'g');

    -- 2. referencias nuas precedidas de palavra-chave SQL
    v_corpo := regexp_replace(v_corpo,
      '((?:AND|SELECT|GROUP BY|BY|CASE|COALESCE\()[[:space:]]*)tipo_alerta(?![a-z_''])', '\1type', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '((?:AND|SELECT|GROUP BY|BY|CASE|COALESCE\()[[:space:]]*)tipo(?![a-z_''])', '\1type', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '((?:AND|SELECT|GROUP BY|BY|CASE|COALESCE\()[[:space:]]*)prioridade(?![a-z_''])', '\1priority', 'gi');

    -- 3. ciclo de vida do alerta
    v_corpo := regexp_replace(v_corpo,
      '\m((?:[a-z_]+\.)?)resolved_at([[:space:]]+)IS[[:space:]]+NOT[[:space:]]+NULL',
      '\1actioned_at\2IS NOT NULL', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '\m((?:[a-z_]+\.)?)resolved_at[[:space:]]+IS[[:space:]]+NULL',
      'COALESCE(\1status, ''pending'') NOT IN (''actioned'', ''dismissed'')', 'gi');
    v_corpo := regexp_replace(v_corpo,
      '(?<!'')\m((?:[a-z_]+\.)?)resolved_at\M', '\1actioned_at', 'g');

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

  RAISE NOTICE '% funcoes de leitura de alerta reescritas; % falhas; % com delimitador inesperado',
    v_reescritas, v_falhas, v_sem_delim;

  -- Verificacao: nenhuma das funcoes reescritas pode continuar reprovada por nome
  -- antigo de coluna de alerta. Erro de outro grupo e apenas contado.
  FOR v_i IN 1 .. COALESCE(array_length(v_oids, 1), 0)
  LOOP
    BEGIN
      IF EXISTS (
        SELECT 1 FROM plpgsql_check_function_tb(v_oids[v_i], fatal_errors => true) c
        WHERE (c).level = 'error'
          AND (c).message ~* 'prioridade|tipo_alerta|mensagem|titulo|resolved_at|"tipo"'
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
    RAISE EXCEPTION 'Funcoes ainda reprovadas por nome antigo de coluna de alerta (%): %', v_qtd, v_pendentes;
  END IF;

  RAISE NOTICE 'colunas de alerta OK em % funcoes reescritas; % ainda reprovadas por motivo de outro grupo',
    v_reescritas, v_outros;
END
$migra$;
