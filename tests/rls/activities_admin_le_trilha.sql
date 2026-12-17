-- Trilha de atividades: o admin lê o que os outros registraram (tela /admin/audit-trail e
-- trilha da ficha de contato/empresa); quem não é admin continua vendo só o que registrou.
-- Policy: activities_select_admin (20261217223000_admin_le_trilha_de_atividades.sql).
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
SELECT set_config('rls.trilha.admin_e_admin',
  has_role(:'user_admin'::uuid, 'admin'::app_role)::text, true);
SELECT set_config('rls.trilha.autor_e_admin',
  has_role(:'user_a'::uuid, 'admin'::app_role)::text, true);

-- O vendedor registra uma atividade na ficha dele.
SELECT set_config('request.jwt.claim.sub', :'user_a', true);
SELECT set_config('request.jwt.claims',
  json_build_object('sub', :'user_a', 'role', 'authenticated')::text, true);
SET LOCAL ROLE authenticated;
INSERT INTO public.activities(user_id, type, entity_type, entity_id, description, metadata)
VALUES (:'user_a'::uuid, 'contact_updated', 'contact',
        current_setting('rls.trilha.entidade')::uuid, 'QA trilha', '{"qa":true}'::jsonb);
RESET ROLE;

-- O admin enxerga essa linha; o vendedor B (sem admin) não.
SELECT set_config('request.jwt.claim.sub', :'user_admin', true);
SELECT set_config('request.jwt.claims',
  json_build_object('sub', :'user_admin', 'role', 'authenticated')::text, true);
SET LOCAL ROLE authenticated;
DO $admin$
BEGIN
  IF current_setting('rls.trilha.admin_e_admin', true) <> 'true' THEN
    RAISE NOTICE 'SKIP: user_admin não tem papel admin neste banco';
  ELSIF NOT EXISTS (
    SELECT 1 FROM public.activities
    WHERE entity_id = current_setting('rls.trilha.entidade')::uuid AND description = 'QA trilha'
  ) THEN
    RAISE EXCEPTION 'Admin não lê a trilha registrada por outro usuário';
  END IF;
END;
$admin$;
RESET ROLE;

SELECT set_config('request.jwt.claim.sub', :'user_b', true);
SELECT set_config('request.jwt.claims',
  json_build_object('sub', :'user_b', 'role', 'authenticated')::text, true);
SET LOCAL ROLE authenticated;
DO $vendedor$
BEGIN
  IF has_role(:'user_b'::uuid, 'admin'::app_role) THEN
    RAISE NOTICE 'SKIP: user_b é admin — a policy libera a trilha de propósito';
  ELSIF EXISTS (
    SELECT 1 FROM public.activities
    WHERE entity_id = current_setting('rls.trilha.entidade')::uuid
  ) THEN
    RAISE EXCEPTION 'Usuário sem papel admin lê a trilha de outro vendedor';
  END IF;
END;
$vendedor$;
RESET ROLE;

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
