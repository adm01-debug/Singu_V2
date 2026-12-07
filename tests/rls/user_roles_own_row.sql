-- user_roles: cada usuário logado lê só a PRÓPRIA linha; papel alheio só admin vê.
-- Prova que a linha que o guard rls-baseline mede como authenticated_sem_role (0 -> 1 desde
-- 01/12/2026) é a da própria conta de CI e não vazamento (policies em
-- 20260323155106, 20260405111318 e 20260417104948; useRBAC.tsx lê a própria linha).
BEGIN;
-- trg_valida_dominio_signup recusa domínio fora da allowlist; libera o domínio de prova só aqui.
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'roles.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'roles.example.invalid'),
      updated_at = now();
DO $user_roles$
DECLARE
  sem_papel uuid := gen_random_uuid();
  com_papel uuid := gen_random_uuid();
  outro uuid := gen_random_uuid();
  admin_id uuid := gen_random_uuid();
  total_real integer;
  visto integer;
  alheio integer;
BEGIN
  INSERT INTO auth.users(id, email, raw_user_meta_data) VALUES
    (sem_papel, sem_papel::text || '@roles.example.invalid', '{"first_name":"Prova","last_name":"SemPapel"}'),
    (com_papel, com_papel::text || '@roles.example.invalid', '{"first_name":"Prova","last_name":"ComPapel"}'),
    (outro, outro::text || '@roles.example.invalid', '{"first_name":"Prova","last_name":"Outro"}'),
    (admin_id, admin_id::text || '@roles.example.invalid', '{"first_name":"Prova","last_name":"Admin"}');
  INSERT INTO public.user_roles(user_id, role) VALUES
    (com_papel, 'salesperson'), (outro, 'salesperson'), (admin_id, 'admin');
  SELECT count(*) INTO total_real FROM public.user_roles;

  IF has_table_privilege('anon', 'public.user_roles', 'SELECT') THEN
    RAISE EXCEPTION 'anon não pode ter SELECT em user_roles';
  END IF;

  -- 1) logado sem papel: zero linhas (a tabela tem >= 3)
  PERFORM set_config('request.jwt.claim.sub', sem_papel::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', sem_papel, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO visto FROM public.user_roles;
  EXECUTE 'RESET ROLE';
  IF visto <> 0 THEN
    RAISE EXCEPTION 'usuário sem papel viu % linha(s) de user_roles (esperado 0 de %)', visto, total_real;
  END IF;

  -- 2) logado com papel não-admin: só a própria linha, nenhuma de outro usuário
  PERFORM set_config('request.jwt.claim.sub', com_papel::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', com_papel, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*), count(*) FILTER (WHERE user_id <> com_papel) INTO visto, alheio FROM public.user_roles;
  EXECUTE 'RESET ROLE';
  IF visto <> 1 OR alheio <> 0 THEN
    RAISE EXCEPTION 'usuário com papel viu % linha(s), % de outros (esperado 1 e 0)', visto, alheio;
  END IF;

  -- 3) não-admin não grava papel (nem para si)
  PERFORM set_config('request.jwt.claim.sub', com_papel::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  BEGIN
    INSERT INTO public.user_roles(user_id, role) VALUES (com_papel, 'admin');
    EXECUTE 'RESET ROLE';
    RAISE EXCEPTION 'não-admin conseguiu se dar papel admin';
  EXCEPTION WHEN insufficient_privilege THEN
    EXECUTE 'RESET ROLE';
  END;

  -- 4) admin vê todas
  PERFORM set_config('request.jwt.claim.sub', admin_id::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', admin_id, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  SELECT count(*) INTO visto FROM public.user_roles;
  EXECUTE 'RESET ROLE';
  IF visto <> total_real THEN
    RAISE EXCEPTION 'admin viu % de % linhas de user_roles', visto, total_real;
  END IF;

  RAISE NOTICE 'OK user_roles: sem papel 0, com papel só a própria (1/%), não-admin não grava, admin %/%',
    total_real, visto, total_real;
END;
$user_roles$;
ROLLBACK;
