-- AR-02: dashboard_layouts existia sem RLS nem policy (20260321123232 e 20260321130011)
-- e sem consumidor. O editor de layout do BI agora grava a ordem/visibilidade das abas.

-- A tabela foi dropada de producao fora do fluxo de migrations (diagnostico
-- 2026-12-05: `relation "dashboard_layouts" does not exist`, e a migration nao
-- consta em schema_migrations). O DDL abaixo e o mesmo de 20260321123232,
-- idempotente, para que a politica nao falhe num banco onde a tabela sumiu.
CREATE TABLE IF NOT EXISTS public.dashboard_layouts (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  layout_name TEXT NOT NULL DEFAULT 'default',
  widgets JSONB NOT NULL DEFAULT '[]'::jsonb,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(user_id, layout_name)
);
ALTER TABLE public.dashboard_layouts ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "dashboard_layouts_owner_select" ON public.dashboard_layouts;
CREATE POLICY "dashboard_layouts_owner_select"
  ON public.dashboard_layouts FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "dashboard_layouts_owner_insert" ON public.dashboard_layouts;
CREATE POLICY "dashboard_layouts_owner_insert"
  ON public.dashboard_layouts FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "dashboard_layouts_owner_update" ON public.dashboard_layouts;
CREATE POLICY "dashboard_layouts_owner_update"
  ON public.dashboard_layouts FOR UPDATE
  TO authenticated
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "dashboard_layouts_owner_delete" ON public.dashboard_layouts;
CREATE POLICY "dashboard_layouts_owner_delete"
  ON public.dashboard_layouts FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.dashboard_layouts TO authenticated;
GRANT ALL ON public.dashboard_layouts TO service_role;

-- update_updated_at_column() vem de migrations anteriores. O bloco so roda quando
-- a funcao existe, para a migration nao abortar num banco recem-criado (replay do BD-1).
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'update_updated_at_column') THEN
    DROP TRIGGER IF EXISTS dashboard_layouts_set_updated_at ON public.dashboard_layouts;
    CREATE TRIGGER dashboard_layouts_set_updated_at
      BEFORE UPDATE ON public.dashboard_layouts
      FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();
  ELSE
    RAISE NOTICE 'update_updated_at_column() ausente: trigger de updated_at nao criado';
  END IF;
END $$;
