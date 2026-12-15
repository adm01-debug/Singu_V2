-- INFR-286 (resgate): /admin/telemetria só enxergava as linhas do próprio admin.
--
-- CAUSA
--   A única policy de SELECT em public.query_telemetry é "Users can view their own
--   telemetry" (20260323120657:21, reforçada por 20260926200541:577), com
--   USING (auth.uid() = user_id). A tela src/pages/AdminTelemetria.tsx:55-90 lê a tabela
--   inteira (severidade, P95, ranking de tabelas, exportação) e o DELETE de retenção já
--   tem policy de admin desde 20260721000031:10. Faltava só a leitura.
--
--   Desde o INFR-286 a edge external-data grava telemetria com service role e sem
--   user_id (supabase/functions/_shared/query-telemetry.ts), então a linha nem casa com
--   auth.uid() = user_id: o painel aparecia vazio para todo admin.
--
-- O QUE MUDA
--   Policy aditiva de SELECT para admins. "Users can view their own telemetry" continua:
--   quem não é admin segue vendo apenas as próprias linhas.
--
-- IDEMPOTÊNCIA
--   DROP POLICY IF EXISTS + CREATE: reaplicar não duplica nada.
--
-- ROLLBACK
--   DROP POLICY "Admins can view any telemetry" ON public.query_telemetry;  -- (comentado)

DROP POLICY IF EXISTS "Admins can view any telemetry" ON public.query_telemetry;  -- [singu-idem]
CREATE POLICY "Admins can view any telemetry"
  ON public.query_telemetry FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));