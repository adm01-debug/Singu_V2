BEGIN;
-- SEG-011: prova que o admin lê a trilha de auditoria de outras pessoas, que a
-- conta comum continua vendo só o próprio rastro, e que a trilha é append-only
-- para quem está autenticado (sem UPDATE nem DELETE).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'auditoria.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'auditoria.example.invalid'),
      updated_at = now();

DO $auditoria$
DECLARE
  actor_admin uuid;
  actor_a uuid;
  actor_b uuid;
  rastro uuid := gen_random_uuid();
  visiveis integer;
  changed integer;
  recusou boolean;
BEGIN

  IF NOT EXISTS (SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'audit_log'
    AND policyname = 'audit_log_admin_select') THEN
    RAISE EXCEPTION 'SEG-011: falta a policy "audit_log_admin_select" em public.audit_log (migration 20261202134013)';
  END IF;
  -- O admin usado aqui cria o próprio rastro e o lê; não reaproveita admin real de produção,
  -- senão o teste passa ou falha por causa de dados de fora do repositório.
  actor_admin := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_admin, actor_admin::text || '@auditoria.example.invalid',
            '{"first_name":"Prova","last_name":"Admin"}');
  INSERT INTO public.user_roles(user_id, role) VALUES (actor_admin, 'admin');

  actor_a := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_a, actor_a::text || '@auditoria.example.invalid',
            '{"first_name":"Prova","last_name":"Auditado"}');

  actor_b := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_b, actor_b::text || '@auditoria.example.invalid',
            '{"first_name":"Prova","last_name":"Estranho"}');

  -- Rastro de actor_a, criado fora da RLS.
  INSERT INTO public.audit_log(id, table_name, record_id, action, user_id, entity_type)
    VALUES (rastro, 'contacts', gen_random_uuid()::text, 'UPDATE', actor_a, 'contact');

  -- ───────── conta comum: não vê rastro alheio ─────────
  PERFORM set_config('request.jwt.claim.sub', actor_b::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_b, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.audit_log WHERE id = rastro;
  IF visiveis <> 0 THEN
    RAISE EXCEPTION 'Conta comum leu rastro de auditoria alheio';
  END IF;

  -- ───────── dono do rastro: vê o próprio e não consegue apagá-lo ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_a::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_a, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.audit_log WHERE id = rastro;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Dono perdeu a leitura do próprio rastro';
  END IF;

  recusou := false;
  BEGIN
    DELETE FROM public.audit_log WHERE id = rastro;
    GET DIAGNOSTICS changed = ROW_COUNT;
    IF changed <> 0 THEN
      RAISE EXCEPTION 'Dono apagou o próprio rastro de auditoria';
    END IF;
    recusou := true;
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN
    RAISE EXCEPTION 'Exclusão de rastro não foi recusada';
  END IF;

  recusou := false;
  BEGIN
    UPDATE public.audit_log SET action = 'DELETE' WHERE id = rastro;
    GET DIAGNOSTICS changed = ROW_COUNT;
    IF changed <> 0 THEN
      RAISE EXCEPTION 'Dono adulterou o próprio rastro de auditoria';
    END IF;
    recusou := true;
  EXCEPTION WHEN insufficient_privilege THEN
    recusou := true;
  END;
  IF NOT recusou THEN
    RAISE EXCEPTION 'Alteração de rastro não foi recusada';
  END IF;

  -- ───────── admin: audita a operação inteira ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_admin, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.audit_log WHERE id = rastro;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Administrador não consegue auditar rastro de outra pessoa';
  END IF;

  EXECUTE 'RESET ROLE';
END;
$auditoria$;

SELECT 'audit_log_admin_scope: OK' AS resultado;
ROLLBACK;
