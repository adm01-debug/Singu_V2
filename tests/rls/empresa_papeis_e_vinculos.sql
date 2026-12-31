-- Vários papéis por empresa e um contato em várias empresas (20261226200000):
--   1. marcador ligado por fora (importação) abre o papel; desligar encerra sem apagar;
--   2. a tela liga prestador e parceiro sem perder cliente; fornecedor e prestador convivem;
--   3. quem não é dono, admin nem da carteira não muda papel e não lê vínculo alheio;
--   4. o mesmo contato em duas empresas; o vendedor da segunda recebe só os dados comerciais (detalhe em
--      vinculo_acesso_ao_contato.sql); encerrar tira o acesso;
--   5. ninguém apaga vínculo nem troca as pontas; juntar contato leva os vínculos.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'papeis.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'papeis.example.invalid'), updated_at = now();
CREATE FUNCTION pg_temp.entrar(p uuid) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', p, 'role', 'authenticated', 'aal', 'aal1')::text, true);
END $$;
DO $papeis$
DECLARE
  dono uuid := gen_random_uuid();
  estranho uuid := gen_random_uuid();
  vendedor uuid := gen_random_uuid();
  app_vend integer;
  emp uuid := gen_random_uuid();
  emp2 uuid := gen_random_uuid();
  cont uuid := gen_random_uuid();
  cont_dup uuid := gen_random_uuid();
  vinc uuid;
  res jsonb;
  n integer;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (dono, dono || '@papeis.example.invalid', '{"first_name":"Prova","last_name":"Dono"}'),
    (estranho, estranho || '@papeis.example.invalid', '{"first_name":"Prova","last_name":"Estranho"}'),
    (vendedor, vendedor || '@papeis.example.invalid', '{"first_name":"Prova","last_name":"Vendedor"}');
  SELECT coalesce(max(id), 0) + 900001 INTO app_vend FROM public.users;
  INSERT INTO public.users(id, name) VALUES (app_vend, 'Prova papeis vendedor');
  INSERT INTO public.profiles(id, email, is_active) SELECT u.id, u.email, true FROM auth.users u WHERE u.id = vendedor
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  UPDATE public.profiles SET equipe_user_id = app_vend WHERE id = vendedor;
  INSERT INTO public.user_roles(user_id, role) VALUES (vendedor, 'salesperson') ON CONFLICT DO NOTHING;

  -- 1. marcadores
  INSERT INTO public.companies(id, nome_crm, user_id, is_customer) VALUES (emp, 'Prova papeis A', dono, true);
  INSERT INTO public.companies(id, nome_crm, user_id) VALUES (emp2, 'Prova papeis B', dono);
  UPDATE public.companies SET is_carrier = true WHERE id = emp;
  SELECT count(*) INTO n FROM public.company_roles WHERE company_id = emp AND encerrado_em IS NULL AND papel IN ('cliente', 'transportadora');
  IF n <> 2 THEN RAISE EXCEPTION 'marcadores não abriram os dois papéis (%)', n; END IF;
  UPDATE public.companies SET is_carrier = false WHERE id = emp;
  IF NOT EXISTS (SELECT 1 FROM public.company_roles WHERE company_id = emp AND papel = 'transportadora' AND encerrado_em IS NOT NULL) THEN
    RAISE EXCEPTION 'desligar o marcador não encerrou o papel, ou apagou';
  END IF;

  -- 2. tela
  PERFORM pg_temp.entrar(dono);
  EXECUTE 'SET LOCAL ROLE authenticated';
  res := public.empresa_papel_definir(emp, 'prestador', true);
  IF res->>'status' <> 'success' THEN RAISE EXCEPTION 'dono não ligou prestador: %', res; END IF;
  res := public.empresa_papel_definir(emp, 'parceiro', true);
  res := public.empresa_papel_definir(emp, 'fornecedor', true, 'revenda');
  IF res->'papeis' <> '["cliente", "fornecedor", "parceiro", "prestador"]'::jsonb THEN
    RAISE EXCEPTION 'papéis abertos errados: %', res;
  END IF;
  res := public.empresa_papel_definir(emp, 'fornecedor', false);
  IF NOT (SELECT is_supplier AND is_customer FROM public.companies WHERE id = emp) THEN
    RAISE EXCEPTION 'encerrar fornecedor com prestador aberto desligou o marcador';
  END IF;
  res := public.empresa_papel_definir(emp, 'prestador', false);
  IF (SELECT is_supplier FROM public.companies WHERE id = emp) THEN RAISE EXCEPTION 'marcador de fornecedor ficou ligado'; END IF;
  IF public.empresa_papel_definir(emp, 'cliente', true, 'revenda')->>'code' <> 'SUBTIPO_INVALIDO'
     OR public.empresa_papel_definir(emp, 'diretor', true)->>'code' <> 'PAPEL_INVALIDO' THEN
    RAISE EXCEPTION 'papel ou tipo inválido foi aceito';
  END IF;
  BEGIN
    DELETE FROM public.company_roles WHERE company_id = emp;
    RAISE EXCEPTION 'usuário apagou papel';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.company_roles SET papel = 'parceiro' WHERE company_id = emp AND papel = 'cliente' AND encerrado_em IS NULL;
    RAISE EXCEPTION 'histórico de papel foi reescrito';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';

  -- 4. contato em duas empresas
  INSERT INTO public.contacts(id, user_id, first_name, company_id) VALUES (cont, dono, 'Prova Vinculo', emp), (cont_dup, dono, 'Prova Repetido', emp);
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (emp2, app_vend);
  PERFORM pg_temp.entrar(vendedor);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF EXISTS (SELECT 1 FROM public.contacts WHERE id = cont) THEN RAISE EXCEPTION 'vendedor já via o contato antes do vínculo'; END IF;
  BEGIN
    INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by) VALUES ('contact', cont, 'company', emp2, 'buyer', vendedor);
    RAISE EXCEPTION 'vendedor se ligou a contato que não enxerga';
  EXCEPTION WHEN insufficient_privilege OR raise_exception THEN
    IF SQLERRM = 'vendedor se ligou a contato que não enxerga' THEN RAISE; END IF;
  END;
  EXECUTE 'RESET ROLE';
  PERFORM pg_temp.entrar(dono);
  EXECUTE 'SET LOCAL ROLE authenticated';
  INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, metadata, created_by)
  VALUES ('contact', cont, 'company', emp2, 'buyer', '{"cargo":"Compras"}', dono) RETURNING id INTO vinc;
  SELECT count(*) INTO n FROM public.contato_empresas(cont);
  IF n <> 2 THEN RAISE EXCEPTION 'contato deveria estar em 2 empresas (%)', n; END IF;
  BEGIN
    UPDATE public.entity_relationships SET to_id = emp WHERE id = vinc;
    RAISE EXCEPTION 'pontas do vínculo mudaram';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.entity_relationships WHERE id = vinc;
    RAISE EXCEPTION 'vínculo foi apagado';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  EXECUTE 'RESET ROLE';
  PERFORM pg_temp.entrar(vendedor);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF EXISTS (SELECT 1 FROM public.contacts WHERE id = cont) THEN RAISE EXCEPTION 'vínculo abriu a linha do contato'; END IF;
  IF (SELECT count(*) FROM public.empresa_contatos_vinculados(emp2) WHERE contact_id = cont AND cargo = 'Compras') <> 1 THEN
    RAISE EXCEPTION 'vendedor da segunda empresa não recebe o contato ligado';
  END IF;
  UPDATE public.contacts SET first_name = 'x' WHERE id = cont;
  GET DIAGNOSTICS n = ROW_COUNT;
  IF n <> 0 THEN RAISE EXCEPTION 'vínculo deu direito de alterar o contato'; END IF;
  EXECUTE 'RESET ROLE';

  -- 3. estranho
  PERFORM pg_temp.entrar(estranho);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF public.empresa_papel_definir(emp, 'parceiro', false)->>'status' <> 'error' THEN RAISE EXCEPTION 'estranho mudou papel'; END IF;
  SELECT count(*) INTO n FROM public.entity_relationships WHERE id = vinc;
  IF n <> 0 OR EXISTS (SELECT 1 FROM public.company_roles WHERE company_id = emp) THEN RAISE EXCEPTION 'estranho leu vínculo ou papel'; END IF;
  EXECUTE 'RESET ROLE';

  -- encerrar tira o acesso; reabrir é outra linha
  UPDATE public.entity_relationships SET ended_at = current_date WHERE id = vinc;
  PERFORM pg_temp.entrar(vendedor);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF EXISTS (SELECT 1 FROM public.empresa_contatos_vinculados(emp2)) THEN RAISE EXCEPTION 'vínculo encerrado continuou dando acesso'; END IF;
  EXECUTE 'RESET ROLE';

  -- 5. contato repetido leva o vínculo
  PERFORM pg_temp.entrar(dono);
  EXECUTE 'SET LOCAL ROLE authenticated';
  INSERT INTO public.entity_relationships(from_type, from_id, to_type, to_id, role, created_by)
  VALUES ('contact', cont_dup, 'company', emp2, 'buyer', dono);
  EXECUTE 'RESET ROLE';
  UPDATE public.contacts SET deleted_at = now(), is_duplicate = true, duplicate_of = cont WHERE id = cont_dup;
  IF NOT EXISTS (SELECT 1 FROM public.entity_relationships WHERE from_id = cont AND to_id = emp2 AND ended_at IS NULL) THEN
    RAISE EXCEPTION 'juntar contato perdeu o vínculo';
  END IF;
END;
$papeis$;
SELECT 'empresa_papeis_e_vinculos: OK' AS result;
ROLLBACK;
