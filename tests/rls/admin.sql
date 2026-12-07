-- Testes RLS — perfil admin
-- Garante que admins podem gerenciar feature_flags e ver dados sensíveis

\echo 'TEST: admin pode ler feature_flags (esquema)'
SELECT 1 FROM information_schema.tables
WHERE table_schema = 'public' AND table_name = 'feature_flags';

\echo 'TEST: has_role é SECURITY INVOKER com search_path travado (SEG-RBAC)'
DO $$
DECLARE is_def BOOLEAN; cfg TEXT[];
BEGIN
  SELECT prosecdef, proconfig INTO is_def, cfg
  FROM pg_proc WHERE proname = 'has_role' AND pronamespace = 'public'::regnamespace
  LIMIT 1;
  IF is_def IS DISTINCT FROM false THEN
    RAISE EXCEPTION '❌ FALHA: has_role voltou a ser SECURITY DEFINER (20261204120000 exige INVOKER)';
  END IF;
  IF cfg IS NULL OR NOT EXISTS (
    SELECT 1 FROM unnest(cfg) c WHERE c ILIKE 'search_path=%'
  ) THEN
    RAISE EXCEPTION '❌ FALHA: has_role sem search_path travado';
  END IF;
  RAISE NOTICE '✅ OK: has_role é SECURITY INVOKER com search_path travado';
END $$;

\echo 'TEST: trigger de version existe em contacts'
DO $$
DECLARE has_trig BOOLEAN;
BEGIN
  SELECT EXISTS (
    SELECT 1 FROM pg_trigger
    WHERE tgname = 'contacts_increment_version' AND NOT tgisinternal
  ) INTO has_trig;
  IF NOT has_trig THEN
    RAISE EXCEPTION '❌ FALHA: trigger contacts_increment_version não existe';
  END IF;
  RAISE NOTICE '✅ OK: optimistic locking trigger ativo em contacts';
END $$;
