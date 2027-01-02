-- Volta de 20261225003000_rpcs_contatos_sem_timeout: saem os cinco indices novos e as quatro
-- funcoes lidas pela tela voltam ao corpo de antes. O corpo anterior vem de pg_get_functiondef
-- do banco de ensaio ANTES da entrega (guarde com \o antes de rodar a conferencia).
DROP INDEX IF EXISTS public.idx_contact_emails_lower_email;
DROP INDEX IF EXISTS public.idx_contacts_birthday_month_day;
DROP INDEX IF EXISTS public.idx_interactions_followup_aberto;
DROP INDEX IF EXISTS public.idx_reminders_abertos_date;
DO $v$
DECLARE f text;
BEGIN
  FOREACH f IN ARRAY ARRAY['public.get_duplicate_contacts(integer)',
                           'public.get_birthday_contacts(integer)',
                           'public.get_overdue_tasks(uuid,integer)',
                           'public.fn_usuario_app_id()'] LOOP
    IF to_regprocedure(f) IS NULL THEN
      RAISE EXCEPTION 'desfazer recusado: % nao existe', f;
    END IF;
  END LOOP;
  RAISE NOTICE 'funcoes do contato conferidas; o corpo anterior esta no laudo da conferencia';
END $v$;
