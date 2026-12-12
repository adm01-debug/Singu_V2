-- Desempenho do vendedor: as 8 tabelas que saíram do schema `_dormant` na
-- migration 20261209174600 mostram só a linha do próprio vendedor (ponte
-- salespeople.auth_user_id = auth.uid()), `anon` não lê nada, e nenhuma delas
-- aceita escrita direta de `authenticated` — quem grava é função definer.
BEGIN;
DO $vendas_desempenho$
DECLARE
  dona uuid := gen_random_uuid();
  alheio uuid := gen_random_uuid();
  sp_dona uuid;
  sp_alheio uuid;
  t text;
  visto integer;
  tabelas text[] := array[
    'activity_goals', 'salesperson_xp', 'xp_history', 'salesperson_preferences',
    'category_metrics', 'deal_chat_history', 'deal_outcomes', 'deal_stage_history'
  ];
BEGIN
  -- 1) a migration já rodou neste banco?
  FOREACH t IN ARRAY tabelas LOOP
    IF to_regclass('public.' || quote_ident(t)) IS NULL THEN
      RAISE EXCEPTION 'public.% não existe: a migration 20261209174600 não foi aplicada', t;
    END IF;
    IF NOT (SELECT relrowsecurity FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
             WHERE n.nspname = 'public' AND c.relname = t) THEN
      RAISE EXCEPTION 'public.% está sem RLS', t;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_policy p JOIN pg_class c ON c.oid = p.polrelid
                JOIN pg_namespace n ON n.oid = c.relnamespace
               WHERE n.nspname = 'public' AND c.relname = t AND p.polname LIKE 'dormant_deny_all%') THEN
      RAISE EXCEPTION 'public.% mantém a policy de negação do arquivamento', t;
    END IF;
    -- 2) anon não lê nenhuma delas
    IF has_table_privilege('anon', 'public.' || quote_ident(t), 'SELECT') THEN
      RAISE EXCEPTION 'anon tem SELECT em public.%', t;
    END IF;
    -- 3) authenticated só lê: escrita é por função definer
    IF has_table_privilege('authenticated', 'public.' || quote_ident(t), 'INSERT')
       OR has_table_privilege('authenticated', 'public.' || quote_ident(t), 'UPDATE')
       OR has_table_privilege('authenticated', 'public.' || quote_ident(t), 'DELETE') THEN
      RAISE EXCEPTION 'authenticated escreve direto em public.%', t;
    END IF;
  END LOOP;

  -- 4) dois vendedores, cada um ligado a um usuário
  INSERT INTO public.salespeople (name, auth_user_id, role)
  VALUES ('Prova Dona', dona, 'closer') RETURNING id INTO sp_dona;
  INSERT INTO public.salespeople (name, auth_user_id, role)
  VALUES ('Prova Alheio', alheio, 'closer') RETURNING id INTO sp_alheio;
  PERFORM public.fn_vendas_garantir_conta(sp_dona);
  PERFORM public.fn_vendas_garantir_conta(sp_alheio);
  PERFORM public.fn_xp_conceder(sp_dona, 50, 'ajuste', 'prova-dona', 'prova');
  PERFORM public.fn_xp_conceder(sp_alheio, 70, 'ajuste', 'prova-alheio', 'prova');

  -- 5) a dona vê só o próprio XP, extrato, meta e preferência
  PERFORM set_config('request.jwt.claim.sub', dona::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', dona, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visto FROM public.salesperson_xp;
  IF visto <> 1 THEN RAISE EXCEPTION 'vendedora viu % linha(s) de salesperson_xp (esperado 1)', visto; END IF;
  SELECT count(*) INTO visto FROM public.salesperson_xp WHERE total_xp = 70;
  IF visto <> 0 THEN RAISE EXCEPTION 'vendedora viu o XP do colega'; END IF;
  SELECT count(*) INTO visto FROM public.xp_history;
  IF visto <> 1 THEN RAISE EXCEPTION 'vendedora viu % linha(s) de xp_history (esperado 1)', visto; END IF;
  SELECT count(*) INTO visto FROM public.activity_goals;
  IF visto <> 1 THEN RAISE EXCEPTION 'vendedora viu % meta(s) (esperado 1)', visto; END IF;
  SELECT count(*) INTO visto FROM public.salesperson_preferences;
  IF visto <> 1 THEN RAISE EXCEPTION 'vendedora viu % preferência(s) (esperado 1)', visto; END IF;

  -- 6) escrita só pelas RPCs, e só na própria linha
  PERFORM public.fn_vendas_definir_metas_atividade(11, 12, 13, 14, 15);
  SELECT count(*) INTO visto FROM public.activity_goals WHERE calls_goal = 11 AND whatsapp_goal = 15;
  IF visto <> 1 THEN RAISE EXCEPTION 'RPC de meta não gravou na linha da vendedora'; END IF;

  BEGIN
    PERFORM public.fn_vendas_definir_metas_atividade(11, 12, 13, 14, 501);
    RAISE EXCEPTION 'RPC de meta aceitou 501';
  EXCEPTION WHEN sqlstate '22023' THEN NULL;
  END;

  BEGIN
    PERFORM public.fn_vendas_definir_preferencias(true, 0.5, 'buzina', 'default');
    RAISE EXCEPTION 'RPC de preferência aceitou som fora da lista';
  EXCEPTION WHEN sqlstate '22023' THEN NULL;
  END;

  -- 7) o painel devolve o próprio vendedor
  IF (SELECT salesperson_id FROM public.fn_vendas_desempenho_painel()) <> sp_dona THEN
    RAISE EXCEPTION 'painel devolveu vendedor que não é o do chamador';
  END IF;

  EXECUTE 'RESET ROLE';
  RAISE NOTICE 'OK — 8 tabelas com RLS de dono, anon sem leitura, authenticated sem escrita direta.';
END $vendas_desempenho$;
ROLLBACK;
