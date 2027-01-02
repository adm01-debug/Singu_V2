-- Campos administrados do perfil (migration 20261231141000): a pessoa muda o que é dela; ficha da equipe, situação, e-mail e
-- plano, só o administrador com segundo fator ou o servidor. Cadastro de login novo continua criando o perfil.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'perfil.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'perfil.example.invalid'), updated_at = now();

-- Roda como a pessoa (nulo = servidor); devolve "ok:<linhas>" ou o código do erro.
CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text, p_aal text DEFAULT 'aal2') RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text; n int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
          set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}' ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', p_aal)::text END, true);
  IF p_uid IS NULL THEN SET LOCAL ROLE service_role; ELSE SET LOCAL ROLE authenticated; END IF;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := 'ok:' || n; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); g uuid := gen_random_uuid(); ad uuid := gen_random_uuid(); p uuid; campo text;
BEGIN
  -- login novo: quem cria o perfil é o gatilho do cadastro
  INSERT INTO auth.users(id, email, raw_user_meta_data)
  SELECT u, n || '@perfil.example.invalid', '{"first_name":"Prova","last_name":"Perfil"}' FROM (VALUES (a, 'a'), (b, 'b'), (g, 'g'), (ad, 'ad')) t(u, n);
  IF (SELECT count(*) FROM public.profiles WHERE id IN (a, b, g, ad) AND first_name = 'Prova') <> 4 THEN RAISE EXCEPTION 'o cadastro de login novo parou de criar o perfil'; END IF;
  UPDATE public.profiles SET is_active = true WHERE id IN (a, b, g, ad);
  INSERT INTO public.user_roles(user_id, role) VALUES (a, 'salesperson'), (b, 'salesperson'), (g, 'manager'), (ad, 'admin') ON CONFLICT DO NOTHING;
  INSERT INTO public.users(id, name, is_vendedor) VALUES (987670001, 'A', true), (987670002, 'B', true);
  UPDATE public.profiles SET bitrix_user_id = 987670001 WHERE id = a;
  UPDATE public.profiles SET bitrix_user_id = 987670002 WHERE id = b;

  FOREACH p IN ARRAY ARRAY[a, g] LOOP
    PERFORM pg_temp.confere('nome e preferências', pg_temp.como(p, format('UPDATE public.profiles SET first_name = ''N'', preferences = ''{}'', avatar_url = NULL WHERE id = %L', p)), 'ok:1');
    PERFORM pg_temp.confere('concluir o cadastro', pg_temp.como(p, format('INSERT INTO public.profiles(id, email, first_name) SELECT id, email, ''N'' FROM public.profiles WHERE id = %L ON CONFLICT (id) DO UPDATE SET email = EXCLUDED.email, first_name = EXCLUDED.first_name', p)), 'ok:1');
    FOREACH campo IN ARRAY ARRAY['bitrix_user_id = 987670002', 'bitrix_user_id = NULL', 'is_active = false', 'email = ''b2@perfil.example.invalid''', 'plan = ''enterprise''', 'plan_expires_at = now()'] LOOP
      CONTINUE WHEN p = g AND campo = 'bitrix_user_id = NULL';  -- o gestor da prova não tem ficha: não é mudança
      PERFORM pg_temp.confere(campo, pg_temp.como(p, format('UPDATE public.profiles SET %s WHERE id = %L', campo, p)), '42501');
    END LOOP;
  END LOOP;
  PERFORM pg_temp.confere('criar perfil já com ficha', pg_temp.como(a, format('INSERT INTO public.profiles(id, email, bitrix_user_id) VALUES (%L, ''a@perfil.example.invalid'', 987670002) ON CONFLICT (id) DO NOTHING', a)), '42501');
  PERFORM pg_temp.confere('servidor muda a situação', pg_temp.como(NULL, format('UPDATE public.profiles SET is_active = false WHERE id = %L', a)), 'ok:1');
  PERFORM pg_temp.confere('situação depois de desativada', pg_temp.como(a, format('UPDATE public.profiles SET is_active = true WHERE id = %L', a)), '42501');
  PERFORM pg_temp.confere('administrador com segundo fator', pg_temp.como(ad, format('UPDATE public.profiles SET plan = ''pro'' WHERE id = %L', ad)), 'ok:1');
  PERFORM pg_temp.confere('administrador sem segundo fator', pg_temp.como(ad, format('UPDATE public.profiles SET plan = ''free'' WHERE id = %L', ad), 'aal1'), '42501');
  PERFORM pg_temp.confere('administrador sem segundo fator muda o nome', pg_temp.como(ad, format('UPDATE public.profiles SET first_name = ''N'' WHERE id = %L', ad), 'aal1'), 'ok:1');
END $prova$;
SELECT 'campos_do_perfil: OK' AS result;
ROLLBACK;
