-- Volta de 20261231241000_carga_do_banco.
--
-- A ida criou quatro indices parciais e trocou a expressao de data nos dois WHERE de
-- get_overdue_tasks. Esta volta: devolve o corpo original de get_overdue_tasks (via DOWN,
-- so quando ainda e a versao da ida) e derruba os quatro indices. Nenhuma linha e apagada.
-- Como rodar: psql -v ON_ERROR_STOP=1 -f <este arquivo>

BEGIN;
DROP INDEX IF EXISTS public.ux_interactions_followup_atraso;
DROP INDEX IF EXISTS public.ux_reminders_atrasados;
DROP INDEX IF EXISTS public.idx_health_alerts_aberto_por_contato;
DROP INDEX IF EXISTS public.idx_companies_ic_reprovada;

DO $volta$
DECLARE v_def text;
BEGIN
  SELECT pg_get_functiondef('public.get_overdue_tasks(uuid,integer)'::regprocedure) INTO v_def;
  IF position('(i.data_followup AT TIME ZONE ''UTC''::text)::date) < CURRENT_DATE' IN v_def) > 0 THEN
    v_def := replace(v_def,
      'WHERE COALESCE(i.follow_up_date, (i.data_followup AT TIME ZONE ''UTC''::text)::date) < CURRENT_DATE',
      'WHERE COALESCE(i.follow_up_date::date, i.data_followup::date) < CURRENT_DATE');
    v_def := replace(v_def,
      'WHERE (r.reminder_date AT TIME ZONE ''UTC''::text)::date < CURRENT_DATE AND COALESCE(r.is_completed, false) = false',
      'WHERE r.reminder_date::date < CURRENT_DATE AND COALESCE(r.is_completed, false) = false');
    EXECUTE v_def;
  END IF;
END $volta$;
COMMIT;
