-- cidades e estados: paridade de RLS com producao.
--
-- Producao mantem duas policies nessas tabelas:
--   read_only_auth  SELECT para authenticated, USING auth.uid() IS NOT NULL
--   service_full    ALL para service_role
-- O repositorio criava apenas singu_geo_read com USING (true) e nenhuma policy
-- para service_role. Efeito no replay: leitura liberada para qualquer JWT
-- (inclusive sem sub) e escrita bloqueada para o backend, que em producao
-- semeia a base de CEP/cidade/UF.
--
-- Idempotente: as policies de producao sao recriadas e a divergente removida.

DROP POLICY IF EXISTS singu_geo_read ON public.cidades;
DROP POLICY IF EXISTS read_only_auth ON public.cidades;
CREATE POLICY read_only_auth ON public.cidades
  FOR SELECT TO authenticated USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS service_full ON public.cidades;
CREATE POLICY service_full ON public.cidades
  FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS singu_geo_read ON public.estados;
DROP POLICY IF EXISTS read_only_auth ON public.estados;
CREATE POLICY read_only_auth ON public.estados
  FOR SELECT TO authenticated USING (auth.uid() IS NOT NULL);
DROP POLICY IF EXISTS service_full ON public.estados;
CREATE POLICY service_full ON public.estados
  FOR ALL TO service_role USING (true) WITH CHECK (true);
