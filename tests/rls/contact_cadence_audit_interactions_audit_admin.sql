BEGIN;
-- Prova que o admin lê contact_cadence_audit e interactions_audit (tabelas de
-- auditoria dedicadas, fora do trigger genérico de audit_log), que a conta comum
-- continua vendo só o próprio rastro, e que a policy do dono não foi alterada
-- (migration 20261213194500).
INSERT INTO public.config_regras_negocio (chave, valor)
VALUES ('DOMINIOS_SIGNUP_PERMITIDOS', 'auditoria-cadencia-interacoes.example.invalid')
ON CONFLICT (chave) DO UPDATE
  SET valor = concat_ws(',', nullif(btrim(public.config_regras_negocio.valor), ''), 'auditoria-cadencia-interacoes.example.invalid'),
      updated_at = now();

DO $auditoria$
DECLARE
  actor_admin uuid;
  actor_a uuid;
  actor_b uuid;
  rastro_cadencia uuid := gen_random_uuid();
  rastro_interacao uuid := gen_random_uuid();
  visiveis integer;
BEGIN

  IF NOT EXISTS (SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'contact_cadence_audit'
    AND policyname = 'contact_cadence_audit_select_admin') THEN
    RAISE EXCEPTION 'falta a policy "contact_cadence_audit_select_admin" em public.contact_cadence_audit (migration 20261213194500)';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'contact_cadence_audit'
    AND policyname = 'Users can view their own cadence audit'
    AND qual ILIKE '%auth.uid() AS uid) = user_id%') THEN
    RAISE EXCEPTION 'a policy do dono de contact_cadence_audit mudou — migration 20261213194500 deveria ser só aditiva';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'interactions_audit'
    AND policyname = 'interactions_audit_select_admin') THEN
    RAISE EXCEPTION 'falta a policy "interactions_audit_select_admin" em public.interactions_audit (migration 20261213194500)';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'interactions_audit'
    AND policyname = 'Users can view their own interactions audit'
    AND qual ILIKE '%auth.uid() AS uid) = user_id%') THEN
    RAISE EXCEPTION 'a policy do dono de interactions_audit mudou — migration 20261213194500 deveria ser só aditiva';
  END IF;

  actor_admin := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_admin, actor_admin::text || '@auditoria-cadencia-interacoes.example.invalid',
            '{"first_name":"Prova","last_name":"Admin"}');
  INSERT INTO public.user_roles(user_id, role) VALUES (actor_admin, 'admin');

  actor_a := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_a, actor_a::text || '@auditoria-cadencia-interacoes.example.invalid',
            '{"first_name":"Prova","last_name":"Auditado"}');

  actor_b := gen_random_uuid();
  INSERT INTO auth.users(id, email, raw_user_meta_data)
    VALUES (actor_b, actor_b::text || '@auditoria-cadencia-interacoes.example.invalid',
            '{"first_name":"Prova","last_name":"Estranho"}');

  INSERT INTO public.contact_cadence_audit(id, cadence_id, contact_id, user_id, operation)
    VALUES (rastro_cadencia, gen_random_uuid(), gen_random_uuid(), actor_a, 'UPDATE');

  INSERT INTO public.interactions_audit(id, interaction_id, contact_id, user_id, operation)
    VALUES (rastro_interacao, gen_random_uuid(), gen_random_uuid(), actor_a, 'UPDATE');

  -- ───────── conta comum: não vê rastro alheio em nenhuma das duas tabelas ─────────
  PERFORM set_config('request.jwt.claim.sub', actor_b::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_b, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.contact_cadence_audit WHERE id = rastro_cadencia;
  IF visiveis <> 0 THEN
    RAISE EXCEPTION 'Conta comum leu rastro de cadência alheio';
  END IF;

  SELECT count(*) INTO visiveis FROM public.interactions_audit WHERE id = rastro_interacao;
  IF visiveis <> 0 THEN
    RAISE EXCEPTION 'Conta comum leu rastro de interações alheio';
  END IF;

  -- ───────── dono do rastro: continua vendo o próprio ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_a::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_a, 'role', 'authenticated', 'aal', 'aal1')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.contact_cadence_audit WHERE id = rastro_cadencia;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Dono perdeu a leitura do próprio rastro de cadência';
  END IF;

  SELECT count(*) INTO visiveis FROM public.interactions_audit WHERE id = rastro_interacao;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Dono perdeu a leitura do próprio rastro de interações';
  END IF;

  -- ───────── admin: audita as duas trilhas ─────────
  EXECUTE 'RESET ROLE';
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  PERFORM set_config('request.jwt.claims',
    jsonb_build_object('sub', actor_admin, 'role', 'authenticated', 'aal', 'aal2')::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';

  SELECT count(*) INTO visiveis FROM public.contact_cadence_audit WHERE id = rastro_cadencia;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Administrador não consegue auditar rastro de cadência de outra pessoa';
  END IF;

  SELECT count(*) INTO visiveis FROM public.interactions_audit WHERE id = rastro_interacao;
  IF visiveis <> 1 THEN
    RAISE EXCEPTION 'Administrador não consegue auditar rastro de interações de outra pessoa';
  END IF;

  EXECUTE 'RESET ROLE';
END;
$auditoria$;

SELECT 'contact_cadence_audit_interactions_audit_admin: OK' AS resultado;
ROLLBACK;
