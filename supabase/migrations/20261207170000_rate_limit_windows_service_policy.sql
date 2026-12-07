-- rate_limit_windows nasceu com RLS ligada e sem nenhuma policy (20261205190000_rate_limit_persistente):
-- o gate `scripts/migration/verify/rls-coverage.sql` exige ao menos uma policy por tabela com RLS, e
-- estava vermelho no CI da PR. A tabela e interna do limitador (chamada por RPC SECURITY DEFINER e
-- pelo cron), e anon/authenticated perderam o grant nessa migration. A policy abaixo existe para
-- declarar que o unico acesso e o do service_role — nao abre nada para usuario logado.

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'rate_limit_windows'
  ) THEN
    CREATE POLICY rate_limit_windows_service_only ON public.rate_limit_windows
      FOR ALL TO service_role
      USING (true)
      WITH CHECK (true);
  END IF;
END $$;