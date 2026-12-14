-- Testes RLS — auditoria de parentes de contato (LGPD)
-- Garante que a policy admin (20261213221000) existe sem remover a policy original do dono.

\echo 'TEST: contact_relatives_audit mantém RLS habilitado'
DO $$
DECLARE rls_on BOOLEAN;
BEGIN
  SELECT relrowsecurity INTO rls_on
  FROM pg_class WHERE oid = 'public.contact_relatives_audit'::regclass;
  IF NOT rls_on THEN
    RAISE EXCEPTION '❌ FALHA: RLS desabilitado em contact_relatives_audit';
  END IF;
  RAISE NOTICE '✅ OK: RLS habilitado em contact_relatives_audit';
END $$;

\echo 'TEST: policy original do dono continua intacta'
DO $$
DECLARE pol_qual TEXT;
BEGIN
  SELECT qual INTO pol_qual FROM pg_policies
  WHERE tablename = 'contact_relatives_audit'
    AND policyname = 'Users can view their own relatives audit';
  IF pol_qual IS NULL THEN
    RAISE EXCEPTION '❌ FALHA: policy "Users can view their own relatives audit" não existe mais';
  END IF;
  IF pol_qual NOT ILIKE '%auth.uid() AS uid) = user_id%' THEN
    RAISE EXCEPTION '❌ FALHA: policy do dono mudou de condição: %', pol_qual;
  END IF;
  RAISE NOTICE '✅ OK: policy do dono intacta';
END $$;

\echo 'TEST: policy admin existe, SELECT, via has_role'
DO $$
DECLARE pol_cmd TEXT; pol_qual TEXT;
BEGIN
  SELECT cmd, qual INTO pol_cmd, pol_qual FROM pg_policies
  WHERE tablename = 'contact_relatives_audit'
    AND policyname = 'contact_relatives_audit_select_admin';
  IF pol_qual IS NULL THEN
    RAISE EXCEPTION '❌ FALHA: policy contact_relatives_audit_select_admin não existe';
  END IF;
  IF pol_cmd <> 'SELECT' THEN
    RAISE EXCEPTION '❌ FALHA: policy admin não é SELECT-only: %', pol_cmd;
  END IF;
  IF pol_qual NOT ILIKE '%has_role%admin%' THEN
    RAISE EXCEPTION '❌ FALHA: policy admin não usa has_role(...,admin): %', pol_qual;
  END IF;
  RAISE NOTICE '✅ OK: policy admin existe e é SELECT via has_role(admin)';
END $$;
