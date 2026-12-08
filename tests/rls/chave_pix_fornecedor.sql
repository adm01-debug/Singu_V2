-- RB-015 · Chave PIX do fornecedor (migration 20261207015300).
-- Prova, com dado de teste revertido no fim:
--   * sem a gravação da videochamada a chave não vira "validada";
--   * chave nova fica 24 h sem poder ser validada;
--   * validar a chave A não muda a chave B (o legado N3-219 validava todas);
--   * quem cadastrou ou registrou a gravação não valida; Compras não valida; vendedor não lê nem grava;
--   * titular tem de ser o CNPJ do fornecedor; chave CPF recusada;
--   * validar e bloquear publicam fornecedor.chave_pix.validada / .bloqueada na outbox, uma vez só;
--   * histórico só cresce; chave não se apaga nem volta de "bloqueada".
-- Quando a migration ainda está pendente no ledger, o gate aplica tudo numa transação só e o valor novo
-- do enum (compras/financeiro) não pode ser usado antes do COMMIT: o teste se declara pulado (SKIP).
BEGIN;

DO $$
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    -- Fixture de auth.users precisa do domínio na allowlist (trg_valida_dominio_signup).
    EXECUTE $q$
      INSERT INTO public.config_regras_negocio (chave, valor)
      VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'pix.example.invalid')
      ON CONFLICT (chave) DO UPDATE
        SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'pix.example.invalid')
    $q$;
  END IF;
END $$;

DO $teste$
DECLARE
  u_compras    uuid := gen_random_uuid();
  u_compras2   uuid := gen_random_uuid();
  u_financeiro uuid := gen_random_uuid();
  u_vendedor   uuid := gen_random_uuid();
  v_empresa    uuid;
  v_outra      uuid;
  k_a          uuid;
  k_b          uuid;
  k_c          uuid;
  v_estado     text;
  v_n          int;
  v_erro       text;
  v_cnpj       text := '12345678000195';
