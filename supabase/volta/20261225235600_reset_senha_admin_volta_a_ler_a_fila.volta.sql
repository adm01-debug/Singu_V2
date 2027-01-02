-- Volta de 20261225235600_reset_senha_admin_volta_a_ler_a_fila.sql (trecho DOWN ja escrito na migration).

CREATE POLICY "password_reset_requests_internal_deny_all" ON public.password_reset_requests
  AS RESTRICTIVE FOR ALL TO anon, authenticated USING (false);
