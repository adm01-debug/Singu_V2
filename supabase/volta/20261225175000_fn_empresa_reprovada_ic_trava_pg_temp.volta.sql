-- Volta de 20261225175000_fn_empresa_reprovada_ic_trava_pg_temp: devolve o search_path anterior.
-- ATENCAO: isto reabre o sequestro de pg_temp (o usuario autenticado pode por uma companies
-- temporaria e a funcao ler ela). Nao recria o corpo -- a funcao tem o corpo de 20261224210000.
DO $v$
BEGIN
  IF to_regprocedure('public.fn_empresa_reprovada_ic(uuid)') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: fn_empresa_reprovada_ic(uuid) nao existe';
  END IF;
  RAISE WARNING 'volta: fn_empresa_reprovada_ic volta a search_path sem pg_temp (furo de sequestro reaberto)';
  ALTER FUNCTION public.fn_empresa_reprovada_ic(uuid) SET search_path TO 'public', 'pg_catalog';
END $v$;
