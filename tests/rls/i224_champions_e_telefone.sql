-- Issue #224 — prova dos dois defeitos, com SET ROLE authenticated.
--  (1) upsert_company_from_champion cria contato novo sem gravar em full_name
--      (coluna gerada) e reaproveita o contato existente sem duplicar.
--  (2) o vendedor com a empresa na carteira consegue marcar o telefone como
--      "numero da empresa"; quem NAO tem a carteira continua barrado.
\set ON_ERROR_STOP on

BEGIN;

DO $prepara$
DECLARE
  v_vend uuid;
  v_intr uuid;
  v_bi   int;
  v_bj   int;
BEGIN
  -- usuarios de app (fn_usuario_app_id le profiles.bitrix_user_id, que aponta
  -- para public.users). Cria dois se o banco de prova nao tiver.
  SELECT coalesce(max(id), 0) + 1 INTO v_bi FROM public.users;
  v_bj := v_bi + 1;
  INSERT INTO public.users (id, name, email, is_vendedor)
  VALUES (v_bi, '224 Vendedor', 'vendedor.224@teste.invalid', true),
         (v_bj, '224 Terceiro', 'terceiro.224@teste.invalid', false);

  -- dois perfis com login app
  SELECT p.id INTO v_vend FROM public.profiles p
   WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
   ORDER BY p.id LIMIT 1;
  SELECT p.id INTO v_intr FROM public.profiles p
   WHERE p.id <> v_vend
     AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
   ORDER BY p.id LIMIT 1;

  IF v_vend IS NULL OR v_intr IS NULL THEN
    RAISE EXCEPTION 'precisa de 2 perfis com login no banco de prova';
  END IF;

  UPDATE public.profiles SET bitrix_user_id = v_bi WHERE id = v_vend;
  UPDATE public.profiles SET bitrix_user_id = v_bj WHERE id = v_intr;

  PERFORM set_config('t224.vendedor', v_vend::text, true);
  PERFORM set_config('t224.intruso',  v_intr::text, true);
END
$prepara$;

-- ------------------------------------------------------------- (1) Champions
DO $champions$
DECLARE
  v_suf  text := floor(random() * 1e9)::bigint::text;
  v_nome text := 'Empresa Teste 224 ' || v_suf;
  v_emp  uuid;
  v_emp2 uuid;
  v_qtd  int;
  v_nome_contato text;
  v_erro text;
BEGIN
  PERFORM set_config('role', 'service_role', true);
  v_emp := public.upsert_company_from_champion(
             v_nome, 'Maria Eduarda Souza', 'maria.' || v_suf || '@teste.invalid',
             '11999990001');
  PERFORM set_config('role', 'none', true);
  RESET ROLE;

  SELECT count(*) INTO v_qtd
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_qtd <> 1 THEN
    RAISE EXCEPTION 'Caso 1: esperava 1 contato novo, achei %', v_qtd;
  END IF;

  SELECT full_name INTO v_nome_contato
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_nome_contato IS DISTINCT FROM 'Maria Eduarda Souza' THEN
    RAISE EXCEPTION 'Caso 1: full_name gerado saiu "%"', v_nome_contato;
  END IF;
  RAISE NOTICE 'Caso 1 OK: contato novo criado, full_name gerado = %', v_nome_contato;

  PERFORM set_config('role', 'service_role', true);
  v_emp2 := public.upsert_company_from_champion(
              v_nome, NULL, 'maria.' || v_suf || '@teste.invalid');
  PERFORM set_config('role', 'none', true);
  RESET ROLE;

  SELECT count(*) INTO v_qtd
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_emp2 <> v_emp OR v_qtd <> 1 THEN
    RAISE EXCEPTION 'Caso 2: reexecucao duplicou (empresa % -> %, % contatos)', v_emp, v_emp2, v_qtd;
  END IF;
  RAISE NOTICE 'Caso 2 OK: reexecucao idempotente, ainda 1 contato';
END
$champions$;

-- ------------------------------------------- (2) vendedor da carteira marca
DO $telefone$
DECLARE
  v_vend    uuid := current_setting('t224.vendedor')::uuid;
  v_intr    uuid := current_setting('t224.intruso')::uuid;
  v_suf     text := floor(random() * 1e9)::bigint::text;
  v_emp     uuid;
  v_contato uuid;
  v_fone    uuid;
  v_marcou  boolean;
  v_vend_app int;
