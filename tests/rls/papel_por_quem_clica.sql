-- Quem pode marcar fornecedor, prestador e transportadora pela tela (sessão igual à da API: papel authenticated e JWT):
-- vendedor da carteira, dono do cadastro e administrador, sem segundo fator; vendedor de fora é recusado e nada muda.
-- A ficha em suppliers/carriers nasce junto, mesmo que quem clica não grave nessas tabelas.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'clica.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'clica.example.invalid'), updated_at = now();
DO $clica$
DECLARE
  q record; p record; emp uuid; r jsonb; n integer;
  ids jsonb := jsonb_build_object('carteira', gen_random_uuid(), 'fora', gen_random_uuid(), 'admin', gen_random_uuid(), 'dono', gen_random_uuid());
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  SELECT value::uuid, key || '@clica.example.invalid', jsonb_build_object('first_name', 'Prova', 'last_name', key) FROM jsonb_each_text(ids);
  INSERT INTO public.profiles(id, email, is_active) SELECT value::uuid, key || '@clica.example.invalid', true FROM jsonb_each_text(ids)
  ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.users(id, name) VALUES (987654331, 'Prova clica carteira'), (987654332, 'Prova clica fora');
  UPDATE public.profiles SET bitrix_user_id = 987654331 WHERE id = (ids->>'carteira')::uuid;
  UPDATE public.profiles SET bitrix_user_id = 987654332 WHERE id = (ids->>'fora')::uuid;
  INSERT INTO public.user_roles(user_id, role) VALUES ((ids->>'carteira')::uuid, 'salesperson'), ((ids->>'fora')::uuid, 'salesperson'), ((ids->>'admin')::uuid, 'admin') ON CONFLICT DO NOTHING;

  FOR q IN SELECT * FROM (VALUES ('carteira', true), ('dono', true), ('admin', true), ('fora', false)) v(quem, pode) LOOP
    FOR p IN SELECT * FROM (VALUES ('fornecedor', 'suppliers'), ('prestador', 'suppliers'), ('transportadora', 'carriers'), ('parceiro', NULL)) v(papel, ficha) LOOP
      emp := gen_random_uuid();
      INSERT INTO public.companies(id, nome_crm, user_id, is_customer) VALUES (emp, 'Prova clica', (ids->>'dono')::uuid, true);
      INSERT INTO public.customers(company_id, vendedor_id) VALUES (emp, 987654331) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
      PERFORM set_config('request.jwt.claim.sub', ids->>q.quem, true);
      PERFORM set_config('request.jwt.claims', jsonb_build_object('sub', ids->>q.quem, 'role', 'authenticated', 'aal', 'aal1')::text, true);
      EXECUTE 'SET LOCAL ROLE authenticated';
      r := public.empresa_papel_definir(emp, p.papel, true);
      EXECUTE 'RESET ROLE';
      IF (r->>'status' = 'success') <> q.pode THEN RAISE EXCEPTION '% marcando %: %', q.quem, p.papel, r; END IF;
      SELECT count(*) INTO n FROM public.company_roles WHERE company_id = emp AND papel = p.papel AND encerrado_em IS NULL;
      IF n <> q.pode::int THEN RAISE EXCEPTION '% marcando %: papel aberto = %', q.quem, p.papel, n; END IF;
      IF p.ficha IS NOT NULL THEN
        EXECUTE format('SELECT count(*) FROM public.%I WHERE company_id = $1', p.ficha) INTO n USING emp;
        IF n <> q.pode::int THEN RAISE EXCEPTION '% marcando %: ficha em % = %', q.quem, p.papel, p.ficha, n; END IF;
      END IF;
      IF NOT (SELECT is_customer FROM public.companies WHERE id = emp) THEN RAISE EXCEPTION '% marcando %: tirou o cliente', q.quem, p.papel; END IF;
    END LOOP;
  END LOOP;
  IF has_function_privilege('authenticated', 'public.trg_fn_sync_company_supplier()', 'EXECUTE')
     OR has_function_privilege('authenticated', 'public.trg_fn_sync_company_carrier()', 'EXECUTE') THEN
    RAISE EXCEPTION 'função de gatilho com EXECUTE para usuário';
  END IF;
END $clica$;
SELECT 'papel_por_quem_clica: OK' AS result;
ROLLBACK;
