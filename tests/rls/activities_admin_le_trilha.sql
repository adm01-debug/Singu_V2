-- Trilha de atividades: o admin lê o que os outros registraram (tela /admin/audit-trail e
-- trilha da ficha de contato/empresa); quem não é admin continua vendo só o que registrou.
-- Policy: activities_select_admin (20261217223000_admin_le_trilha_de_atividades.sql).
--
-- Os usuários vêm do próprio banco, não dos :user_a/:user_b do gate: activities.user_id tem
-- FK para profiles e has_role() só responde para o dono do JWT corrente (`_user_id = auth.uid()`),
-- então o teste escolhe um autor com perfil, um admin real e um não-admin real. Faltando
-- qualquer um deles o arquivo é pulado com SKIP em vez de reprovar a PR.
BEGIN;

DO $pre$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'activities' AND policyname = 'activities_select_admin'
  ) THEN
    RAISE EXCEPTION 'activities_select_admin não existe: admin não enxerga a trilha';
  END IF;
END;
$pre$;

SELECT set_config('rls.trilha.entidade', gen_random_uuid()::text, true);

-- Admin real: tem o papel em user_roles, perfil (FK de activities) e login.
SELECT set_config('rls.trilha.admin', coalesce((
  SELECT ur.user_id::text FROM public.user_roles ur
  WHERE ur.role = 'admin'::app_role
    AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = ur.user_id)
    AND EXISTS (SELECT 1 FROM auth.users u WHERE u.id = ur.user_id)
  ORDER BY ur.user_id LIMIT 1), ''), true);

-- Autor da linha: qualquer perfil com login que não seja o admin escolhido.
SELECT set_config('rls.trilha.autor', coalesce((
  SELECT p.id::text FROM public.profiles p
  WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
    AND p.id::text <> current_setting('rls.trilha.admin', true)
  ORDER BY p.id LIMIT 1), ''), true);

-- Leitor sem papel admin, diferente do autor.
SELECT set_config('rls.trilha.naoadmin', coalesce((
  SELECT p.id::text FROM public.profiles p
  WHERE EXISTS (SELECT 1 FROM auth.users u WHERE u.id = p.id)
    AND p.id::text <> current_setting('rls.trilha.autor', true)
    AND NOT EXISTS (
      SELECT 1 FROM public.user_roles ur
      WHERE ur.user_id = p.id AND ur.role = 'admin'::app_role)
  ORDER BY p.id LIMIT 1), ''), true);

DO $cenario$
DECLARE
  autor text := current_setting('rls.trilha.autor', true);
  admin text := current_setting('rls.trilha.admin', true);
  naoadmin text := current_setting('rls.trilha.naoadmin', true);
  entidade uuid := current_setting('rls.trilha.entidade')::uuid;
  achou boolean;
BEGIN
  IF coalesce(autor, '') = '' OR coalesce(admin, '') = '' OR coalesce(naoadmin, '') = '' THEN
    RAISE NOTICE 'SKIP: banco sem admin real, autor ou não-admin com perfil para testar a trilha';
    RETURN;
  END IF;

  -- O vendedor registra uma atividade na ficha dele.
  PERFORM set_config('request.jwt.claim.sub', autor, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', autor, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  INSERT INTO public.activities(user_id, type, entity_type, entity_id, description, metadata)
  VALUES (autor::uuid, 'contact_updated', 'contact', entidade, 'QA trilha', '{"qa":true}'::jsonb);
  RESET ROLE;

  -- O admin enxerga essa linha.
  PERFORM set_config('request.jwt.claim.sub', admin, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', admin, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  SELECT EXISTS (
    SELECT 1 FROM public.activities
    WHERE entity_id = entidade AND description = 'QA trilha'
  ) INTO achou;
  RESET ROLE;
  IF NOT achou THEN
    RAISE EXCEPTION 'Admin não lê a trilha registrada por outro usuário';
  END IF;

  -- Quem não é admin não enxerga a linha de outro vendedor.
  PERFORM set_config('request.jwt.claim.sub', naoadmin, true);
  PERFORM set_config('request.jwt.claims',
    json_build_object('sub', naoadmin, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  SELECT EXISTS (
    SELECT 1 FROM public.activities WHERE entity_id = entidade
  ) INTO achou;
  RESET ROLE;
  IF achou THEN
    RAISE EXCEPTION 'Usuário sem papel admin lê a trilha de outro vendedor';
  END IF;
END;
$cenario$;

-- Continua append-only para authenticated: nenhuma policy de UPDATE/DELETE/ALL.
DO $append_only$
DECLARE
  sobrando text;
BEGIN
  SELECT string_agg(format('%s (%s)', policyname, cmd), ', ') INTO sobrando
  FROM pg_policies
  WHERE schemaname = 'public' AND tablename = 'activities' AND cmd IN ('UPDATE', 'DELETE', 'ALL')
    AND 'authenticated' = ANY (roles);
  IF sobrando IS NOT NULL THEN
    RAISE EXCEPTION 'Trilha deixou de ser append-only para authenticated: %', sobrando;
  END IF;
END;
$append_only$;

SELECT 'activities_admin_le_trilha: OK' AS result;
ROLLBACK;
