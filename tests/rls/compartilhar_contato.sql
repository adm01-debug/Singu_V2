-- Compartilhar contato (migration 20261231143000): o dono compartilha com outra pessoa; quem recebe lê, usa a permissão dada e pode sair.
BEGIN;
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'compartilha.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'compartilha.example.invalid'), updated_at = now();

-- Roda como a pessoa; devolve quantas linhas, ou o código do erro.
CREATE FUNCTION pg_temp.como(p_uid uuid, p_sql text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE v text; n int;
BEGIN
  PERFORM set_config('request.jwt.claim.sub', p_uid::text, true),
          set_config('request.jwt.claims', jsonb_build_object('sub', p_uid, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN EXECUTE p_sql; GET DIAGNOSTICS n = ROW_COUNT; v := n::text; EXCEPTION WHEN OTHERS THEN v := SQLSTATE; END;
  RESET ROLE;
  RETURN v;
END $$;
CREATE FUNCTION pg_temp.confere(p_o_que text, p_veio text, p_esperado text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF p_veio IS DISTINCT FROM p_esperado THEN RAISE EXCEPTION '%: esperado %, veio %', p_o_que, p_esperado, p_veio; END IF; END $$;

DO $prova$
DECLARE
  a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); c uuid := gen_random_uuid(); ct uuid;
  c_link constant text := 'INSERT INTO public.user_contacts_link(user_id, contact_id, permission, shared_by) VALUES (%L, %L, %L, %L)';
BEGIN
  INSERT INTO auth.users(id, email) SELECT u, u || '@compartilha.example.invalid' FROM unnest(ARRAY[a, b, c]) u;
  INSERT INTO public.profiles(id, email, is_active) SELECT u, u || '@compartilha.example.invalid', true FROM unnest(ARRAY[a, b, c]) u ON CONFLICT (id) DO UPDATE SET is_active = true;
  INSERT INTO public.user_roles(user_id, role) SELECT u, 'salesperson' FROM unnest(ARRAY[a, b, c]) u ON CONFLICT DO NOTHING;
  INSERT INTO public.contacts(user_id, first_name) VALUES (a, 'Do A') RETURNING id INTO ct;

  -- só o dono compartilha, em nome próprio e com outra pessoa
  PERFORM pg_temp.confere('sem compartilhar, B não vê', pg_temp.como(b, format('SELECT 1 FROM public.contacts WHERE id = %L', ct)), '0');
  PERFORM pg_temp.confere('B em nome próprio', pg_temp.como(b, format(c_link, b, ct, 'edit', b)), '42501');
  PERFORM pg_temp.confere('B em nome do dono', pg_temp.como(b, format(c_link, b, ct, 'view', a)), '42501');
  PERFORM pg_temp.confere('B sem dizer quem compartilhou', pg_temp.como(b, format('INSERT INTO public.user_contacts_link(user_id, contact_id) VALUES (%L, %L)', b, ct)), '42501');
  PERFORM pg_temp.confere('B com outra pessoa', pg_temp.como(b, format(c_link, c, ct, 'view', b)), '42501');
  PERFORM pg_temp.confere('o dono consigo mesmo', pg_temp.como(a, format(c_link, a, ct, 'admin', a)), '42501');
  PERFORM pg_temp.confere('o dono com B', pg_temp.como(a, format(c_link, b, ct, 'view', a)), '1');

  -- quem recebe lê, não aumenta a própria permissão, não repassa
  PERFORM pg_temp.confere('B vê o contato', pg_temp.como(b, format('SELECT 1 FROM public.contacts WHERE id = %L', ct)), '1');
  PERFORM pg_temp.confere('B vê o próprio vínculo', pg_temp.como(b, 'SELECT 1 FROM public.user_contacts_link'), '1');
  PERFORM pg_temp.confere('B não edita com "ver"', pg_temp.como(b, format('UPDATE public.contacts SET notes = ''x'' WHERE id = %L', ct)), '0');
  PERFORM pg_temp.confere('B não aumenta a permissão', pg_temp.como(b, 'UPDATE public.user_contacts_link SET permission = ''edit'''), '0');
  PERFORM pg_temp.confere('B não troca o contato do vínculo', pg_temp.como(b, 'UPDATE public.user_contacts_link SET contact_id = gen_random_uuid()'), '0');
  PERFORM pg_temp.confere('C não vê vínculo alheio', pg_temp.como(c, 'SELECT 1 FROM public.user_contacts_link'), '0');
  PERFORM pg_temp.confere('o dono muda para "editar"', pg_temp.como(a, 'UPDATE public.user_contacts_link SET permission = ''edit'''), '1');
  PERFORM pg_temp.confere('B edita com "editar"', pg_temp.como(b, format('UPDATE public.contacts SET notes = ''x'' WHERE id = %L', ct)), '1');

  -- sair e tirar
  PERFORM pg_temp.confere('B sai', pg_temp.como(b, 'DELETE FROM public.user_contacts_link'), '1');
  PERFORM pg_temp.confere('B deixa de ver', pg_temp.como(b, format('SELECT 1 FROM public.contacts WHERE id = %L', ct)), '0');
  PERFORM pg_temp.confere('o dono compartilha de novo', pg_temp.como(a, format(c_link, b, ct, 'view', a)), '1');
  PERFORM pg_temp.confere('C não tira o vínculo de B', pg_temp.como(c, 'DELETE FROM public.user_contacts_link'), '0');
  PERFORM pg_temp.confere('o dono tira', pg_temp.como(a, 'DELETE FROM public.user_contacts_link'), '1');
END $prova$;
SELECT 'compartilhar_contato: OK' AS result;
ROLLBACK;
