DROP POLICY IF EXISTS "contact_cadence_audit_select_admin" ON public.contact_cadence_audit;  -- [singu-idem]
CREATE POLICY "contact_cadence_audit_select_admin"
ON public.contact_cadence_audit
FOR SELECT
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));

DROP POLICY IF EXISTS "interactions_audit_select_admin" ON public.interactions_audit;  -- [singu-idem]
CREATE POLICY "interactions_audit_select_admin"
ON public.interactions_audit
FOR SELECT
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));
