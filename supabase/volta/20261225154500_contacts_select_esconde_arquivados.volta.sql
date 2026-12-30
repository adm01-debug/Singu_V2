-- Volta de 20261225154500_contacts_select_esconde_arquivados: leitura do contato volta a
-- mostrar tambem o arquivado (o filtro deleted_at IS NULL sai das duas policies).
ALTER POLICY "Users can view their own contacts" ON public.contacts
  USING ((SELECT auth.uid()) = user_id);
ALTER POLICY "singu_contacts_select" ON public.contacts
  USING ((SELECT auth.uid()) = user_id);
