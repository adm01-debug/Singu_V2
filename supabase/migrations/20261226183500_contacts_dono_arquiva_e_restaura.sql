-- Arquivar contato volta a funcionar para o dono do contato. Regra do dono: nada se apaga, arquiva.
--
-- Causa (medida em produção em 26/12/2026): as duas policies de SELECT do dono do contato foram trocadas
-- fora do ledger por uma versão com "deleted_at IS NULL". Num UPDATE com WHERE o Postgres exige que a
-- linha NOVA continue visível pelas policies de SELECT; arquivar (deleted_at = now()) tornava a linha
-- invisível para quem arquivava e o banco recusava:
--   new row violates row-level security policy for table "contacts"
-- Restaurar falhava em silêncio (0 linhas), porque o arquivado não era mais visível.
--
-- O que muda:
--   1. o dono do contato volta a enxergar os próprios arquivados (as listas do app já pedem
--      deleted_at IS NULL: src/hooks/useContacts.ts);
--   2. sai a policy FOR ALL "Users can access their own contacts": as quatro operações do dono já têm
--      policy própria. Ela já não existe em produção; aqui o repositório fica igual ao banco.
-- Não muda: carteira, gestor, compartilhado, reprovada pela IC, INSERT, UPDATE e DELETE.
-- Substitui a proposta da PR #1053, cujo arquivo nunca entrou no ledger. Pode rodar mais de uma vez.

DROP POLICY IF EXISTS "Users can access their own contacts" ON public.contacts;

DROP POLICY IF EXISTS "Users can view their own contacts" ON public.contacts;
CREATE POLICY "Users can view their own contacts" ON public.contacts
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id);

DROP POLICY IF EXISTS "singu_contacts_select" ON public.contacts;
CREATE POLICY "singu_contacts_select" ON public.contacts
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) = user_id);

-- DOWN MIGRATION (rollback manual; volta ao defeito: o dono deixa de conseguir arquivar)
-- ALTER POLICY "Users can view their own contacts" ON public.contacts
--   USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);
-- ALTER POLICY "singu_contacts_select" ON public.contacts
--   USING ((SELECT auth.uid()) = user_id AND deleted_at IS NULL);
