-- Dono de empresa e de contato (migration 20261231144000): só o dono, o administrador com segundo fator ou o servidor passam a outra pessoa.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'dono.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'dono.example.invalid'), updated_at = now();

CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text; n int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
          set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}' ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text END, true);
  IF p_uid IS NULL THEN SET LOCAL ROLE service_role; ELSE SET LOCAL ROLE authenticated; END IF;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  dono uuid := gen_random_uuid(); vend uuid := gen_random_uuid(); outro uuid := gen_random_uuid(); ad uuid := gen_random_uuid(); co uuid; ct uuid; t text; alvo uuid;
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@dono.example.invalid' FROM unnest(ARRAY[dono, vend, outro, ad]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@dono.example.invalid', true FROM unnest(ARRAY[dono, vend, outro, ad]) u ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES (dono, 'salesperson'), (vend, 'salesperson'), (outro, 'salesperson'), (ad, 'admin') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor) VALUES (987680001, 'V', true);
  UPDATE public.profiles SET bitrix_user_id = 987680001 WHERE id = vend;
  INSERT INTO public.companies(nome_crm, user_id) VALUES ('Dono', dono) RETURNING id INTO co;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co, 987680001) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  INSERT INTO public.contacts(user_id, company_id, first_name) VALUES (dono, co, 'Do dono') RETURNING id INTO ct;

  FOREACH t IN ARRAY ARRAY['companies', 'contacts'] LOOP
    alvo := CASE t WHEN 'companies' THEN co ELSE ct END;
    PERFORM pg_temp.confere(t || ': vendedor da carteira edita', pg_temp.como(vend, format('UPDATE public.%I SET notes = ''x'' WHERE id = %L', t, alvo)), '1');
    PERFORM pg_temp.confere(t || ': gravar o mesmo dono não é mudança', pg_temp.como(vend, format('UPDATE public.%I SET user_id = %L WHERE id = %L', t, dono, alvo)), '1');
    PERFORM pg_temp.confere(t || ': vendedor para si', pg_temp.como(vend, format('UPDATE public.%I SET user_id = %L WHERE id = %L', t, vend, alvo)), '42501');
    PERFORM pg_temp.confere(t || ': vendedor para outra pessoa', pg_temp.como(vend, format('UPDATE public.%I SET user_id = %L WHERE id = %L', t, outro, alvo)), '42501');
    PERFORM pg_temp.confere(t || ': vendedor sem dono', pg_temp.como(vend, format('UPDATE public.%I SET user_id = NULL WHERE id = %L', t, alvo)), '42501');
    PERFORM pg_temp.confere(t || ': servidor', pg_temp.como(NULL, format('UPDATE public.%I SET user_id = %L WHERE id = %L', t, vend, alvo)), '1');
    -- agora o vendedor da carteira é o dono: ele passa adiante
    PERFORM pg_temp.confere(t || ': o dono passa', pg_temp.como(vend, format('UPDATE public.%I SET user_id = %L WHERE id = %L', t, dono, alvo)), '1');
  END LOOP;
  -- compartilhado: quem edita não vira dono, e trocar de dono derruba o que o anterior compartilhou, sem apagar
  INSERT INTO public.user_contacts_link(user_id, contact_id, permission, shared_by) VALUES (outro, ct, 'edit', dono);
  PERFORM pg_temp.confere('quem recebeu edita', pg_temp.como(outro, format('UPDATE public.contacts SET notes = ''y'' WHERE id = %L', ct)), '1');
  PERFORM pg_temp.confere('quem recebeu não vira dono', pg_temp.como(outro, format('UPDATE public.contacts SET user_id = %L WHERE id = %L', outro, ct)), '42501');
  INSERT INTO public.companies(nome_crm, user_id) VALUES ('De quem recebeu', outro) RETURNING id INTO alvo;
  INSERT INTO public.users(id, name, is_vendedor) VALUES (987680002, 'O', true);
  UPDATE public.profiles SET bitrix_user_id = 987680002 WHERE id = outro;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (alvo, 987680002) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;
  PERFORM pg_temp.confere('quem recebeu não leva para a própria empresa', pg_temp.como(outro, format('UPDATE public.contacts SET company_id = %L WHERE id = %L', alvo, ct)), '42501');
  PERFORM pg_temp.confere('quem recebeu não solta da empresa', pg_temp.como(outro, format('UPDATE public.contacts SET company_id = NULL WHERE id = %L', ct)), '42501');
  PERFORM pg_temp.confere('quem recebeu não arquiva', pg_temp.como(outro, format('UPDATE public.contacts SET deleted_at = now() WHERE id = %L', ct)), '42501');
  PERFORM pg_temp.confere('o dono troca a empresa', pg_temp.como(dono, format('UPDATE public.contacts SET company_id = NULL WHERE id = %L', ct)), '1');
  PERFORM pg_temp.confere('e devolve', pg_temp.como(dono, format('UPDATE public.contacts SET company_id = %L WHERE id = %L', co, ct)), '1');
  UPDATE public.customers SET vendedor_id = 987680001 WHERE company_id = alvo;  -- agora as duas empresas são da carteira do vendedor
  PERFORM pg_temp.confere('o vendedor da carteira leva entre empresas dele', pg_temp.como(vend, format('UPDATE public.contacts SET company_id = %L WHERE id = %L', alvo, ct)), '1');
  PERFORM pg_temp.confere('o dono traz de volta', pg_temp.como(dono, format('UPDATE public.contacts SET company_id = %L WHERE id = %L', co, ct)), '1');
  UPDATE public.contacts SET user_id = ad WHERE id = ct;
  PERFORM pg_temp.confere('trocou de dono: não vê', pg_temp.como(outro, format('SELECT 1 FROM public.contacts WHERE id = %L', ct)), '0');
  PERFORM pg_temp.confere('trocou de dono: não edita', pg_temp.como(outro, format('UPDATE public.contacts SET notes = ''z'' WHERE id = %L', ct)), '0');
  IF (SELECT count(*) FROM public.user_contacts_link WHERE contact_id = ct) <> 1 THEN RAISE EXCEPTION 'apagou o compartilhamento antigo'; END IF;
  PERFORM pg_temp.confere('compartilhar em nome do dono anterior', pg_temp.como(ad, format('INSERT INTO public.user_contacts_link(user_id, contact_id, permission, shared_by) VALUES (%L, %L, ''edit'', %L)', vend, ct, dono)), '42501');
  PERFORM pg_temp.confere('o dono novo compartilha com a mesma pessoa', pg_temp.como(ad, format('INSERT INTO public.user_contacts_link(user_id, contact_id, permission, shared_by) VALUES (%L, %L, ''view'', %L)', outro, ct, ad)), '1');
  PERFORM pg_temp.confere('e ela vê', pg_temp.como(outro, format('SELECT 1 FROM public.contacts WHERE id = %L', ct)), '1');
  PERFORM pg_temp.confere('sem herdar o "editar" antigo', pg_temp.como(outro, format('UPDATE public.contacts SET notes = ''z'' WHERE id = %L', ct)), '0');
  -- redistribuir a própria carteira continua funcionando pela API
  UPDATE public.companies SET user_id = vend WHERE id = co;
  PERFORM pg_temp.confere('redistribuir a própria', pg_temp.como(vend, format('SELECT public.redistribute_portfolio(%L, ARRAY[%L]::uuid[])', vend, dono)), '1');
  IF (SELECT user_id FROM public.companies WHERE id = co) IS DISTINCT FROM dono THEN RAISE EXCEPTION 'redistribuir a própria carteira parou'; END IF;
  PERFORM pg_temp.confere('administrador sem segundo fator', pg_temp.como(ad, format('UPDATE public.companies SET user_id = %L WHERE id = %L', outro, co), 'aal1'), '42501');
  PERFORM pg_temp.confere('administrador com segundo fator', pg_temp.como(ad, format('UPDATE public.companies SET user_id = %L WHERE id = %L', outro, co)), '1');
END $prova$;
SELECT 'dono_do_cadastro: OK' AS result;
ROLLBACK;
