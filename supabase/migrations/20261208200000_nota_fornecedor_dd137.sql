-- UP MIGRATION
-- Descricao: DD-137 (decisao do dono, 08/12/2026) — nota unica do fornecedor, de 0 a 100.
--
-- Pesos (em config_regras_negocio, o UNICO lugar dos valores):
--   pontualidade 30 (PESO_SCORE_PRAZO) · qualidade na triagem 25 (PESO_SCORE_QUALIDADE) ·
--   preco 20 (PESO_SCORE_PRECO) · rapidez de resposta 15 (PESO_SCORE_RAPIDEZ) ·
--   flexibilidade 10 (PESO_SCORE_FLEXIBILIDADE).
--   PESO_SCORE_ENTREGA passa a 0: "entrega" sai da nota (pontualidade = nota_prazo).
-- Nota abaixo de FORNECEDOR_NOTA_BLOQUEIO_ABAIXO (50): fornecedor bloqueado para novas compras.
--   Nao existe campo de bloqueio em suppliers (homologado e a homologacao humana, outra regra):
--   esta migration so guarda o limite; quem decide a compra (Supply/Gifts) le o limite daqui.
-- Faixas: as 5 de supplier_qualification_config (Excelente > 80, Bom > 60, Regular > 40,
--   Insuficiente > 20, Critico 0-20) — nao muda.
-- Componente sem medida = fornecedor SEM NOTA (score_geral NULL), nunca zero.
--   Atencao: avaliacoes antigas nao tem rapidez/flexibilidade; fornecedores so ganham nota quando
--   as duas forem medidas. Esta migration NAO recalcula ninguem; fn_supplier_bulk_recalc
--   apos aplicar zera (NULL) a nota de quem ainda nao tem os 5 componentes.
-- Nao mexe em CARRIER_PESO_* (nota da transportadora e outra regra).
--
-- Idempotente: ADD COLUMN IF NOT EXISTS, upsert por chave, CREATE OR REPLACE.
-- Nao cria tabela nem policy: as colunas herdam a RLS de supplier_evaluations.
--
-- ROLLBACK (manual, so se precisar voltar):
--   UPDATE public.config_regras_negocio SET valor = v.valor FROM (VALUES
--     ('PESO_SCORE_PRECO','25'),('PESO_SCORE_PRAZO','25'),('PESO_SCORE_QUALIDADE','30'),
--     ('PESO_SCORE_ENTREGA','20')) AS v(chave, valor) WHERE config_regras_negocio.chave = v.chave;
--   DELETE FROM public.config_regras_negocio WHERE chave IN
--     ('PESO_SCORE_RAPIDEZ','PESO_SCORE_FLEXIBILIDADE','FORNECEDOR_NOTA_BLOQUEIO_ABAIXO');
--   ALTER TABLE public.supplier_evaluations DROP COLUMN IF EXISTS nota_rapidez_resposta,
--     DROP COLUMN IF EXISTS nota_flexibilidade;
--   e recriar fn_recalcular_supplier_score com 20260330181213_improve_fn_recalcular_supplier_score_coalesce.sql.

