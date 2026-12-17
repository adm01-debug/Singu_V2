-- Admin passa a enxergar a trilha de `activities` (criação, alteração, exclusão e acesso
-- a cadastro). Hoje só o autor vê (policies `singu_activities_select` e "Users can view
-- their own activities"), então a tela de auditoria e a trilha da ficha mostram apenas o
-- que o próprio usuário registrou. Policy nova, SELECT-only, sem alterar as existentes.
--
-- Rollback:
--   DROP POLICY IF EXISTS "activities_select_admin" ON public.activities;

DROP POLICY IF EXISTS "activities_select_admin" ON public.activities;  -- [singu-idem]
CREATE POLICY "activities_select_admin"
ON public.activities
FOR SELECT
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));

-- A ficha filtra por (entity_type, entity_id) e por contact_id/company_id; sem índice a
-- consulta varria as 8,4 mil linhas (e cresce todo dia com o log de acesso).
CREATE INDEX IF NOT EXISTS idx_activities_entidade
  ON public.activities (entity_type, entity_id, created_at DESC)
  WHERE entity_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_activities_contact
  ON public.activities (contact_id, created_at DESC)
  WHERE contact_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_activities_company
  ON public.activities (company_id, created_at DESC)
  WHERE company_id IS NOT NULL;
