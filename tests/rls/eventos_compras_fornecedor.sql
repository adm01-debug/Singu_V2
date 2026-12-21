-- Compras com fornecedor por evento (migration 20261217090000, parte 5):
--   1. `compra.emitida` vira o resumo da ordem de compra, ligado ao cadastro do fornecedor
--      (aceita o id do fornecedor ou o da empresa fornecedora);
--   2. `pagamento.efetuado` e `ocorrencia.aberta` viram eventos da compra; reentrega não conta duas vezes;
--   3. pagamento que chega antes da compra fica pendente e é resolvido quando a compra chega;
--   4. fornecedor desconhecido fica pendente, com log;
--   5. compras/financeiro/gestor leem; vendedor comum e anon não.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'fornecedor.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'fornecedor.example.invalid'),
      updated_at = now();

DO $forn$
DECLARE
  comprador uuid := gen_random_uuid();
  vendedor uuid := gen_random_uuid();
  gestor uuid := gen_random_uuid();
  emp_f uuid; emp_g uuid; forn_f uuid;
  ev_pag_cedo uuid := gen_random_uuid();
  ev_desconhecido uuid := gen_random_uuid();
  n integer; c record;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (comprador, comprador || '@fornecedor.example.invalid', '{"first_name":"Prova","last_name":"Compras"}'),
    (vendedor, vendedor || '@fornecedor.example.invalid', '{"first_name":"Prova","last_name":"Vendas"}'),
    (gestor, gestor || '@fornecedor.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}');
  INSERT INTO public.profiles(id, email, is_active)
  SELECT u.id, u.email, true FROM auth.users u WHERE u.id IN (comprador, vendedor, gestor)
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES
    (comprador, 'compras'), (vendedor, 'salesperson'), (gestor, 'manager');

  INSERT INTO public.companies(nome_crm, is_supplier) VALUES ('Prova fornecedor F', true) RETURNING id INTO emp_f;
  INSERT INTO public.companies(nome_crm, is_supplier) VALUES ('Prova fornecedor G', true) RETURNING id INTO emp_g;
  -- marcar a empresa como fornecedora já cria o cadastro de fornecedor (gatilho do cadastro)
  SELECT id INTO forn_f FROM public.suppliers WHERE company_id = emp_f;
  IF forn_f IS NULL THEN
    INSERT INTO public.suppliers(company_id) VALUES (emp_f) RETURNING id INTO forn_f;
  END IF;

  -- sessão do servidor (edge eventos-inbox)
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claim.role', 'service_role', true);
  PERFORM set_config('request.jwt.claims', '{"role":"service_role"}', true);

  -- 3. pagamento chega ANTES da compra: fica pendente
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ocorrido_em, ids, dados) VALUES
    (ev_pag_cedo, 'pagamento.efetuado', 'Promo_Finance_V2', now(),
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1'),
     jsonb_build_object('parcela_numero', 1, 'pagamento_id', 'PAG-PROVA-1', 'valor', 400, 'comprovante', 'x'));
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_pag_cedo) IS NOT NULL
     OR NOT EXISTS (SELECT 1 FROM public.integration_logs
        WHERE action = 'evento_inbox:pagamento.efetuado' AND error_message = 'COMPRA_NAO_ENCONTRADA'
          AND request_data->>'evento_id' = ev_pag_cedo::text) THEN
    RAISE EXCEPTION 'pagamento sem compra não ficou pendente com log';
  END IF;

  -- 1. compra emitida (id do cadastro de fornecedor)
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ocorrido_em, ids, dados) VALUES
    (gen_random_uuid(), 'compra.emitida', 'Promo_Supply_V2', now() - interval '2 days',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1', 'singu_fornecedor_id', forn_f),
     jsonb_build_object('numero', 'OC-0001', 'valor_total', 1000, 'previsao_chegada', (now() + interval '5 days')::text,
       'itens', jsonb_build_array(
         jsonb_build_object('champions_pedido_id', 'PED-1', 'champions_item_id', 'I1', 'quantidade', 10),
         jsonb_build_object('champions_pedido_id', 'PED-2', 'champions_item_id', 'I2', 'quantidade', 5),
         jsonb_build_object('champions_pedido_id', 'PED-1', 'champions_item_id', 'I3', 'quantidade', 1))));
  SELECT * INTO c FROM public.supplier_purchases WHERE origem = 'SUPPLY' AND origem_compra_id = 'OC-PROVA-1';
  IF NOT FOUND OR c.company_id <> emp_f OR c.supplier_id IS DISTINCT FROM forn_f OR c.valor_total <> 1000
     OR c.qtd_itens <> 3 OR c.pedidos_champions <> ARRAY['PED-1', 'PED-2'] OR c.numero <> 'OC-0001' THEN
    RAISE EXCEPTION 'compra.emitida não virou resumo ligado ao fornecedor';
  END IF;
  -- 3. o pagamento que esperava foi resolvido junto
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_pag_cedo) IS NULL
     OR NOT EXISTS (SELECT 1 FROM public.supplier_purchase_events
        WHERE purchase_id = c.id AND tipo = 'PAGAMENTO' AND origem_ref = 'PAG-PROVA-1' AND valor = 400 AND parcela_numero = 1) THEN
    RAISE EXCEPTION 'pagamento pendente não foi resolvido quando a compra chegou';
  END IF;

  -- 2. ocorrência + reentrega do mesmo pagamento e da mesma ocorrência
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (gen_random_uuid(), 'ocorrencia.aberta', 'Estoki_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1', 'champions_item_id', 'I1'),
     jsonb_build_object('ocorrencia_id', 'OCO-PROVA-1', 'quantidade_divergente', 2, 'motivo', 'faltaram 2 unidades')),
    (gen_random_uuid(), 'ocorrencia.aberta', 'Estoki_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1', 'champions_item_id', 'I1'),
     jsonb_build_object('ocorrencia_id', 'OCO-PROVA-1', 'quantidade_divergente', 2, 'motivo', 'faltaram 2 unidades')),
    (gen_random_uuid(), 'pagamento.efetuado', 'Promo_Finance_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1'),
     jsonb_build_object('parcela_numero', 1, 'pagamento_id', 'PAG-PROVA-1', 'valor', 400, 'comprovante', 'x'));
  SELECT count(*) INTO n FROM public.supplier_purchase_events WHERE purchase_id = c.id;
  IF n <> 2 THEN RAISE EXCEPTION 'reentrega contou evento duas vezes (% eventos, esperado 2)', n; END IF;
  IF NOT EXISTS (SELECT 1 FROM public.supplier_purchase_events
      WHERE purchase_id = c.id AND tipo = 'OCORRENCIA' AND quantidade = 2 AND motivo = 'faltaram 2 unidades') THEN
    RAISE EXCEPTION 'ocorrencia.aberta não virou evento da compra';
  END IF;
  -- reemissão da mesma ordem não duplica
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (gen_random_uuid(), 'compra.emitida', 'Promo_Supply_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-1', 'singu_fornecedor_id', forn_f),
     jsonb_build_object('numero', 'OC-0001', 'valor_total', 1100, 'previsao_chegada', (now() + interval '6 days')::text,
       'itens', jsonb_build_array(jsonb_build_object('champions_pedido_id', 'PED-1', 'champions_item_id', 'I1', 'quantidade', 10))));
  SELECT count(*) INTO n FROM public.supplier_purchases WHERE origem_compra_id = 'OC-PROVA-1';
  IF n <> 1 OR (SELECT valor_total FROM public.supplier_purchases WHERE origem_compra_id = 'OC-PROVA-1') <> 1100 THEN
    RAISE EXCEPTION 'reemissão da ordem duplicou ou não atualizou a compra';
  END IF;

  -- 1b. o id da empresa fornecedora também serve
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (gen_random_uuid(), 'compra.emitida', 'Promo_Supply_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-2', 'singu_fornecedor_id', emp_g),
     jsonb_build_object('numero', 'OC-0002', 'valor_total', 50, 'previsao_chegada', now()::text,
       'itens', jsonb_build_array(jsonb_build_object('champions_pedido_id', 'PED-3', 'champions_item_id', 'I9', 'quantidade', 1))));
  IF NOT EXISTS (SELECT 1 FROM public.supplier_purchases WHERE origem_compra_id = 'OC-PROVA-2' AND company_id = emp_g
      AND supplier_id IS NOT DISTINCT FROM (SELECT id FROM public.suppliers WHERE company_id = emp_g)) THEN
    RAISE EXCEPTION 'compra com o id da empresa fornecedora não foi ligada à empresa';
  END IF;

  -- 4. fornecedor desconhecido
  INSERT INTO public.evento_inbox(evento_id, tipo, origem, ids, dados) VALUES
    (ev_desconhecido, 'compra.emitida', 'Promo_Supply_V2',
     jsonb_build_object('supply_pedido_compra_id', 'OC-PROVA-3', 'singu_fornecedor_id', gen_random_uuid()),
     jsonb_build_object('numero', 'OC-0003', 'valor_total', 1, 'previsao_chegada', now()::text, 'itens', '[]'::jsonb));
  IF (SELECT processado_em FROM public.evento_inbox WHERE evento_id = ev_desconhecido) IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.supplier_purchases WHERE origem_compra_id = 'OC-PROVA-3')
     OR NOT EXISTS (SELECT 1 FROM public.integration_logs
        WHERE action = 'evento_inbox:compra.emitida' AND error_message = 'FORNECEDOR_NAO_ENCONTRADO'
          AND request_data->>'evento_id' = ev_desconhecido::text) THEN
    RAISE EXCEPTION 'compra de fornecedor desconhecido não ficou pendente com log';
  END IF;

  -- 5. visibilidade
  PERFORM set_config('request.jwt.claim.role', '', true);
  PERFORM set_config('request.jwt.claim.sub', comprador::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', comprador, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.supplier_purchases WHERE origem_compra_id IN ('OC-PROVA-1', 'OC-PROVA-2');
  IF n <> 2 THEN RAISE EXCEPTION 'compras deveria ver as duas ordens (viu %)', n; END IF;
  SELECT count(*) INTO n FROM public.supplier_purchase_events e JOIN public.supplier_purchases p ON p.id = e.purchase_id
   WHERE p.origem_compra_id = 'OC-PROVA-1';
  IF n <> 2 THEN RAISE EXCEPTION 'compras deveria ver os 2 eventos da ordem (viu %)', n; END IF;
  BEGIN
    INSERT INTO public.supplier_purchases(company_id, origem_compra_id, emitida_em) VALUES (emp_f, 'OC-FURO', now());
    RAISE EXCEPTION 'usuário logado gravou compra de fornecedor';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', gestor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', gestor, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.supplier_purchases WHERE origem_compra_id IN ('OC-PROVA-1', 'OC-PROVA-2');
  IF n <> 2 THEN RAISE EXCEPTION 'gestor deveria ver as duas ordens (viu %)', n; END IF;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', vendedor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vendedor, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.supplier_purchases;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor comum viu compra de fornecedor'; END IF;
  SELECT count(*) INTO n FROM public.supplier_purchase_events;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor comum viu pagamento/ocorrência de fornecedor'; END IF;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', '{"role":"anon"}', true);
  EXECUTE 'SET LOCAL ROLE anon';
  BEGIN
    SELECT count(*) INTO n FROM public.supplier_purchases;
    IF n <> 0 THEN RAISE EXCEPTION 'anon leu compras de fornecedor'; END IF;
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';
END;
$forn$;
SELECT 'eventos_compras_fornecedor: OK' AS result;
ROLLBACK;
