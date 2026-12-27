-- Uma ficha de equipe por login (migrations 20261231140000 e 20261231142000).
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'equipe.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'equipe.example.invalid'), updated_at = now();

-- Roda como a pessoa (nulo = servidor); devolve "ok:<linhas>" ou o código do erro.
CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text; n int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), true),
          set_config('request.jwt.claims', CASE WHEN p_uid IS NULL THEN '{"role":"service_role"}' ELSE jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal2')::text END, true);
  IF p_uid IS NULL THEN SET LOCAL ROLE service_role; ELSE SET LOCAL ROLE authenticated; END IF;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := 'ok:' || n; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE; PERFORM set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); g uuid := gen_random_uuid(); ad uuid := gen_random_uuid(); co uuid;
BEGIN
  INSERT INTO auth.users(id, email) VALUES (a, 'a@equipe.example.invalid'), (b, 'b@equipe.example.invalid'), (g, 'g@equipe.example.invalid'), (ad, 'ad@equipe.example.invalid');
  INSERT INTO public.profiles(id, email, is_active) SELECT u.id, u.email, true FROM auth.users u WHERE u.id IN (a, b, g, ad) ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) VALUES (a, 'salesperson'), (b, 'salesperson'), (g, 'manager'), (ad, 'admin') ON CONFLICT DO NOTHING;
  -- a ficha nasce com o login: uma, com número próprio, inativa enquanto não houver papel
  IF (SELECT count(*) FROM public.users WHERE email IN ('a@equipe.example.invalid', 'b@equipe.example.invalid') AND NOT is_active AND NOT is_vendedor) <> 2 THEN RAISE EXCEPTION 'o login novo não ganhou ficha'; END IF;
  -- a prova usa fichas com número conhecido
  DELETE FROM public.users WHERE lower(email) LIKE '%@equipe.example.invalid';
  INSERT INTO public.users(id, name, email, is_vendedor) VALUES (987670001, 'A', 'historico@equipe.example.invalid', true), (987670002, 'B', 'b@equipe.example.invalid', true), (987670003, 'Sem dono', NULL, true);
  UPDATE public.profiles SET bitrix_user_id = 987670001 WHERE id = a;
  UPDATE public.profiles SET bitrix_user_id = 987670002 WHERE id = b;
  INSERT INTO public.companies(nome_crm) VALUES ('Da B') RETURNING id INTO co;
  INSERT INTO public.customers(company_id, vendedor_id) VALUES (co, 987670002) ON CONFLICT (company_id) DO UPDATE SET vendedor_id = EXCLUDED.vendedor_id;

  -- uma ficha por login
  PERFORM pg_temp.confere('segunda ficha com o e-mail do login', pg_temp.como(NULL, 'INSERT INTO public.users(id, name, email) VALUES (987670009, ''x'', '' A@Equipe.example.invalid'')'), '23505');
  PERFORM pg_temp.confere('e-mail do login em outra ficha, pelo administrador', pg_temp.como(ad, 'UPDATE public.users SET email = ''a@equipe.example.invalid'' WHERE id = 987670003'), '23505');
  PERFORM pg_temp.confere('e-mail repetido em duas fichas', pg_temp.como(ad, 'UPDATE public.users SET email = ''HISTORICO@equipe.example.invalid'' WHERE id = 987670003'), '23505');
  PERFORM pg_temp.confere('o e-mail do login na ficha dele', pg_temp.como(ad, 'UPDATE public.users SET email = ''a@equipe.example.invalid'' WHERE id = 987670001'), 'ok:1');
  PERFORM pg_temp.confere('ligar o login a outra ficha', pg_temp.como(NULL, format('UPDATE public.profiles SET bitrix_user_id = 987670003 WHERE id = %L', b)), '23505');
  -- login novo de quem já tem ficha: a vazia, criada com o login, solta o e-mail e fica guardado como estava
  INSERT INTO auth.users(id, email) VALUES (co, 'novo@equipe.example.invalid');
  INSERT INTO public.profiles(id, email) VALUES (co, 'novo@equipe.example.invalid') ON CONFLICT (id) DO NOTHING;
  INSERT INTO public.users(id, name, email, is_active) SELECT 987670004, 'Vazia', 'novo@equipe.example.invalid', false WHERE NOT EXISTS (SELECT 1 FROM public.users WHERE email = 'novo@equipe.example.invalid');
  PERFORM pg_temp.confere('ligar o login novo à ficha antiga', pg_temp.como(NULL, format('UPDATE public.profiles SET bitrix_user_id = 987670003 WHERE id = %L', co)), 'ok:1');
  IF EXISTS (SELECT 1 FROM public.users WHERE email = 'novo@equipe.example.invalid') OR NOT EXISTS (SELECT 1 FROM public.equipe_trilha WHERE origem = 'ligacao' AND antes->>'email' = 'novo@equipe.example.invalid') THEN
    RAISE EXCEPTION 'a ficha vazia não soltou o e-mail, ou não ficou guardado'; END IF;
  PERFORM pg_temp.confere('mudar outro dado da ficha', pg_temp.como(ad, 'UPDATE public.users SET name = ''A2'' WHERE id = 987670001'), 'ok:1');

  IF has_table_privilege('anon', 'public.equipe_trilha', 'SELECT') OR has_table_privilege('authenticated', 'public.equipe_trilha', 'INSERT') THEN RAISE EXCEPTION 'trilha aberta'; END IF;
  INSERT INTO public.equipe_trilha(tabela, registro, antes, motivo, origem) VALUES ('users', '1', '{}', 'prova', 'prova');
  PERFORM pg_temp.confere('servidor apaga a trilha', pg_temp.como(NULL, 'DELETE FROM public.equipe_trilha'), '42501');
  PERFORM pg_temp.confere('servidor muda a trilha', pg_temp.como(NULL, 'UPDATE public.equipe_trilha SET motivo = ''x'''), '42501');
  PERFORM pg_temp.confere('vendedor lê a trilha', pg_temp.como(a, 'SELECT 1 FROM public.equipe_trilha'), 'ok:0');
  IF pg_temp.como(ad, 'SELECT 1 FROM public.equipe_trilha') = 'ok:0' THEN RAISE EXCEPTION 'administrador não lê a trilha'; END IF;
END $prova$;
SELECT 'ficha_da_equipe: OK' AS result;
ROLLBACK;
