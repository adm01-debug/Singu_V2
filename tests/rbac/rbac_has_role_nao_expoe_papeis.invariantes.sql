-- A correção em si (rodar só no modo "com a migration"): has_role público não pode executar com
-- privilégio elevado, a verificação interna não pode ser exposta ao app e authenticated mantém a
-- chamada de has_role de que a RPC user_roles depende.
DO $$
BEGIN
  IF (SELECT prosecdef FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public' AND p.proname = 'has_role') THEN
    RAISE EXCEPTION 'has_role voltou a ser SECURITY DEFINER';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                 WHERE n.nspname = 'public' AND p.proname = 'has_role_interno' AND p.prosecdef) THEN
    RAISE EXCEPTION 'has_role_interno ausente ou sem SECURITY DEFINER';
  END IF;
  -- A condicao de uma policy roda com o privilegio de quem consulta: sem EXECUTE para authenticated a
  -- policy inteira falha com "permission denied" e o app fica sem user_roles. O grant tem de existir.
  IF NOT has_function_privilege('authenticated', 'public.has_role_interno(uuid, public.app_role)', 'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated sem EXECUTE em has_role_interno (a policy da RLS falharia e user_roles sumiria do app)';
  END IF;
  IF has_function_privilege('anon', 'public.has_role_interno(uuid, public.app_role)', 'EXECUTE') THEN
    RAISE EXCEPTION 'has_role_interno executavel por anon';
  END IF;
  IF NOT has_function_privilege('service_role', 'public.has_role_interno(uuid, public.app_role)', 'EXECUTE') THEN
    RAISE EXCEPTION 'service_role perdeu EXECUTE em has_role_interno (jobs e RPCs internas quebrariam)';
  END IF;
  IF NOT has_function_privilege('authenticated', 'public.has_role(uuid, public.app_role)', 'EXECUTE') THEN
    RAISE EXCEPTION 'authenticated perdeu EXECUTE em has_role (policy da RPC user_roles quebraria)';
  END IF;
  -- A policy de admin em producao (a migration reescreve a que encontrar; o runner instala esta).
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'user_roles' AND policyname = 'Admins can view all roles'
      AND qual LIKE '%has_role_interno%'
  ) THEN
    RAISE EXCEPTION 'Admins can view all roles não aponta para has_role_interno (a visão do admin sumiria)';
  END IF;
END $$;
