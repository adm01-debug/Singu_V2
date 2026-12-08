-- custom_reports: dono + públicos; entity_change_logs: leitura só admin, sem escrita por authenticated.
-- Formato de tests/rls/dashboard_scope.sql (run.sh já envolve o arquivo em transação revertida).
-- admin vem de public.user_roles (has_role() devolve false sem JWT no setup).
DO $relatorios$
DECLARE
  actor_a uuid;
  actor_b uuid;
  actor_admin uuid;
  rep_a uuid;
  rep_b_privado uuid;
  rep_b_publico uuid;
  log_a uuid;
  afetadas integer;
BEGIN
  SELECT ur.user_id INTO actor_admin
    FROM public.user_roles ur JOIN public.profiles p ON p.id = ur.user_id
   WHERE ur.role = 'admin'::public.app_role LIMIT 1;
  SELECT p.id INTO actor_a FROM public.profiles p
   WHERE NOT EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin'::public.app_role)
   ORDER BY p.created_at LIMIT 1;
  SELECT p.id INTO actor_b FROM public.profiles p
   WHERE p.id IS DISTINCT FROM actor_a
     AND NOT EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin'::public.app_role)
   ORDER BY p.created_at LIMIT 1;
  IF actor_a IS NULL OR actor_b IS NULL OR actor_admin IS NULL THEN
    RAISE EXCEPTION 'Exige dois perfis não-admin e um admin cadastrados';
  END IF;

  INSERT INTO public.custom_reports (name, user_id, is_public) VALUES ('A - prova', actor_a, false) RETURNING id INTO rep_a;
  INSERT INTO public.custom_reports (name, user_id, is_public) VALUES ('B privado - prova', actor_b, false) RETURNING id INTO rep_b_privado;
  INSERT INTO public.custom_reports (name, user_id, is_public) VALUES ('B público - prova', actor_b, true) RETURNING id INTO rep_b_publico;
  INSERT INTO public.entity_change_logs (entity_type, entity_id, action, user_id)
  VALUES ('company', gen_random_uuid(), 'update', actor_a) RETURNING id INTO log_a;

  -- usuário A
  PERFORM set_config('request.jwt.claim.sub', actor_a::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF current_user <> 'authenticated' THEN RAISE EXCEPTION 'Prova A fora do papel autenticado'; END IF;

  IF NOT EXISTS (SELECT 1 FROM public.custom_reports WHERE id = rep_a)
     OR NOT EXISTS (SELECT 1 FROM public.custom_reports WHERE id = rep_b_publico)
     OR EXISTS (SELECT 1 FROM public.custom_reports WHERE id = rep_b_privado)
  THEN RAISE EXCEPTION 'custom_reports: A não vê o próprio + público, ou vê o privado de B'; END IF;

  IF EXISTS (SELECT 1 FROM public.entity_change_logs WHERE id = log_a)
  THEN RAISE EXCEPTION 'entity_change_logs: não-admin lê histórico'; END IF;

  BEGIN
    INSERT INTO public.custom_reports (name, user_id) VALUES ('A no nome de B', actor_b);
    RAISE EXCEPTION 'custom_reports: insert com user_id de outro aceito';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;

  BEGIN
    INSERT INTO public.custom_reports (name, user_id) VALUES ('nulo', NULL);
    RAISE EXCEPTION 'custom_reports: insert com user_id NULL aceito para authenticated';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;

  BEGIN
    INSERT INTO public.entity_change_logs (entity_type, entity_id, action, user_id)
    VALUES ('company', gen_random_uuid(), 'update', actor_a);
    RAISE EXCEPTION 'entity_change_logs: authenticated conseguiu gravar';
  EXCEPTION WHEN insufficient_privilege THEN NULL; END;

  UPDATE public.custom_reports SET description = 'x' WHERE id = rep_b_publico;
  GET DIAGNOSTICS afetadas = ROW_COUNT;
  IF afetadas <> 0 THEN RAISE EXCEPTION 'custom_reports: A alterou relatório de B'; END IF;

  UPDATE public.custom_reports SET description = 'prova dono' WHERE id = rep_a;
  GET DIAGNOSTICS afetadas = ROW_COUNT;
  IF afetadas <> 1 THEN RAISE EXCEPTION 'custom_reports: dono não altera o próprio relatório'; END IF;

  DELETE FROM public.custom_reports WHERE id = rep_a;
  GET DIAGNOSTICS afetadas = ROW_COUNT;
  IF afetadas <> 1 THEN RAISE EXCEPTION 'custom_reports: dono não exclui o próprio relatório'; END IF;
  EXECUTE 'RESET ROLE';

  -- admin
  PERFORM set_config('request.jwt.claim.sub', actor_admin::text, true);
  EXECUTE 'SET LOCAL ROLE authenticated';
  IF NOT EXISTS (SELECT 1 FROM public.custom_reports WHERE id = rep_b_privado)
     OR NOT EXISTS (SELECT 1 FROM public.entity_change_logs WHERE id = log_a)
  THEN RAISE EXCEPTION 'Admin não enxerga relatórios ou histórico'; END IF;
  EXECUTE 'RESET ROLE';

  PERFORM set_config('request.jwt.claim.sub', '', true);
END $relatorios$;
