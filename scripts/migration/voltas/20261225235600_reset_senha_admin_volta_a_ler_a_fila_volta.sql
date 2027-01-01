-- Volta da 20261225235600_reset_senha_admin_volta_a_ler_a_fila.sql (E180 - registro).
-- So registro; nao execute. A ida removeu a policy RESTRICTIVE password_reset_requests_internal_deny_all
-- que bloqueava ate o admin (USING false somado por AND). O desfazer recria a policy como estava.
SET lock_timeout TO '5s';
DROP POLICY IF EXISTS "password_reset_requests_internal_deny_all" ON public.password_reset_requests;
CREATE POLICY "password_reset_requests_internal_deny_all" ON public.password_reset_requests
  AS RESTRICTIVE FOR ALL TO anon, authenticated USING (false);
