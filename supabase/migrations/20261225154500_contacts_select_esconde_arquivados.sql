-- O soft delete de contatos (deleted_at) arquivava o registro mas a policy de SELECT do dono
-- continuava entregando a linha: o PostgREST lista e conta arquivados, e a conta de CI do
-- rls-exposure-guard (scripts/rls-matrix) acumulava 41 linhas visiveis contra baseline 6.
--
-- contacts_carteira_select ja filtra deleted_at IS NULL; as duas policies do dono nao filtravam.
-- useContacts.ts:124 ja pede `.is('deleted_at', null)` na listagem, entao nada na UI deixa de
-- ver o que via: a mudanca so tira do resultado o que a lixeira ja escondia.
--
-- Para consultar arquivado continua existindo caminho: service_role (policy full) e a carteira
-- seguem com o proprio filtro.
ALTER POLICY "Users can view their own contacts" ON public.contacts
  USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);

ALTER POLICY "singu_contacts_select" ON public.contacts
  USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);
