-- SEGU-034: particoes de ai_gateway_metrics tinham RLS ligada e nenhuma policy.
--
-- A tabela-mae ja tem a policy "Service role manages ai_gateway_metrics" (FOR ALL TO
-- service_role). O Postgres nao herda policies nas particoes: acessar uma particao
-- diretamente (ex.: ai_gateway_metrics_2026_12) nao aplica a policy da mae, e o
-- inventario de RLS acusava as particoes como "protecao ligada sem regra".
--
-- Esta migration:
--   1. cria a mesma policy explicita em cada particao existente;
--   2. atualiza ensure_ai_gateway_metrics_partition() para criar a policy em toda
--      particao nova (o cron diario ai-gateway-metrics-ensure-partition usa essa funcao).
-- Nao concede nada a anon/authenticated: as particoes seguem sem privilegio para eles
-- (REVOKE ALL feito na criacao) e a policy e exclusiva de service_role.
-- Idempotente: pode ser reaplicada sem erro.

DO $segu034$
DECLARE
  part text;
BEGIN
  FOR part IN
    SELECT c.relname
    FROM pg_inherits i
    JOIN pg_class c ON c.oid = i.inhrelid
    JOIN pg_namespace n ON n.oid = c.relnamespace
    JOIN pg_class p ON p.oid = i.inhparent
    JOIN pg_namespace pn ON pn.oid = p.relnamespace
    WHERE pn.nspname = 'public'
      AND p.relname = 'ai_gateway_metrics'
      AND n.nspname = 'public'
  LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', part);
    EXECUTE format('DROP POLICY IF EXISTS "Service role manages ai_gateway_metrics" ON public.%I', part);
    EXECUTE format(
      'CREATE POLICY "Service role manages ai_gateway_metrics" ON public.%I FOR ALL TO service_role USING (true) WITH CHECK (true)',
      part
    );
    -- Particao criada direto no banco (fora da funcao) pode herdar grants padrao de
    -- authenticated; aqui o ACL fica igual ao da tabela-mae: so service_role.
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated', part);
    EXECUTE format('GRANT ALL ON public.%I TO service_role', part);
  END LOOP;
END $segu034$;

CREATE OR REPLACE FUNCTION public.ensure_ai_gateway_metrics_partition(target_month date DEFAULT NULL)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  m_start   date := date_trunc('month', COALESCE(target_month, (now() + interval '1 month')::date))::date;
  m_end     date;
  part_name text;
BEGIN
  m_end := (m_start + interval '1 month')::date;
  part_name := format('ai_gateway_metrics_%s', to_char(m_start, 'YYYY_MM'));

  IF to_regclass(format('public.%I', part_name)) IS NULL THEN
    EXECUTE format(
      'CREATE TABLE public.%I PARTITION OF public.ai_gateway_metrics FOR VALUES FROM (%L) TO (%L)',
      part_name, m_start, m_end
    );
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', part_name);
    EXECUTE format('DROP POLICY IF EXISTS "Service role manages ai_gateway_metrics" ON public.%I', part_name);
    EXECUTE format(
      'CREATE POLICY "Service role manages ai_gateway_metrics" ON public.%I FOR ALL TO service_role USING (true) WITH CHECK (true)',
      part_name
    );
    EXECUTE format('REVOKE ALL ON public.%I FROM PUBLIC, anon, authenticated', part_name);
    EXECUTE format('GRANT ALL ON public.%I TO service_role', part_name);
  END IF;

  RETURN part_name;
END;
$$;

-- DOWN MIGRATION
-- As policies criadas sao as mesmas da tabela-mae; para reverter:
-- DO $$
-- DECLARE part text;
-- BEGIN
--   FOR part IN SELECT c.relname FROM pg_inherits i JOIN pg_class c ON c.oid=i.inhrelid
--     WHERE i.inhparent = 'public.ai_gateway_metrics'::regclass
--   LOOP
--     EXECUTE format('DROP POLICY IF EXISTS "Service role manages ai_gateway_metrics" ON public.%I', part);
--   END LOOP;
-- END $$;
-- (a funcao ensure_ai_gateway_metrics_partition volta ao corpo da migration 20261006140000)
