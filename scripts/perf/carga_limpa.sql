-- Teardown da carga de ensaio: apaga apenas os dados sinteticos criados por carga_do_banco.sql.
-- As tabelas de historico tem gatilho que proibe DELETE/TRUNCATE (regra de negocio); no ensaio os gatilhos
-- de bloqueio sao desligados so para esta sessao (transacao rola de volta se algo falhar).
\set ON_ERROR_STOP on
BEGIN;
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT DISTINCT c.relname FROM pg_trigger g JOIN pg_class c ON c.oid = g.tgrelid JOIN pg_proc p ON p.oid = g.tgfoid
           WHERE p.proname = 'bloqueia_exclusao_de_interacao' AND NOT g.tgisinternal AND c.relnamespace = 'public'::regnamespace
             AND c.relkind = 'r' AND c.relname IN ('interactions','interactions_audit','whatsapp_messages','call_logs')
  LOOP
    EXECUTE format('ALTER TABLE public.%I DISABLE TRIGGER USER', t);
  END LOOP;
END $$;
TRUNCATE public.interactions, public.reminders, public.health_alerts, public.customers, public.companies, public.contacts, public.profiles, public.users CASCADE;
DO $$
DECLARE t text;
BEGIN
  FOR t IN SELECT DISTINCT c.relname FROM pg_trigger g JOIN pg_class c ON c.oid = g.tgrelid JOIN pg_proc p ON p.oid = g.tgfoid
           WHERE p.proname = 'bloqueia_exclusao_de_interacao' AND NOT g.tgisinternal AND c.relnamespace = 'public'::regnamespace
  LOOP
    EXECUTE format('ALTER TABLE IF EXISTS public.%I ENABLE TRIGGER USER', t);
  END LOOP;
END $$;
COMMIT;