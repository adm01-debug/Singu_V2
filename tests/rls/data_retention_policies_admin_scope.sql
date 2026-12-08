BEGIN;
-- SEG-001: prova que a tabela de políticas de retenção é visível apenas para
-- administrador e que conta comum não a lê nem a altera. O expurgo em si roda
-- pelo cron com service_role; aqui o que se trava é o acesso à configuração.
DO $retencao$
DECLARE
  actor_admin uuid;
  actor_comum uuid;
  visiveis integer;
  recusou boolean;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.tables
    WHERE table_schema = 'public' AND table_name = 'data_retention_policies'
  ) THEN
    RAISE NOTICE 'SKIP: public.data_retention_policies ainda não existe neste banco';
    RETURN;
  END IF;

  INSERT INTO public.config_regras_negocio (chave, valor)
  VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'retencao.example.invalid')
  ON CONFLICT (chave) DO UPDATE
    SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'retencao.example.invalid'),
        updated_at = now();

  SELECT id INTO actor_admin FROM auth.users u
    WHERE EXISTS (SELECT 1 FROM public.user_roles ur
      WHERE ur.user_id = u.id AND ur.role = 'admin'::public.app_role)
    ORDER BY u.created_at LIMIT 1;
  IF actor_admin IS NULL THEN
    actor_admin := gen_random_uuid();
    INSERT INTO auth.users(id, email, raw_user_meta_data)
      VALUES (actor_admin, actor_admin::text || '@retencao.example.invalid',
              '{"first_name":"Prova","last_name":"Admin"}');
    INSERT INTO public.user_roles(user_id, role) VALUES (actor_admin, 'admin');
  END IF;

  actor_comum := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_comum, actor_comum::text || '@retencao.example.invalid',
            '{"first_name":"Prova","last_name":"Comum"}');

  -- ───────── conta comum: não lê a configuração de retenção ─────────
  PERFORM set_config('request.jwt.claim.sub', actor_comum::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_comum, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.data_retention_policies;
  IF visiveis <> 0 THEN
    RAISE EXCEPTION 'Conta comum leu as políticas de retenção';
  END IF;

  recusou := false;
  BEGIN
    INSERT INTO public.data_retention_policies (table_name, retention_days, description)
      VALUES ('tabela_de_prova_retencao', 1, 'prova');
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN
    RAISE EXCEPTION 'Conta comum cadastrou política de retenção';
  END IF;

  -- ───────── admin: lê a configuração ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_admin, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.data_retention_policies;
  IF visiveis = 0 THEN
    RAISE EXCEPTION 'Administrador não consegue ver as políticas de retenção';
  END IF;

  EXECUTE 'RESET ROLE';
END;
$retencao$;

SELECT 'data_retention_policies_admin_scope: OK' AS resultado;
ROLLBACK;
