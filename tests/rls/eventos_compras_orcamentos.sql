-- Compras e orçamentos por evento (migration 20261217090000):
--   1. `orcamento.enviado` vira um resumo em customer_quotes, ligado à empresa e ao contato;
--   2. `pedido.formalizado` vira uma compra (customer_purchases) com o contato, atualiza a ficha do
--      cliente (primeira/última compra, total) e marca o orçamento de origem como convertido;
--   3. reentrega do mesmo evento não duplica; evento sem empresa do Singu fica pendente, com log;
--   4. o reprocessamento resolve o pendente depois que a empresa existe;
--   5. vendedor vê compras e orçamentos só da própria carteira; gestor vê tudo; anon não vê nada.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'eventos.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'eventos.example.invalid'),
      updated_at = now();

DO $eventos$
DECLARE
  vend_a uuid := gen_random_uuid();
  vend_b uuid := gen_random_uuid();
  gestor uuid := gen_random_uuid();
  app_a integer; app_b integer;
  emp_a uuid; emp_b uuid; cont_a uuid;
  emp_futura uuid := gen_random_uuid();
  ev_orc uuid := gen_random_uuid();
  ev_ped uuid := gen_random_uuid();
  ev_pendente uuid := gen_random_uuid();
  n integer; v record; q record;
