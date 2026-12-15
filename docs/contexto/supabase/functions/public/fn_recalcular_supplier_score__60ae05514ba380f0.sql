CREATE OR REPLACE FUNCTION public.fn_recalcular_supplier_score(p_supplier_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public'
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
$function$
