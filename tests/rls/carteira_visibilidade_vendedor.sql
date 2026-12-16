-- Visibilidade por carteira (regra do dono de 06/12/2026; migration 20261216220000):
--   1. o vendedor vê e edita as empresas da SUA carteira (customers.vendedor_id = fn_usuario_app_id()),
--      os telefones delas e os contatos delas (com telefone);
--   2. não vê a empresa da carteira de outro vendedor, nem os telefones e contatos dela;
--   3. vendedor sem carteira não vê nenhuma das duas; gestor vê as duas;
--   4. a função auxiliar é DEFINER com search_path travado e não executa para anon.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'carteira.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'carteira.example.invalid'),
      updated_at = now();

DO $carteira$
DECLARE
  vend_a uuid := gen_random_uuid();
  vend_b uuid := gen_random_uuid();
  sem_cart uuid := gen_random_uuid();
  gestor uuid := gen_random_uuid();
  app_a integer; app_b integer;
  emp_a uuid; emp_b uuid; cont_a uuid; cont_b uuid;
  n integer;
BEGIN
  SELECT coalesce(max(id), 0) + 900001 INTO app_a FROM public.users;
  app_b := app_a + 1;
  INSERT INTO public.users(id, name) VALUES (app_a, 'Prova carteira A'), (app_b, 'Prova carteira B');

  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (vend_a, vend_a || '@carteira.example.invalid', '{"first_name":"Prova","last_name":"A"}'),
    (vend_b, vend_b || '@carteira.example.invalid', '{"first_name":"Prova","last_name":"B"}'),
    (sem_cart, sem_cart || '@carteira.example.invalid', '{"first_name":"Prova","last_name":"SemCarteira"}'),
    (gestor, gestor || '@carteira.example.invalid', '{"first_name":"Prova","last_name":"Gestor"}');
  INSERT INTO public.profiles(id, email, is_active)
  SELECT u.id, u.email, true FROM auth.users u WHERE u.id IN (vend_a, vend_b, sem_cart, gestor)
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  UPDATE public.profiles SET bitrix_user_id = app_a WHERE id = vend_a;
  UPDATE public.profiles SET bitrix_user_id = app_b WHERE id = vend_b;
  INSERT INTO public.user_roles(user_id, role) VALUES
    (vend_a, 'salesperson'), (vend_b, 'salesperson'), (sem_cart, 'salesperson'), (gestor, 'manager');

  INSERT INTO public.companies(nome_crm) VALUES ('Prova carteira empresa A') RETURNING id INTO emp_a;
  INSERT INTO public.companies(nome_crm) VALUES ('Prova carteira empresa B') RETURNING id INTO emp_b;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (emp_a, app_a), (emp_b, app_b);
  INSERT INTO public.company_phones(company_id, numero, numero_normalizado) VALUES
    (emp_a, '1130000001', '1130000001'), (emp_b, '1130000002', '1130000002');
  -- contatos de outro dono (o cadastro central): o vendedor só os vê pela carteira
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name)
  VALUES (gestor, emp_a, 'Contato', 'Carteira A') RETURNING id INTO cont_a;
  INSERT INTO public.contacts(user_id, company_id, first_name, last_name)
  VALUES (gestor, emp_b, 'Contato', 'Carteira B') RETURNING id INTO cont_b;
  INSERT INTO public.contact_phones(contact_id, numero, numero_normalizado) VALUES
    (cont_a, '11990000001', '11990000001'), (cont_b, '11990000002', '11990000002');

  -- 1 e 2: vendedor A
  PERFORM set_config('request.jwt.claim.sub', vend_a::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', vend_a, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.companies WHERE id = emp_a;
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A não vê a empresa da própria carteira'; END IF;
  SELECT count(*) INTO n FROM public.companies WHERE id = emp_b;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor A vê a empresa da carteira de B'; END IF;
  SELECT count(*) INTO n FROM public.company_phones WHERE company_id IN (emp_a, emp_b);
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A deveria ver 1 telefone de empresa (o da carteira), viu %', n; END IF;
  SELECT count(*) INTO n FROM public.contacts WHERE id IN (cont_a, cont_b);
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A deveria ver 1 contato (o da carteira), viu %', n; END IF;
  SELECT count(*) INTO n FROM public.contact_phones WHERE contact_id IN (cont_a, cont_b);
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A deveria ver 1 telefone de contato, viu %', n; END IF;
  UPDATE public.companies SET nome_crm = 'Prova carteira empresa A (editada)' WHERE id = emp_a;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 1 THEN RAISE EXCEPTION 'vendedor A não conseguiu editar a empresa da carteira'; END IF;
  UPDATE public.companies SET nome_crm = 'invasão' WHERE id = emp_b;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor A editou a empresa da carteira de B'; END IF;
  DELETE FROM public.companies WHERE id = emp_a;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor A apagou empresa da carteira (só admin apaga)'; END IF;
  EXECUTE 'RESET ROLE';
  RAISE NOTICE 'OK vendedor vê e edita só a própria carteira';

  -- 3: vendedor sem carteira e gestor
  PERFORM set_config('request.jwt.claim.sub', sem_cart::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', sem_cart, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.companies WHERE id IN (emp_a, emp_b);
  IF n <> 0 THEN RAISE EXCEPTION 'vendedor sem carteira viu % empresa(s)', n; END IF;
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', gestor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', gestor, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO n FROM public.companies WHERE id IN (emp_a, emp_b);
  IF n <> 2 THEN RAISE EXCEPTION 'gestor deveria ver as 2 empresas, viu %', n; END IF;
  EXECUTE 'RESET ROLE';
  RAISE NOTICE 'OK sem carteira não vê; gestor vê tudo';

  -- 4: função auxiliar
  IF NOT (SELECT prosecdef FROM pg_proc WHERE oid = 'public.fn_carteira_minhas_empresas()'::regprocedure) THEN
    RAISE EXCEPTION 'fn_carteira_minhas_empresas deveria ser SECURITY DEFINER';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc WHERE oid = 'public.fn_carteira_minhas_empresas()'::regprocedure
                   AND EXISTS (SELECT 1 FROM unnest(proconfig) c WHERE c LIKE 'search_path=%')) THEN
    RAISE EXCEPTION 'fn_carteira_minhas_empresas sem search_path travado';
  END IF;
  IF has_function_privilege('anon', 'public.fn_carteira_minhas_empresas()', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon executa fn_carteira_minhas_empresas';
  END IF;
  RAISE NOTICE 'OK função auxiliar da carteira';
END $carteira$;

ROLLBACK;