-- ── Componentes novos (0-100, sem medida = NULL) ──────────────────────────────
-- O gate de RLS (tests/rls/run.sh) aplica as migrations pendentes contra o banco de
-- produção, dentro de uma transação com lock_timeout de 5s. O ALTER abaixo pede lock
-- ACCESS EXCLUSIVE em supplier_evaluations; views e relatórios que a leem seguram lock
-- compartilhado enquanto rodam, a fila atrás deles estoura os 5s e a migration morre
-- (PR #838, 15/12/2026). A tabela tem 0 linhas, então o lock é instantâneo quando
-- obtido — o problema é só a espera.
--
-- Aqui o lock é pedido ANTES do ALTER, com lock_timeout curto dentro de subtransação:
-- se não sair na hora, desiste na hora (sem entrar na fila, que é o que trava os
-- leitores atrás dela) e tenta de novo. O SET LOCAL fica em bloco BEGIN simples, sem
-- exceção, porque depois de um erro o SET LOCAL é descartado em silêncio e o ALTER
-- voltaria a esperar 5s. Só quando o lock é conseguido o timeout volta ao da sessão.
--
-- A janela de espera era 6 x ~1,5s (12s no total) e não bastava: com o gate de RLS
-- serializado por advisory lock, quem segura supplier_evaluations não é outro run de
-- CI, é o tráfego de produção (views e relatórios que leem a tabela em ACCESS SHARE,
-- continuamente). Em 15/12/2026 oito PRs de banco ficaram vermelhas em build-and-test
-- com "DD-137: supplier_evaluations ocupada (lock) apos 6 tentativas" — sem nada de
-- errado no codigo delas. A tabela tem 0 linhas: o lock e instantaneo quando sai, o
-- problema e so achar a janela. 20 tentativas de 2s com 1s de intervalo (~59s no pior
-- caso) cabem no statement_timeout de 180s da matriz e continuam desistindo rapido por
-- tentativa, sem montar fila atras dos leitores.
DO $migration$
DECLARE
  v_tentativa integer := 0;
  v_longe boolean := false;
BEGIN
  WHILE v_tentativa < 20 AND NOT v_longe LOOP
    v_tentativa := v_tentativa + 1;
    BEGIN
      -- 2s de espera por tentativa: menos tempo parado na fila de lock, mais
      -- tentativas, total ainda dentro do statement_timeout da matriz (180s).
      EXECUTE 'SET LOCAL lock_timeout = ''2000ms''';
      LOCK TABLE public.supplier_evaluations IN ACCESS EXCLUSIVE MODE;
    EXCEPTION WHEN lock_not_available OR object_in_use THEN
      PERFORM pg_sleep(1);
      CONTINUE;
    END;
    v_longe := true;
    EXECUTE 'SET LOCAL lock_timeout = 0';
  END LOOP;

  IF NOT v_longe THEN
    RAISE EXCEPTION 'DD-137: supplier_evaluations ocupada (lock) apos % tentativas; nada foi alterado e a migration e idempotente', v_tentativa;
  END IF;

  ALTER TABLE public.supplier_evaluations
    ADD COLUMN IF NOT EXISTS nota_rapidez_resposta numeric(5,2)
      CONSTRAINT supplier_evaluations_nota_rapidez_resposta_check CHECK (nota_rapidez_resposta BETWEEN 0 AND 100),
    ADD COLUMN IF NOT EXISTS nota_flexibilidade numeric(5,2)
      CONSTRAINT supplier_evaluations_nota_flexibilidade_check CHECK (nota_flexibilidade BETWEEN 0 AND 100);
END
$migration$;

COMMENT ON COLUMN public.supplier_evaluations.nota_rapidez_resposta IS 'DD-137: rapidez de resposta do fornecedor, 0-100. NULL = nao medida.';
COMMENT ON COLUMN public.supplier_evaluations.nota_flexibilidade IS 'DD-137: flexibilidade do fornecedor, 0-100. NULL = nao medida.';

-- ── Pesos e limite de bloqueio (DD-137, decisao do dono, 08/12/2026) ──────────
INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
  ('PESO_SCORE_PRAZO',        '30', 'DD-137: peso da pontualidade (nota_prazo) na nota do fornecedor (%)'),
  ('PESO_SCORE_QUALIDADE',    '25', 'DD-137: peso da qualidade na triagem na nota do fornecedor (%)'),
  ('PESO_SCORE_PRECO',        '20', 'DD-137: peso do preco na nota do fornecedor (%)'),
  ('PESO_SCORE_RAPIDEZ',      '15', 'DD-137: peso da rapidez de resposta na nota do fornecedor (%)'),
  ('PESO_SCORE_FLEXIBILIDADE','10', 'DD-137: peso da flexibilidade na nota do fornecedor (%)'),
  ('PESO_SCORE_ENTREGA',       '0', 'DD-137: entrega saiu da nota do fornecedor (peso 0; pontualidade usa nota_prazo)'),
  ('FORNECEDOR_NOTA_BLOQUEIO_ABAIXO', '50', 'DD-137: nota do fornecedor abaixo deste valor bloqueia novas compras')
ON CONFLICT (chave) DO UPDATE
  SET valor = EXCLUDED.valor, descricao = EXCLUDED.descricao, updated_at = now();

-- ── Motor da nota ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.fn_recalcular_supplier_score(p_supplier_id uuid)
RETURNS void
LANGUAGE plpgsql
SET search_path = public
AS $function$
DECLARE
  v_peso_pontualidade NUMERIC;
  v_peso_qualidade NUMERIC;
  v_peso_preco NUMERIC;
  v_peso_rapidez NUMERIC;
  v_peso_flexibilidade NUMERIC;
  v_soma_pesos NUMERIC;
  v_avg_pontualidade NUMERIC;
  v_avg_qualidade NUMERIC;
  v_avg_preco NUMERIC;
  v_avg_rapidez NUMERIC;
  v_avg_flexibilidade NUMERIC;
  v_avg_entrega NUMERIC;
  v_score_geral NUMERIC;
  v_total INTEGER;
  v_ultima DATE;
  v_prev_score NUMERIC;
  v_prev_segment TEXT;
  v_new_segment TEXT;
  v_new_classificacao TEXT;
  v_trend TEXT;
BEGIN
  -- Os valores vivem em config_regras_negocio; o COALESCE so protege contra chave apagada
  -- (mesmos valores do DD-137).
  SELECT COALESCE((SELECT valor::numeric FROM config_regras_negocio WHERE chave = 'PESO_SCORE_PRAZO'), 30) INTO v_peso_pontualidade;
  SELECT COALESCE((SELECT valor::numeric FROM config_regras_negocio WHERE chave = 'PESO_SCORE_QUALIDADE'), 25) INTO v_peso_qualidade;
  SELECT COALESCE((SELECT valor::numeric FROM config_regras_negocio WHERE chave = 'PESO_SCORE_PRECO'), 20) INTO v_peso_preco;
  SELECT COALESCE((SELECT valor::numeric FROM config_regras_negocio WHERE chave = 'PESO_SCORE_RAPIDEZ'), 15) INTO v_peso_rapidez;
  SELECT COALESCE((SELECT valor::numeric FROM config_regras_negocio WHERE chave = 'PESO_SCORE_FLEXIBILIDADE'), 10) INTO v_peso_flexibilidade;

  v_soma_pesos := v_peso_pontualidade + v_peso_qualidade + v_peso_preco + v_peso_rapidez + v_peso_flexibilidade;
  IF v_soma_pesos = 0 THEN v_soma_pesos := 100; END IF;

  -- Notas 1-5 viram 0-100 (x20); rapidez e flexibilidade ja sao 0-100.
  -- AVG ignora NULL: sem nenhuma medida o componente fica NULL (nunca vira zero).
  SELECT
    AVG(nota_prazo) * 20,
    AVG(nota_qualidade) * 20,
    AVG(nota_preco) * 20,
    AVG(nota_rapidez_resposta),
    AVG(nota_flexibilidade),
    AVG(nota_entrega) * 20,
    COUNT(*),
    MAX(data_avaliacao)
  INTO v_avg_pontualidade, v_avg_qualidade, v_avg_preco, v_avg_rapidez, v_avg_flexibilidade,
       v_avg_entrega, v_total, v_ultima
  FROM supplier_evaluations
  WHERE supplier_id = p_supplier_id;

  IF v_total = 0 THEN RETURN; END IF;

  -- Falta qualquer um dos 5 componentes = sem nota (NULL), sem redistribuir pesos.
  IF v_avg_pontualidade IS NULL OR v_avg_qualidade IS NULL OR v_avg_preco IS NULL
     OR v_avg_rapidez IS NULL OR v_avg_flexibilidade IS NULL THEN
    v_score_geral := NULL;
  ELSE
    v_score_geral := ROUND(
      (v_avg_pontualidade * v_peso_pontualidade + v_avg_qualidade * v_peso_qualidade +
       v_avg_preco * v_peso_preco + v_avg_rapidez * v_peso_rapidez +
       v_avg_flexibilidade * v_peso_flexibilidade) / v_soma_pesos, 2
    );
    v_score_geral := GREATEST(0, LEAST(100, v_score_geral));
  END IF;

  SELECT score_geral, segment_code INTO v_prev_score, v_prev_segment
  FROM supplier_scores WHERE supplier_id = p_supplier_id;

  IF v_score_geral IS NOT NULL THEN
    SELECT segment_code, name_pt INTO v_new_segment, v_new_classificacao
    FROM supplier_qualification_config
    WHERE is_active = true AND v_score_geral BETWEEN score_min AND score_max
    ORDER BY priority LIMIT 1;
  END IF;

  IF v_prev_score IS NULL OR v_score_geral IS NULL THEN v_trend := 'estavel';
  ELSIF v_score_geral > v_prev_score + 2 THEN v_trend := 'melhorando';
  ELSIF v_score_geral < v_prev_score - 2 THEN v_trend := 'piorando';
  ELSE v_trend := 'estavel';
  END IF;

  -- supplier_scores continua com os 4 scores de antes (preco, prazo, qualidade, entrega) como
  -- informacao; rapidez e flexibilidade entram so na nota (score_geral).
  INSERT INTO supplier_scores (supplier_id, score_preco, score_prazo, score_qualidade, score_entrega,
    score_geral, previous_score, score_change, segment_code, classificacao, total_avaliacoes,
    ultima_avaliacao, trend, calculated_at)
  VALUES (p_supplier_id, ROUND(v_avg_preco,2), ROUND(v_avg_pontualidade,2), ROUND(v_avg_qualidade,2),
    ROUND(v_avg_entrega,2), v_score_geral, v_prev_score,
    ROUND(COALESCE(v_score_geral - v_prev_score, 0),2),
    v_new_segment, v_new_classificacao, v_total, v_ultima, v_trend, NOW())
  ON CONFLICT (supplier_id) DO UPDATE SET
    score_preco = EXCLUDED.score_preco,
    score_prazo = EXCLUDED.score_prazo,
    score_qualidade = EXCLUDED.score_qualidade,
    score_entrega = EXCLUDED.score_entrega,
    score_geral = EXCLUDED.score_geral,
    previous_score = EXCLUDED.previous_score,
    score_change = EXCLUDED.score_change,
    segment_code = EXCLUDED.segment_code,
    classificacao = EXCLUDED.classificacao,
    total_avaliacoes = EXCLUDED.total_avaliacoes,
    ultima_avaliacao = EXCLUDED.ultima_avaliacao,
    trend = EXCLUDED.trend,
    calculated_at = NOW();

  UPDATE suppliers SET score_geral = v_score_geral WHERE id = p_supplier_id;

  INSERT INTO supplier_score_history (supplier_id, score_preco, score_prazo, score_qualidade,
    score_entrega, score_geral, previous_score, score_change, segment_code, previous_segment,
    segment_changed, trend, change_reason)
  VALUES (p_supplier_id, ROUND(v_avg_preco,2), ROUND(v_avg_pontualidade,2), ROUND(v_avg_qualidade,2),
    ROUND(v_avg_entrega,2), v_score_geral, v_prev_score,
    ROUND(COALESCE(v_score_geral - v_prev_score, 0),2),
    v_new_segment, v_prev_segment, v_new_segment IS DISTINCT FROM v_prev_segment,
    v_trend, 'Recálculo após avaliação');
END;
$function$;

COMMENT ON FUNCTION public.fn_recalcular_supplier_score(uuid) IS 'DD-137: nota unica do fornecedor (0-100) = pontualidade (nota_prazo) 30, qualidade na triagem 25, preco 20, rapidez de resposta 15, flexibilidade 10 (pesos em config_regras_negocio). Falta de componente = NULL (sem nota), nunca zero. Fonte da regra; o espelho no front e src/domain/supplierScore.ts.';
