-- REV-002 · a segunda comissão do mesmo negócio tem de ser recusada pelo banco,
-- não pela tela: o guard de front não sobrevive a duas abas nem a um F5.
BEGIN;

DO $$
DECLARE
  v_def  text;
  v_user uuid;
  v_deal uuid;
  v_duplicou boolean := false;
BEGIN
  SELECT indexdef INTO v_def
    FROM pg_indexes
   WHERE schemaname = 'public' AND indexname = 'commissions_deal_id_unico';

  IF v_def IS NULL THEN
    RAISE EXCEPTION 'índice commissions_deal_id_unico não existe — comissão duplicada passa';
  END IF;

  IF v_def NOT ILIKE 'CREATE UNIQUE INDEX%' THEN
    RAISE EXCEPTION 'commissions_deal_id_unico existe mas não é UNIQUE: %', v_def;
  END IF;

  IF v_def NOT ILIKE '%WHERE (deal_id IS NOT NULL)%' THEN
    RAISE EXCEPTION 'commissions_deal_id_unico deveria ser parcial em deal_id IS NOT NULL: %', v_def;
  END IF;

  SELECT id INTO v_user FROM public.profiles ORDER BY created_at LIMIT 1;
  SELECT id INTO v_deal FROM public.deals ORDER BY created_at LIMIT 1;

  -- Banco descartável (só migrations) não tem negócio: o fixture cria o seu, revertido no ROLLBACK.
  IF v_user IS NOT NULL AND v_deal IS NULL THEN
    INSERT INTO public.deals (user_id, titulo) VALUES (v_user, 'REV-002 negócio de prova')
    RETURNING id INTO v_deal;
  END IF;

  IF v_user IS NULL OR v_deal IS NULL THEN
    RAISE NOTICE 'SKIP: sem profile ou sem deal para exercitar o índice';
    RETURN;
  END IF;

  INSERT INTO public.commissions (user_id, deal_id, deal_value, commission_pct, commission_value)
  VALUES (v_user, v_deal, 1000, 5, 50);

  BEGIN
    INSERT INTO public.commissions (user_id, deal_id, deal_value, commission_pct, commission_value)
    VALUES (v_user, v_deal, 1000, 5, 50);
  EXCEPTION WHEN unique_violation THEN
    v_duplicou := true;
  END;

  IF NOT v_duplicou THEN
    RAISE EXCEPTION 'segunda comissão do mesmo negócio foi aceita — dinheiro em dobro';
  END IF;

  -- deal_id nulo segue livre: duas comissões sem negócio vinculado passam.
  INSERT INTO public.commissions (user_id, deal_id, deal_value, commission_pct, commission_value)
  VALUES (v_user, NULL, 1, 1, 1);
  INSERT INTO public.commissions (user_id, deal_id, deal_value, commission_pct, commission_value)
  VALUES (v_user, NULL, 1, 1, 1);

  RAISE NOTICE 'OK — uma comissão por negócio; deal_id nulo continua livre.';
END $$;

ROLLBACK;
