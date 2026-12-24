-- INFR-286: AdminTelemetria.tsx:55-70 filtra severidade e monta ranking de tabelas sobre a
-- query_telemetry inteira, mas a unica policy de SELECT e "query_telemetry_select"
-- (20260721222845_fix_blanket_isnull_policies.sql:122) -> user_id = auth.uid(). A tela mostrava
-- apenas as linhas do proprio admin (zero, na pratica, porque a edge grava com service role).
-- O DELETE ja tem policy de admin (20260721000031_fix_functional_bugs_rls.sql:11-13).
DROP POLICY IF EXISTS "Admins can view any telemetry" ON public.query_telemetry;  -- [singu-idem]
CREATE POLICY "Admins can view any telemetry"
  ON public.query_telemetry FOR SELECT TO authenticated
  USING (public.has_role(auth.uid(), 'admin'));
