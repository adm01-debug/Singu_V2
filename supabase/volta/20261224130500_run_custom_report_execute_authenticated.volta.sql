-- Volta de 20261224130500_run_custom_report_execute_authenticated: devolve o EXECUTE a quem
-- executava antes, lido do registro gravado pela propria migration no primeiro aplicar.
DO $v$
DECLARE papeis text; p record;
BEGIN
  IF to_regprocedure('public.run_custom_report(uuid)') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: run_custom_report(uuid) nao existe';
  END IF;
  SELECT valor INTO papeis FROM public._historico_volta WHERE chave = 'run_custom_report_execute';
  IF papeis IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: sem registro de quem executava run_custom_report antes de 20261224130500';
  END IF;
  EXECUTE 'REVOKE ALL ON FUNCTION public.run_custom_report(uuid) FROM PUBLIC, anon, authenticated';
  IF papeis <> '-' THEN
    EXECUTE 'GRANT EXECUTE ON FUNCTION public.run_custom_report(uuid) TO ' || papeis;
  END IF;
  p := NULL;
END $v$;
