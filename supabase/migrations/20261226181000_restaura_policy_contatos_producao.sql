-- A policy "Users can access their own contacts" (FOR ALL, authenticated, auth.uid() = user_id) existe
-- nas migrations desde 20260509150114 e foi reconfirmada por 20261216234000_alinha_policies_com_a_producao,
-- mas foi removida em produção por fora. Sem ela o contato próprio não pode ser arquivado (deleted_at)
-- nem mesclado: tests/rls/sequence_archived_contact.sql e merge_records_atomic.sql falhavam direto em
-- produção enquanto passavam no banco montado do repositório.
-- Idempotente: em banco que já tem a policy (o descartável, por exemplo) não faz nada.

DO $repara$ BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
     WHERE schemaname = 'public' AND tablename = 'contacts'
       AND policyname = 'Users can access their own contacts'
  ) THEN
    CREATE POLICY "Users can access their own contacts" ON public.contacts
      AS PERMISSIVE FOR ALL TO authenticated USING ((( SELECT auth.uid() AS uid) = user_id));
    RAISE NOTICE 'policy restaurada em public.contacts';
  END IF;
END $repara$;
