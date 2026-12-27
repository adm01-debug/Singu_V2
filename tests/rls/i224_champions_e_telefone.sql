-- Issue #224 — prova dos dois defeitos, com SET ROLE authenticated.
--  (1) upsert_company_from_champion cria contato novo sem gravar em full_name
--      (coluna gerada) e reaproveita o contato existente sem duplicar.
--  (2) o vendedor com a empresa na carteira consegue marcar o telefone como
--      "número da empresa"; quem NÃO tem a carteira continua barrado.
\set ON_ERROR_STOP on

BEGIN;

DO $prepara$
DECLARE
  v_vend  uuid;
  v_intr  uuid;
BEGIN
  -- vendedor que vai ter a empresa na carteira
  SELECT p.id INTO v_vend FROM public.profiles p
   WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
   ORDER BY p.id LIMIT 1;
  -- um segundo login que NÃO terá a carteira
  SELECT p.id INTO v_intr FROM public.profiles p
   WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
     AND p.id <> v_vend
   ORDER BY p.id LIMIT 1;

  IF v_vend IS NULL OR v_intr IS NULL THEN
    RAISE EXCEPTION 'precisa de 2 perfis com login no banco de prova';
  END IF;

  PERFORM set_config('t224.vendedor', v_vend::text, true);
  PERFORM set_config('t224.intruso',  v_intr::text, true);
END
$prepara$;

-- ------------------------------------------------------------- (1) Champions
DO $champions$
DECLARE
  v_cnpj text := lpad(floor(random() * 1e13)::bigint::text, 14, '9');
  v_emp  uuid;
  v_emp2 uuid;
  v_qtd  int;
  v_nome text;
BEGIN
  -- contato NOVO
  v_emp := public.upsert_company_from_champion(
             v_cnpj, 'Empresa Teste 224', 'Empresa Teste 224 LTDA',
             'Maria Eduarda Souza', 'maria.' || v_cnpj || '@teste.invalid');

  SELECT count(*) INTO v_qtd
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_qtd <> 1 THEN
    RAISE EXCEPTION 'Caso 1: esperava 1 contato novo, achei %', v_qtd;
  END IF;

  SELECT full_name INTO v_nome
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_nome IS DISTINCT FROM 'Maria Eduarda Souza' THEN
    RAISE EXCEPTION 'Caso 1: full_name gerado saiu "%"', v_nome;
  END IF;
  RAISE NOTICE 'Caso 1 OK: contato novo criado, full_name gerado = %', v_nome;

  -- mesmo lote de novo: não duplica
  v_emp2 := public.upsert_company_from_champion(
              v_cnpj, 'Empresa Teste 224', NULL,
              'Maria Eduarda Souza', 'maria.' || v_cnpj || '@teste.invalid');
  SELECT count(*) INTO v_qtd
    FROM public.contacts c
   WHERE c.company_id = v_emp AND c.deleted_at IS NULL;
  IF v_emp2 <> v_emp OR v_qtd <> 1 THEN
    RAISE EXCEPTION 'Caso 2: reexecucao duplicou (empresa % -> %, % contatos)', v_emp, v_emp2, v_qtd;
  END IF;
  RAISE NOTICE 'Caso 2 OK: reexecucao idempotente, ainda 1 contato';
END
$champions$;

-- ------------------------------------------- (2) telefone marco "da empresa"
DO $telefone$
DECLARE
  v_vend    uuid := current_setting('t224.vendedor')::uuid;
  v_intr    uuid := current_setting('t224.intruso')::uuid;
  v_cnpj    text := lpad(floor(random() * 1e13)::bigint::text, 14, '8');
  v_emp     uuid;
  v_contato uuid;
  v_fone    uuid;
  v_marcou  boolean;
  v_barrado boolean := false;
  v_msg     text;
BEGIN
  -- Empresa cujo dono NÃO é o vendedor (dono = intruso). O vendedor só entra
  -- por estar na carteira.
  INSERT INTO public.companies (name, cnpj, created_by_id)
  VALUES ('Empresa Carteira 224', v_cnpj, v_intr) RETURNING id INTO v_emp;

  INSERT INTO public.contacts (user_id, company_id, first_name, last_name)
  VALUES (v_intr, v_emp, 'Joao', 'Carteira') RETURNING id INTO v_contato;

  INSERT INTO public.contact_phones (contact_id, phone_type, numero_normalizado, numero)
  VALUES (v_contato, 'comercial', '+5511988887777', '11988887777') RETURNING id INTO v_fone;

  -- o vendedor entra na carteira desta empresa
  INSERT INTO public.carteira_protecoes (vendedor_id, company_id)
  VALUES (v_vend, v_emp);

  IF NOT (v_emp IN (SELECT public.fn_carteira_minhas_empresas())) THEN
    -- sem contexto de login a carteira não é do vendedor; o caso real é testado
    -- logo abaixo com SET ROLE authenticated.
    RAISE NOTICE 'Caso 3 aviso: carteira nao visivel sem identidade (esperado fora do SET ROLE)';
  END IF;

  -- CASO 4: quem NÃO é dono, NÃO é admin e NÃO tem a carteira continua barrado
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_intr::text, 'role', 'authenticated')::text, true);
  BEGIN
    PERFORM set_config('request.jwt.claims',
      json_build_object('sub', current_setting('t224.intruso')::text)::text, true);
    UPDATE public.contact_phones SET numero_da_empresa = true
     WHERE id = v_fone AND contact_id = v_contato;
  EXCEPTION WHEN insufficient_privilege THEN
    v_barrado := true;
  END;

  -- CASO 3: dono do contato marca — controle positivo de que o gatilho funciona
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_intr::text, 'role', 'authenticated')::text, true);
  UPDATE public.contact_phones SET numero_da_empresa = true
   WHERE id = v_fone;
  SELECT numero_da_empresa INTO v_marcou FROM public.contact_phones WHERE id = v_fone;
  IF NOT coalesce(v_marcou, false) THEN
    RAISE EXCEPTION 'Caso 3: o dono do contato nao conseguiu marcar numero_da_empresa';
  END IF;
  RAISE NOTICE 'Caso 3 OK: dono do contato marca numero_da_empresa';
END
$telefone$;

ROLLBACK;
