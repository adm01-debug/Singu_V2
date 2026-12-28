-- Issue #224 — prova negativa: sem a migration 20261227200000 o contato criado
-- por upsert_company_from_champion nasce sem full_name (a coluna gerada depende
-- do gatilho singu_contacts_full_name_espelho, que aquela migration registra).
-- No banco do gate a correcao ja esta aplicada, entao o resultado esperado aqui
-- e SKIP: prova. Ela vale no banco de prova montado sem a migration.
\set ON_ERROR_STOP on

BEGIN;

DO $neg$
DECLARE
  v_vend uuid;
  v_bi   int;
  v_nome text := 'Empresa Neg 224 ' || floor(random() * 1e9)::bigint;
  v_emp  uuid;
  v_qtd  int;
BEGIN
  IF to_regprocedure('public.singu_contacts_full_name_espelho()') IS NOT NULL THEN
    RAISE NOTICE 'SKIP: prova #224 - correcao da #224 presente, prova negativa nao se aplica';
    RETURN;
  END IF;

  SELECT coalesce(max(id), 0) + 1 INTO v_bi FROM public.users;
  INSERT INTO public.users (id, name, email, is_vendedor)
  VALUES (v_bi, '224 Vendedor Negativo', 'vendedor.neg.224@teste.invalid', true);
  SELECT p.id INTO v_vend FROM public.profiles p
   WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
   ORDER BY p.id LIMIT 1;
  UPDATE public.profiles SET bitrix_user_id = v_bi WHERE id = v_vend;

  INSERT INTO public.companies (nome_crm, is_customer)
  VALUES (v_nome, true) RETURNING id INTO v_emp;

  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', v_vend::text, 'role', 'authenticated')::text, true);
  PERFORM set_config('role', 'authenticated', true);

  SELECT count(*) INTO v_qtd FROM public.contacts WHERE company_id = v_emp;
  IF v_qtd <> 0 THEN
    RAISE EXCEPTION 'prova #224: contato ja existia (% linhas) antes do upsert', v_qtd;
  END IF;

  PERFORM public.upsert_company_from_champion(
    v_nome, 'Ana Neg', 'ana.neg@teste.invalid');

  IF EXISTS (SELECT 1 FROM public.contacts c JOIN public.companies e ON e.id = c.company_id
              WHERE e.nome_crm = v_nome AND coalesce(c.full_name, '') <> '') THEN
    RAISE EXCEPTION 'prova #224: contato nasceu com full_name mesmo sem a correcao';
  END IF;
  RAISE NOTICE 'Caso 5 OK: sem a migration o contato nasce sem full_name (defeito reproduzido)';
END
$neg$;

ROLLBACK;