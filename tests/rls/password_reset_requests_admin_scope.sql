BEGIN;
-- A fila de reset de senha precisa ser legivel e decidivel pelo admin; conta
-- comum nao enxerga pedido alheio nem cria/altera pedido, e anon nao le nada.
DO $reset$
DECLARE
  actor_admin uuid := gen_random_uuid();
  actor_comum uuid := gen_random_uuid();
  pedido uuid;
  linhas integer;
  recusou boolean;
BEGIN
  INSERT INTO public.config_regras_negocio (chave, valor)
  VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'reset.example.invalid')
  ON CONFLICT (chave) DO UPDATE
    SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'reset.example.invalid'),
        updated_at = now();

  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_admin, actor_admin::text || '@reset.example.invalid', '{"first_name":"Prova","last_name":"Admin"}'),
           (actor_comum, actor_comum::text || '@reset.example.invalid', '{"first_name":"Prova","last_name":"Comum"}');
  INSERT INTO public.user_roles(user_id, role) VALUES (actor_admin, 'admin');

  INSERT INTO public.password_reset_requests (email, token_hash, expires_at)
    VALUES ('pedido@reset.example.invalid', 'prova', now() + interval '1 day')
    RETURNING id INTO pedido;

  -- conta comum
  PERFORM set_config('request.jwt.claim.sub', actor_comum::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_comum, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO linhas FROM public.password_reset_requests WHERE id = pedido;
  IF linhas <> 0 THEN RAISE EXCEPTION 'Conta comum leu pedido alheio'; END IF;

  UPDATE public.password_reset_requests SET status = 'approved' WHERE id = pedido;
  GET DIAGNOSTICS linhas = ROW_COUNT;
  IF linhas <> 0 THEN RAISE EXCEPTION 'Conta comum aprovou pedido de reset'; END IF;

  recusou := false;
  BEGIN
    INSERT INTO public.password_reset_requests (email, token_hash, expires_at)
      VALUES ('outro@reset.example.invalid', 'prova', now() + interval '1 day');
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN RAISE EXCEPTION 'Conta comum criou pedido direto na tabela'; END IF;

  -- admin
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_admin, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO linhas FROM public.password_reset_requests WHERE id = pedido;
  IF linhas <> 1 THEN RAISE EXCEPTION 'Admin nao le a fila de reset'; END IF;

  UPDATE public.password_reset_requests
    SET status = 'rejected', approved_by = actor_admin, resolved_at = now() WHERE id = pedido;
  GET DIAGNOSTICS linhas = ROW_COUNT;
  IF linhas <> 1 THEN RAISE EXCEPTION 'Admin nao decide pedido de reset'; END IF;

  -- anon
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', '', true);
  PERFORM set_config('request.jwt.claims', '{"role":"anon"}', true);
  EXECUTE 'SET LOCAL ROLE anon';

  recusou := false;
  BEGIN
    SELECT count(*) INTO linhas FROM public.password_reset_requests;
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN RAISE EXCEPTION 'anon consultou a fila de reset'; END IF;

  EXECUTE 'RESET ROLE';
END
$reset$;
SELECT 'password_reset_requests_admin_scope: OK' AS resultado;
ROLLBACK;