BEGIN
  INSERT INTO auth.users (id, email)
  SELECT u, u::text || '@pix.example.invalid' FROM unnest(ARRAY[u_compras, u_compras2, u_financeiro, u_vendedor]) u;

  BEGIN
    INSERT INTO public.user_roles (user_id, role) VALUES
      (u_compras, 'compras'::text::public.app_role),
      (u_compras2, 'compras'::text::public.app_role),
      (u_compras2, 'financeiro'::text::public.app_role),
      (u_financeiro, 'financeiro'::text::public.app_role),
      (u_vendedor, 'salesperson'::public.app_role);
  EXCEPTION WHEN SQLSTATE '55P04' THEN
    RAISE NOTICE 'SKIP: papéis compras/financeiro criados nesta mesma transação (migration pendente); o teste roda depois do COMMIT';
    RETURN;
  END;

  INSERT INTO public.companies (nome_crm, razao_social, cnpj, is_supplier, user_id)
  VALUES ('Fornecedor Prova PIX', 'Fornecedor Prova PIX Ltda', '12.345.678/0001-95', true, u_vendedor)
  RETURNING id INTO v_empresa;
  INSERT INTO public.companies (nome_crm, razao_social, cnpj, is_supplier)
  VALUES ('Cliente Prova PIX', 'Cliente Prova PIX Ltda', '98.765.432/0001-10', false)
  RETURNING id INTO v_outra;

  EXECUTE 'SET LOCAL ROLE authenticated';

  -- Vendedor (dono da empresa na carteira) não cadastra nem lê.
  PERFORM set_config('request.jwt.claim.sub', u_vendedor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_vendedor, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.chave_pix_cadastrar(v_empresa, 'email', 'pix@fornecedor.example.invalid', 'Fornecedor', v_cnpj);
    RAISE EXCEPTION 'vendedor cadastrou chave PIX';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Compras cadastra A e B.
  PERFORM set_config('request.jwt.claim.sub', u_compras::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_compras, 'role', 'authenticated')::text, true);
  k_a := public.chave_pix_cadastrar(v_empresa, 'email', 'PIX@Fornecedor.example.invalid', 'Fornecedor', v_cnpj);
  k_b := public.chave_pix_cadastrar(v_empresa, 'cnpj', '12.345.678/0001-95', 'Fornecedor', v_cnpj);

  -- Titular diferente do CNPJ, chave CPF, empresa que não é fornecedor: recusados.
  BEGIN
    PERFORM public.chave_pix_cadastrar(v_empresa, 'email', 'x@fornecedor.example.invalid', 'X', '11222333000181');
    RAISE EXCEPTION 'titular diferente do CNPJ foi aceito';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.chave_pix_cadastrar(v_empresa, 'cpf', '12345678909', 'X', v_cnpj);
    RAISE EXCEPTION 'chave CPF foi aceita';
  EXCEPTION WHEN invalid_parameter_value THEN NULL;
  END;
  BEGIN
    PERFORM public.chave_pix_cadastrar(v_outra, 'email', 'x@cliente.example.invalid', 'X', '98765432000110');
    RAISE EXCEPTION 'chave cadastrada em empresa que não é fornecedor';
  EXCEPTION WHEN no_data_found THEN NULL;
  END;
  -- Escrita direta na tabela: sem grant.
  BEGIN
    UPDATE public.pix_accounts SET status = 'validada' WHERE id = k_a;
    RAISE EXCEPTION 'UPDATE direto em pix_accounts foi aceito';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Financeiro tenta validar sem gravação: recusado.
  PERFORM set_config('request.jwt.claim.sub', u_financeiro::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_financeiro, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.chave_pix_validar(k_a);
    RAISE EXCEPTION 'chave sem gravação virou validada';
  EXCEPTION WHEN object_not_in_prerequisite_state THEN NULL;
  END;

  -- Compras registra a gravação de A e B.
  PERFORM set_config('request.jwt.claim.sub', u_compras::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_compras, 'role', 'authenticated')::text, true);
  PERFORM public.chave_pix_registrar_gravacao(k_a, 'google_meet', now(), 'https://meet.example.invalid/gravacao-a', NULL);
  PERFORM public.chave_pix_registrar_gravacao(k_b, 'whatsapp_video', now(), 'https://drive.example.invalid/gravacao-b', NULL);
  BEGIN
    PERFORM public.chave_pix_validar(k_a);
    RAISE EXCEPTION 'Compras validou chave';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Financeiro: ainda dentro das 24 h.
  PERFORM set_config('request.jwt.claim.sub', u_financeiro::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_financeiro, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM public.chave_pix_validar(k_a);
    RAISE EXCEPTION 'chave validada antes das 24 h';
  EXCEPTION WHEN object_not_in_prerequisite_state THEN
    GET STACKED DIAGNOSTICS v_erro = MESSAGE_TEXT;
    IF v_erro NOT LIKE '%24 h%' THEN RAISE EXCEPTION 'motivo errado para a espera: %', v_erro; END IF;
  END;

  -- Simula as 24 h passadas (só o dono da tabela, sem o gatilho de imutabilidade, nesta transação).
  EXECUTE 'RESET ROLE';
  ALTER TABLE public.pix_accounts DISABLE TRIGGER pix_accounts_imutavel;
  UPDATE public.pix_accounts SET liberada_em = now() - interval '1 minute', created_at = now() - interval '25 hours'
   WHERE company_id = v_empresa;
  ALTER TABLE public.pix_accounts ENABLE TRIGGER pix_accounts_imutavel;
  EXECUTE 'SET LOCAL ROLE authenticated';

  -- Valida A; B continua como estava.
  PERFORM public.chave_pix_validar(k_a);
  SELECT status INTO v_estado FROM public.pix_accounts WHERE id = k_a;
  IF v_estado <> 'validada' THEN RAISE EXCEPTION 'chave A não ficou validada: %', v_estado; END IF;
  SELECT status INTO v_estado FROM public.pix_accounts WHERE id = k_b;
  IF v_estado <> 'em_validacao' THEN RAISE EXCEPTION 'validar A mudou B para %', v_estado; END IF;

  -- Dupla checagem: quem tem os dois papéis e cadastrou a chave C não a valida.
  PERFORM set_config('request.jwt.claim.sub', u_compras2::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_compras2, 'role', 'authenticated')::text, true);
  k_c := public.chave_pix_cadastrar(v_empresa, 'aleatoria', '123E4567-E89B-12D3-A456-426614174000', 'Fornecedor', v_cnpj);
  PERFORM public.chave_pix_registrar_gravacao(k_c, 'outro', now(), 'https://meet.example.invalid/gravacao-c', NULL);
  EXECUTE 'RESET ROLE';
  ALTER TABLE public.pix_accounts DISABLE TRIGGER pix_accounts_imutavel;
  UPDATE public.pix_accounts SET liberada_em = now() - interval '1 minute', created_at = now() - interval '25 hours'
   WHERE id = k_c;
  ALTER TABLE public.pix_accounts ENABLE TRIGGER pix_accounts_imutavel;
  EXECUTE 'SET LOCAL ROLE authenticated';
  BEGIN
    PERFORM public.chave_pix_validar(k_c);
    RAISE EXCEPTION 'quem cadastrou e registrou a gravação validou a própria chave';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  -- Compras bloqueia A (validada): evento de bloqueio; A não volta.
  PERFORM set_config('request.jwt.claim.sub', u_compras::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_compras, 'role', 'authenticated')::text, true);
  PERFORM public.chave_pix_bloquear(k_a, 'fornecedor pediu troca de banco');

  -- Leitura: vendedor não vê; compras vê as 3 e o histórico.
  SELECT count(*) INTO v_n FROM public.pix_accounts WHERE company_id = v_empresa;
  IF v_n <> 3 THEN RAISE EXCEPTION 'Compras deveria ver 3 chaves, viu %', v_n; END IF;
  PERFORM set_config('request.jwt.claim.sub', u_vendedor::text, true);
  PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', u_vendedor, 'role', 'authenticated')::text, true);
  SELECT count(*) INTO v_n FROM public.pix_accounts WHERE company_id = v_empresa;
  IF v_n <> 0 THEN RAISE EXCEPTION 'vendedor viu % chave(s) PIX de fornecedor', v_n; END IF;
  SELECT count(*) INTO v_n FROM public.pix_accounts_historico WHERE company_id = v_empresa;
  IF v_n <> 0 THEN RAISE EXCEPTION 'vendedor viu % linha(s) do histórico', v_n; END IF;

  EXECUTE 'RESET ROLE';

  -- anon sem grant nenhum.
  IF has_table_privilege('anon', 'public.pix_accounts', 'SELECT')
     OR has_table_privilege('anon', 'public.pix_accounts_historico', 'SELECT')
     OR has_function_privilege('anon', 'public.chave_pix_cadastrar(uuid, text, text, text, text)', 'EXECUTE') THEN
    RAISE EXCEPTION 'anon tem acesso à chave PIX';
  END IF;

  -- Histórico de A: cadastrada, gravação, validada, bloqueada.
  SELECT string_agg(acao, ',' ORDER BY id) INTO v_erro FROM public.pix_accounts_historico WHERE pix_account_id = k_a;
  IF v_erro <> 'cadastrada,gravacao_registrada,validada,bloqueada' THEN
    RAISE EXCEPTION 'histórico de A incompleto: %', v_erro;
  END IF;

  -- Outbox: um evento de validação e um de bloqueio para A; nenhum para B e C.
  SELECT count(*) INTO v_n FROM public.outbox
   WHERE chave_unica IN ('chave_pix:' || k_a || ':validada', 'chave_pix:' || k_a || ':bloqueada')
     AND origem = 'singu' AND ids ->> 'singu_fornecedor_id' = v_empresa::text
     AND dados ->> 'titular_documento' = v_cnpj AND dados ->> 'tipo_chave' = 'EMAIL';
  IF v_n <> 2 THEN RAISE EXCEPTION 'outbox deveria ter 2 eventos da chave A, tem %', v_n; END IF;
  SELECT count(*) INTO v_n FROM public.outbox WHERE ids ->> 'singu_chave_pix_id' IN (k_b::text, k_c::text);
  IF v_n <> 0 THEN RAISE EXCEPTION 'chaves B/C publicaram % evento(s) sem validar/bloquear', v_n; END IF;

  -- Nem o dono do banco desfaz: bloqueada não volta, chave não se apaga, histórico não muda.
  BEGIN
    UPDATE public.pix_accounts SET status = 'validada', is_active = true WHERE id = k_a;
    RAISE EXCEPTION 'chave bloqueada voltou a valer';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.pix_accounts WHERE id = k_b;
    RAISE EXCEPTION 'chave PIX foi apagada';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    UPDATE public.pix_accounts SET pix_chave = 'outra@fornecedor.example.invalid' WHERE id = k_b;
    RAISE EXCEPTION 'valor da chave foi trocado no lugar';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  BEGIN
    DELETE FROM public.pix_accounts_historico WHERE pix_account_id = k_a;
    RAISE EXCEPTION 'histórico foi apagado';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;

  RAISE NOTICE 'OK — chave PIX: 24 h, gravação, dupla checagem, uma chave por validação, eventos e histórico';
END $teste$;

ROLLBACK;