BEGIN
  SELECT bitrix_user_id INTO v_vend_app FROM public.profiles WHERE id = v_vend;
  -- Montagem do cenario roda em replica (equivalente a um seed): criar empresa,
  -- contato e telefone nao e o que se esta medindo aqui. O modo volta a origin
  -- ANTES de qualquer SET ROLE, porque "SET LOCAL ROLE" com replica ligado
  -- derruba a visibilidade das linhas e faz o teste medir a coisa errada.
  SET LOCAL session_replication_role = 'replica';

  -- O contato pertence ao intruso; o vendedor so alcanca pela carteira.
  INSERT INTO public.companies (nome_crm, is_customer)
  VALUES ('Empresa Carteira 224 ' || v_suf, true)
  RETURNING id INTO v_emp;

  INSERT INTO public.contacts (user_id, company_id, first_name, last_name)
  VALUES (v_intr, v_emp, 'Joao', 'Carteira') RETURNING id INTO v_contato;

  INSERT INTO public.contact_phones (contact_id, phone_type, numero, numero_normalizado)
  VALUES (v_contato, 'celular_corporativo', '11977770001', '+5511977770001') RETURNING id INTO v_fone;

  INSERT INTO public.customers (company_id, vendedor_id)
  VALUES (v_emp, v_vend_app);
  SET LOCAL session_replication_role = 'origin';

  -- identidade do VENDEDOR
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_vend::text, 'role', 'authenticated')::text, true);
  PERFORM set_config('role', 'authenticated', true);

  IF NOT (v_emp IN (SELECT public.fn_carteira_minhas_empresas())) THEN
    RAISE EXCEPTION 'Caso 3: a carteira do vendedor nao enxerga a empresa';
  END IF;

  UPDATE public.contact_phones SET numero_da_empresa = true WHERE id = v_fone
  ;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Caso 3: vendedor da carteira nao alcancou o telefone (RLS)';
  END IF;
  RESET ROLE;
  PERFORM set_config('role', 'none', true);

  SELECT numero_da_empresa INTO v_marcou FROM public.contact_phones WHERE id = v_fone;
  IF NOT coalesce(v_marcou, false) THEN
    RAISE EXCEPTION 'Caso 3: numero_da_empresa nao foi marcado pelo vendedor';
  END IF;
  RAISE NOTICE 'Caso 3 OK: vendedor da carteira marcou numero_da_empresa';
END
$telefone$;

-- ------------------------------------- (3) quem nao e da carteira e barrado
DO $intruso$
-- O telefone do caso 3 pertence a um contato do proprio intruso (forcado de
-- proposito). Ser dono e uma das vias legitimas do guard, entao o Caso 4 monta
-- um cenario proprio: contato do VENDEDOR, intruso sem carteira e sem posse.
DECLARE
  v_intr    uuid := current_setting('t224.intruso')::uuid;
  v_vend    uuid := current_setting('t224.vendedor')::uuid;
  v_suf     text := floor(random() * 1e9)::bigint::text;
  v_emp     uuid;
  v_contato uuid;
  v_fone    uuid;
  v_qtd     int;
  v_erro    text;
  v_marcou  boolean;
BEGIN
  SET LOCAL session_replication_role = 'replica';
  INSERT INTO public.companies (nome_crm, is_customer)
  VALUES ('Empresa Intruso 224 ' || v_suf, true) RETURNING id INTO v_emp;
  INSERT INTO public.contacts (user_id, company_id, first_name, last_name)
  VALUES (v_vend, v_emp, 'Maria', 'Dona') RETURNING id INTO v_contato;
  INSERT INTO public.contact_phones (contact_id, phone_type, numero, numero_normalizado)
  VALUES (v_contato, 'celular_corporativo', '11977770002', '+5511977770002')
  RETURNING id INTO v_fone;
  SET LOCAL session_replication_role = 'origin';

  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_intr::text, 'role', 'authenticated')::text, true);
  PERFORM set_config('role', 'authenticated', true);

  v_qtd := NULL;
  BEGIN
    UPDATE public.contact_phones SET numero_da_empresa = true WHERE id = v_fone;
    GET DIAGNOSTICS v_qtd = ROW_COUNT;
  EXCEPTION WHEN insufficient_privilege THEN
    v_erro := '42501';
  END;
  RESET ROLE;
  PERFORM set_config('role', 'none', true);

  IF v_qtd IS NULL THEN
    RAISE EXCEPTION 'Caso 4: UPDATE estourou erro inesperado: %', v_erro;
  END IF;
  -- A RLS ja esconde a linha de quem nao e dono, entao o barramento esperado
  -- aqui e 0 linhas afetadas, nao o erro 42501 do guard.
  IF v_qtd <> 0 THEN
    RAISE EXCEPTION 'Caso 4: terceiro sem carteira marcou o telefone alheio (% linha(s))', v_qtd;
  END IF;
  SELECT numero_da_empresa INTO v_qtd FROM public.contact_phones WHERE id = v_fone;
  IF coalesce(v_qtd::boolean, false) THEN
    RAISE EXCEPTION 'Caso 4: numero_da_empresa ficou marcado mesmo sem permissao';
  END IF;
  RAISE NOTICE 'Caso 4 OK: terceiro sem carteira nao alterou o telefone do vendedor';
END
$intruso$;

ROLLBACK;
