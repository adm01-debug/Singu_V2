-- Volta de 20261224130500_run_custom_report_execute_authenticated: tira o EXECUTE de authenticated.
DO $v$
BEGIN
  IF to_regprocedure('public.run_custom_report(uuid)') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: run_custom_report(uuid) nao existe';
  END IF;
END $v$;
REVOKE EXECUTE ON FUNCTION public.run_custom_report(p_report_id uuid) FROM authenticated;
