-- Admin passa a enxergar a auditoria de parentes de contato (LGPD).
-- Hoje só o autor da mudança vê (policy "Users can view their own relatives audit"),
-- então a tela de auditoria do admin não alcança essa tabela. Policy nova, SELECT-only,
-- sem alterar a policy existente.

DROP POLICY IF EXISTS "contact_relatives_audit_select_admin" ON public.contact_relatives_audit;  -- [singu-idem]
CREATE POLICY "contact_relatives_audit_select_admin"
ON public.contact_relatives_audit
FOR SELECT
TO authenticated
USING (has_role(auth.uid(), 'admin'::app_role));
