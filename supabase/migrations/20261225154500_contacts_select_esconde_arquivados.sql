-- O soft delete de contatos (deleted_at) arquivava o registro mas a RLS continuava entregando a
-- linha. O PostgREST lista e conta arquivados, e a conta de CI do rls-exposure-guard
-- (scripts/rls-matrix/check-rls-baseline.mjs) acumulou 41 linhas visiveis contra baseline 6.
--
-- Causa: a policy PERMISSIVE "Users can access their own contacts" e cmd=ALL, portanto cobre
-- SELECT, com qual = (auth.uid() = user_id) sem qualquer filtro de deleted_at. Como policies
-- permissivas se somam por OR, endurecer "singu_contacts_select" e "Users can view their own
-- contacts" nao mudava nada: esta policy devolvia o arquivado de volta.
--
-- contacts_carteira_select ja filtra deleted_at IS NULL. useContacts.ts:124 ja pede
-- `.is('deleted_at', null)` na listagem e nenhum codigo le contato arquivado pela RLS do dono
-- (a lixeira usa soft delete direto, sem listar arquivados). service_role continua com
-- service_role_full_contacts = true para rotinas administrativas.
--
-- A linha arquivada continua acessivel para UPDATE e DELETE por "Users can update/delete their
-- own contacts", que permanecem sem filtro: o dono ainda consegue restaurar ou purgar.

DROP POLICY IF EXISTS "Users can access their own contacts" ON public.contacts;

ALTER POLICY "Users can view their own contacts" ON public.contacts
  USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);

ALTER POLICY "singu_contacts_select" ON public.contacts
  USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);
