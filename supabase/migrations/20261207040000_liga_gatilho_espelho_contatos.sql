-- Liga o gatilho que faltava: public.sync_contact_fields_dynamic() foi criada (e reescrita em
-- 20261206235500_contatos_colunas_canonicas_aniversario_interesses.sql) para manter contacts.data_nascimento
-- e contacts.interests como espelho das colunas canonicas birthday e interests_array, mas NUNCA foi
-- anexada a public.contacts em nenhuma migration: a funcao existia no banco e nunca rodava.
--
-- Efeito do defeito: o formulario novo grava em `birthday`/`interests_array` (canonicas) e quem ainda
-- gravava nas obsoletas (`data_nascimento`/`interests`) nao via o valor chegar nas canonicas -- e
-- get_contact_sidebar_by_phone / get_contact_intelligence_by_phone, que leem so as canonicas,
-- devolviam aniversario e interesses vazios. Detectado pelo teste de contrato
-- supabase/tests/get_contact_sidebar_by_phone.sql no replay de banco vazio.
--
-- Idempotente. Rollback: DROP TRIGGER IF EXISTS trg_sync_contact_fields_dynamic ON public.contacts;

DROP TRIGGER IF EXISTS trg_sync_contact_fields_dynamic ON public.contacts;
CREATE TRIGGER trg_sync_contact_fields_dynamic
  BEFORE INSERT OR UPDATE ON public.contacts
  FOR EACH ROW EXECUTE FUNCTION public.sync_contact_fields_dynamic();