BEGIN
  SELECT coalesce(max(id), 0) + 910001 INTO app_a FROM public.users;
  app_b := app_a + 1;
  INSERT INTO public.users(id, name) VALUES (app_a, 'Prova eventos A'), (app_b, 'Prova eventos B');
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (vend_a, vend_a || '@eventos.example.invalid', '{"first_name":"Prova","last_name":"A"}'),
    (vend_b, vend_b || '@eventos.example.invalid', '{"first_name":"Prova","last_name":"B"}'),
    (gestor, gestor || '@eventos.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}');
  INSERT INTO public.profiles(id, email, is_active)
  SELECT u.id, u.email, true FROM auth.users u WHERE u.id IN (vend_a, vend_b, gestor)
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  UPDATE public.profiles SET bitrix_user_id = app_a WHERE id = vend_a;
  UPDATE public.profiles SET bitrix_user_id = app_b WHERE id = vend_b;
  INSERT INTO public.user_roles(user_id, role) VALUES
    (vend_a, 'salesperson'), (vend_b, 'salesperson'), (gestor, 'manager');

  INSERT INTO public.companies(nome_crm) VALUES ('Prova eventos empresa A') RETURNING id INTO emp_a;
  INSERT INTO public.companies(nome_crm) VALUES ('Prova eventos empresa B') RETURNING id INTO emp_b;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (emp_a, app_a), (emp_b, app_b);
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name)
  VALUES (gestor, emp_a, 'Comprador', 'Eventos') RETURNING id INTO cont_a;

  -- A edge `eventos-inbox` grava com a chave de serviço: é essa sessão que os eventos abaixo simulam
  -- (ativar_cliente, disparada pela compra, só aceita service_role ou admin com MFA).
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claim.role', 'service_role', true);
  PERFORM set_config('request.jwt.claims', '{"role":"service_role"}', true);

  -- 1. orçamento enviado
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ocorrido_em, ids, dados) VALUES
    (ev_orc, 'orcamento.enviado', 'Promo_Gifts_V4', now() - interval '3 days',
     jsonb_build_object('gifts_orcamento_id', 'ORC-PROVA-1', 'singu_empresa_id', emp_a, 'singu_contato_id', cont_a),
     jsonb_build_object('numero', 'ORC-0001', 'canais', jsonb_build_array('whatsapp', 'email'),
       'enviado_em', (now() - interval '3 days')::text, 'validade', (current_date + 4)::text, 'valor_total', 1500.50));
  SELECT * INTO q FROM public.customer_quotes WHERE origem = 'GIFTS' AND origem_orcamento_id = 'ORC-PROVA-1';
  IF NOT FOUND OR q.company_id <> emp_a OR q.contact_id IS DISTINCT FROM cont_a OR q.valor_total <> 1500.50
     OR q.canais <> ARRAY['whatsapp', 'email'] OR q.numero <> 'ORC-0001' THEN
    RAISE EXCEPTION 'orcamento.enviado não virou resumo ligado à empresa e ao contato';
  END IF;
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_orc) IS NULL THEN
    RAISE EXCEPTION 'orcamento.enviado processado ficou sem processado_em';
  END IF;

  -- 2. pedido formalizado
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ocorrido_em, ids, dados) VALUES
    (ev_ped, 'pedido.formalizado', 'Promo_Champions_V2.1', now(),
     jsonb_build_object('champions_pedido_id', 'PED-PROVA-1', 'singu_empresa_id', emp_a, 'singu_contato_id', cont_a),
     jsonb_build_object('numero', 'PED-0001', 'meio', 'email_link', 'formalizado_em', now()::text, 'valor_total', 1400,
       'gifts_orcamento_id', 'ORC-PROVA-1'));
  SELECT * INTO v FROM public.customer_purchases WHERE origem = 'ERP' AND origem_pedido_id = 'PED-PROVA-1';
  IF NOT FOUND OR v.company_id <> emp_a OR v.contact_id IS DISTINCT FROM cont_a OR v.valor <> 1400 THEN
    RAISE EXCEPTION 'pedido.formalizado não virou compra ligada à empresa e ao contato';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.customers WHERE company_id = emp_a AND ja_comprou
      AND data_ultima_compra = (now() AT TIME ZONE 'America/Sao_Paulo')::date AND total_pedidos = 1) THEN
    RAISE EXCEPTION 'a compra não atualizou a ficha do cliente';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM public.customer_quotes WHERE origem_orcamento_id = 'ORC-PROVA-1'
      AND pedido_id = 'PED-PROVA-1' AND convertido_em IS NOT NULL) THEN
    RAISE EXCEPTION 'o orçamento de origem não foi marcado como convertido';
  END IF;

  -- 3a. reentrega do mesmo pedido (evento novo, mesmo pedido) não duplica nem soma de novo
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (gen_random_uuid(), 'pedido.formalizado', 'Promo_Champions_V2.1',
     jsonb_build_object('champions_pedido_id', 'PED-PROVA-1', 'singu_empresa_id', emp_a),
     jsonb_build_object('formalizado_em', now()::text, 'valor_total', 1400));
  SELECT count(*) INTO n FROM public.customer_purchases WHERE origem_pedido_id = 'PED-PROVA-1';
  IF n <> 1 OR (SELECT total_pedidos FROM public.customers WHERE company_id = emp_a) <> 1 THEN
    RAISE EXCEPTION 'reentrega do pedido duplicou a compra';
  END IF;

  -- 3b. empresa que o Singu ainda não tem: fica pendente, com log, sem derrubar o recebimento
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (ev_pendente, 'pedido.formalizado', 'Promo_Champions_V2.1',
     jsonb_build_object('champions_pedido_id', 'PED-PROVA-2', 'singu_empresa_id', emp_futura),
     jsonb_build_object('formalizado_em', now()::text, 'valor_total', 10));
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_pendente) IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.customer_purchases WHERE origem_pedido_id = 'PED-PROVA-2')
     OR NOT EXISTS (SELECT 1 FROM public.evento_inbox_erros
        WHERE evento_id = ev_pendente AND erro = 'EMPRESA_NAO_ENCONTRADA' AND resolvido_em IS NULL) THEN
    RAISE EXCEPTION 'evento de empresa desconhecida não ficou pendente com log';
  END IF;
  -- tipo que o Singu não trata: recebido, sem erro, e visível como sem tratador (kit 0.23.0)
  INSERT INTO public.evento_inbox(evento_id, tipo, origem) VALUES (gen_random_uuid(), 'tarefa.criada', 'Zapp_Web_V2');
  IF NOT EXISTS (SELECT 1 FROM public.evento_inbox_sem_tratador WHERE tipo = 'tarefa.criada')
     OR EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE tipo = 'tarefa.criada') THEN
    RAISE EXCEPTION 'tipo sem tratador sumiu em silêncio ou virou erro';
  END IF;

  -- 4. a empresa passa a existir -> reprocessamento resolve
  INSERT INTO public.companies(id, nome_crm) VALUES (emp_futura, 'Prova eventos empresa futura');
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (emp_futura, app_b);
  PERFORM 1 FROM public.fn_evento_inbox_reprocessar(50);
  IF NOT EXISTS (SELECT 1 FROM public.customer_purchases WHERE origem_pedido_id = 'PED-PROVA-2' AND company_id = emp_futura)
     OR (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_pendente) IS NULL
     OR EXISTS (SELECT 1 FROM public.evento_inbox_erros WHERE evento_id = ev_pendente AND resolvido_em IS NULL) THEN
    RAISE EXCEPTION 'reprocessamento não resolveu o evento pendente';
  END IF;

  -- 5. visibilidade
  PERFORM set_config('request.jwt.claim.role', '', true);
  PERFORM set_config('request.jwt.claim.sub', vend_a::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend_a, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.customer_purchases WHERE origem_pedido_id IN ('PED-PROVA-1', 'PED-PROVA-2');
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A deveria ver só a compra da própria carteira (viu %)', n; END IF;
  SELECT count(*) INTO n FROM public.customer_quotes WHERE origem_orcamento_id = 'ORC-PROVA-1';
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A não vê o orçamento da própria carteira'; END IF;
  BEGIN
    PERFORM 1 FROM public.fn_evento_inbox_reprocessar(1);
    RAISE EXCEPTION 'vendedor executou o reprocessamento';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', vend_b::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend_b, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.customer_quotes WHERE origem_orcamento_id = 'ORC-PROVA-1';
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor B viu orçamento da carteira de A'; END IF;
  SELECT count(*) INTO n FROM public.customer_purchases WHERE origem_pedido_id = 'PED-PROVA-1';
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor B viu compra da carteira de A'; END IF;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', gestor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', gestor, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.customer_purchases WHERE origem_pedido_id IN ('PED-PROVA-1', 'PED-PROVA-2');
  IF n <> 2 THEN RAISE EXCEPTION 'gestor deveria ver as duas compras (viu %)', n; END IF;
  SELECT count(*) INTO n FROM public.customer_quotes WHERE origem_orcamento_id = 'ORC-PROVA-1';
  IF n <> 1 THEN RAISE EXCEPTION 'gestor não vê o orçamento'; END IF;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', '{"role":"anon"}', true);
  EXECUTE 'SET LOCAL ROLE anon';
  BEGIN
    SELECT count(*) INTO n FROM public.customer_quotes;
    IF n <> 0 THEN RAISE EXCEPTION 'anon leu orçamentos'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';
END;
$eventos$;
SELECT 'eventos_compras_orcamentos: OK' AS result;
ROLLBACK;
