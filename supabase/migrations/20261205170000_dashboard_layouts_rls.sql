-- AR-02: dashboard_layouts existia sem RLS nem policy (20260321123232 e 20260321130011)
-- e sem consumidor. O editor de layout do BI agora grava a ordem/visibilidade das abas.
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

DROP TRIGGER IF EXISTS dashboard_layouts_set_updated_at ON public.dashboard_layouts;
CREATE TRIGGER dashboard_layouts_set_updated_at
  BEFORE UPDATE ON public.dashboard_layouts
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at_column();