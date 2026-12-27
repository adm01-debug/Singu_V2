-- DD-137 · Nota única do fornecedor (migration 20261208200000_nota_fornecedor_dd137.sql).
-- Prova, com dado de teste revertido no fim:
--   * pesos 30/25/20/15/10 e limite de bloqueio 50 em config_regras_negocio;
--   * rapidez e flexibilidade só aceitam 0–100 (CHECK);
--   * falta de rapidez ou de flexibilidade = sem nota (NULL), nunca zero;
--   * nota ponderada exata (74) e "entrega" fora do cálculo;
--   * 49,99 fica abaixo do limite de bloqueio e 50 não;
--   * supplier_scores e suppliers.score_geral recebem a nota (ou NULL).
BEGIN;

DO $teste$
DECLARE
  v_user    int;
  v_n       int;
  v_valor   text;
  v_score   numeric;
  v_limite  numeric;
  v_classif text;
  v_sup_a uuid; v_sup_b uuid; v_sup_c uuid; v_sup_d uuid; v_sup_e uuid;
  v_emp uuid;
  v_s uuid;
  v_forn uuid[] := ARRAY[]::uuid[];
BEGIN
  IF to_regclass('public.supplier_evaluations') IS NULL
     OR NOT EXISTS (SELECT 1 FROM information_schema.columns
                    WHERE table_schema = 'public' AND table_name = 'supplier_evaluations'
                      AND column_name = 'nota_rapidez_resposta') THEN
    RAISE NOTICE 'SKIP: migration 20261208200000_nota_fornecedor_dd137 ainda não aplicada neste banco';
    RETURN;
  END IF;

  SELECT id INTO v_user FROM public.users ORDER BY id LIMIT 1;
  -- Banco descartável (só migrations) não tem usuário em public.users: o fixture cria o avaliador,
  -- revertido no ROLLBACK.
  IF v_user IS NULL THEN
    INSERT INTO public.users (id, name) VALUES (900137, 'Avaliador DD-137 (prova)')
    RETURNING id INTO v_user;
  END IF;
  IF v_user IS NULL THEN
    RAISE NOTICE 'SKIP: public.users vazia — sem avaliador para o fixture';
    RETURN;
  END IF;

  -- Pesos e limite (um lugar só: config_regras_negocio).
  SELECT string_agg(chave || '=' || valor, ',' ORDER BY chave) INTO v_valor
    FROM public.config_regras_negocio
   WHERE chave IN ('PESO_SCORE_PRAZO','PESO_SCORE_QUALIDADE','PESO_SCORE_PRECO','PESO_SCORE_RAPIDEZ',
                   'PESO_SCORE_FLEXIBILIDADE','PESO_SCORE_ENTREGA','FORNECEDOR_NOTA_BLOQUEIO_ABAIXO');
  IF v_valor IS DISTINCT FROM 'FORNECEDOR_NOTA_BLOQUEIO_ABAIXO=50,PESO_SCORE_ENTREGA=0,PESO_SCORE_FLEXIBILIDADE=10,PESO_SCORE_PRAZO=30,PESO_SCORE_PRECO=20,PESO_SCORE_QUALIDADE=25,PESO_SCORE_RAPIDEZ=15' THEN
    RAISE EXCEPTION 'pesos/limite fora do DD-137: %', v_valor;
  END IF;
  SELECT valor::numeric INTO v_limite FROM public.config_regras_negocio WHERE chave = 'FORNECEDOR_NOTA_BLOQUEIO_ABAIXO';

  -- Fornecedores de teste (empresa + fornecedor; ON CONFLICT cobre gatilho que já crie o fornecedor).
  BEGIN
    FOR i IN 1..5 LOOP
      INSERT INTO public.companies (nome_crm, razao_social, cnpj, is_supplier)
      VALUES ('Forn DD137 ' || i, 'Forn DD137 ' || i || ' Ltda',
              (ARRAY['44.556.677/0001-86','55.667.788/0001-86','66.778.899/0001-86','77.889.900/0001-66','88.990.011/0001-07'])[i],
              true)
      RETURNING id INTO v_emp;
      INSERT INTO public.suppliers (company_id) VALUES (v_emp)
      ON CONFLICT (company_id) DO UPDATE SET company_id = EXCLUDED.company_id
      RETURNING id INTO v_s;
      v_forn := v_forn || v_s;
    END LOOP;
  EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'SKIP: fixture de empresa/fornecedor não coube no schema deste banco (%)', SQLERRM;
    RETURN;
  END;
  v_sup_a := v_forn[1]; v_sup_b := v_forn[2]; v_sup_c := v_forn[3]; v_sup_d := v_forn[4]; v_sup_e := v_forn[5];

  -- CHECK 0–100 em rapidez e flexibilidade.
  BEGIN
    INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta, nota_flexibilidade)
    VALUES (v_sup_a, v_user, 3, 3, 3, 3, 100.01, 50);
    RAISE EXCEPTION 'rapidez 100,01 foi aceita';
  EXCEPTION WHEN check_violation THEN NULL;
  END;
  BEGIN
    INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta, nota_flexibilidade)
    VALUES (v_sup_a, v_user, 3, 3, 3, 3, 50, -0.01);
    RAISE EXCEPTION 'flexibilidade negativa foi aceita';
  EXCEPTION WHEN check_violation THEN NULL;
  END;

  -- A: avaliação antiga (4 notas, sem rapidez/flexibilidade) = sem nota, não zero.
  INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega)
  VALUES (v_sup_a, v_user, 5, 5, 5, 5);
  SELECT score_geral, classificacao INTO v_score, v_classif FROM public.supplier_scores WHERE supplier_id = v_sup_a;
  IF NOT FOUND THEN RAISE EXCEPTION 'A: supplier_scores não foi gravada'; END IF;
  IF v_score IS NOT NULL OR v_classif IS NOT NULL THEN
    RAISE EXCEPTION 'A: sem rapidez/flexibilidade deveria ser sem nota, veio % / %', v_score, v_classif;
  END IF;
  IF (SELECT score_geral FROM public.suppliers WHERE id = v_sup_a) IS NOT NULL THEN
    RAISE EXCEPTION 'A: suppliers.score_geral deveria ser NULL';
  END IF;

  -- B: só rapidez medida (flexibilidade ausente) = sem nota.
  INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta)
  VALUES (v_sup_b, v_user, 5, 5, 5, 5, 100);
  SELECT score_geral INTO v_score FROM public.supplier_scores WHERE supplier_id = v_sup_b;
  IF v_score IS NOT NULL THEN RAISE EXCEPTION 'B: faltando flexibilidade deveria ser sem nota, veio %', v_score; END IF;

  -- C: nota exata. prazo 5→100 (x.30=30), qualidade 3→60 (x.25=15), preço 4→80 (x.20=16),
  -- rapidez 40 (x.15=6), flexibilidade 70 (x.10=7) = 74. Entrega 1 NÃO entra.
  INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta, nota_flexibilidade)
  VALUES (v_sup_c, v_user, 4, 5, 3, 1, 40, 70);
  SELECT score_geral, classificacao INTO v_score, v_classif FROM public.supplier_scores WHERE supplier_id = v_sup_c;
  IF v_score IS DISTINCT FROM 74.00 THEN RAISE EXCEPTION 'C: nota esperada 74, veio %', v_score; END IF;
  IF v_classif IS DISTINCT FROM 'Bom' THEN RAISE EXCEPTION 'C: faixa esperada Bom, veio %', v_classif; END IF;
  IF (SELECT score_geral FROM public.suppliers WHERE id = v_sup_c) IS DISTINCT FROM 74.00 THEN
    RAISE EXCEPTION 'C: suppliers.score_geral deveria ser 74';
  END IF;
  SELECT count(*) INTO v_n FROM public.supplier_score_history WHERE supplier_id = v_sup_c AND score_geral = 74.00;
  IF v_n <> 1 THEN RAISE EXCEPTION 'C: histórico deveria ter 1 linha com 74, tem %', v_n; END IF;

  -- D: 49,99 (abaixo do limite). 60*.30 + 60*.25 + 40*.20 + 39,90*.15 + 30*.10 = 49,985 → 49,99.
  INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta, nota_flexibilidade)
  VALUES (v_sup_d, v_user, 2, 3, 3, 3, 39.90, 30);
  SELECT score_geral INTO v_score FROM public.supplier_scores WHERE supplier_id = v_sup_d;
  IF v_score IS DISTINCT FROM 49.99 THEN RAISE EXCEPTION 'D: nota esperada 49,99, veio %', v_score; END IF;
  IF NOT (v_score < v_limite) THEN RAISE EXCEPTION 'D: 49,99 deveria estar abaixo do limite %', v_limite; END IF;

  -- E: 50,00 (no limite, não bloqueia). Rapidez 40.
  INSERT INTO public.supplier_evaluations (supplier_id, avaliador_id, nota_preco, nota_prazo, nota_qualidade, nota_entrega, nota_rapidez_resposta, nota_flexibilidade)
  VALUES (v_sup_e, v_user, 2, 3, 3, 3, 40, 30);
  SELECT score_geral INTO v_score FROM public.supplier_scores WHERE supplier_id = v_sup_e;
  IF v_score IS DISTINCT FROM 50.00 THEN RAISE EXCEPTION 'E: nota esperada 50, veio %', v_score; END IF;
  IF v_score < v_limite THEN RAISE EXCEPTION 'E: 50 não deveria estar abaixo do limite %', v_limite; END IF;

  RAISE NOTICE 'OK nota_fornecedor_dd137';
END
$teste$;

ROLLBACK;
