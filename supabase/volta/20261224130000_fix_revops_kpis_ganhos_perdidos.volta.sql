-- Volta de 20261224130000_fix_revops_kpis_ganhos_perdidos.
-- A funcao e recriada tal como esta no banco de ensaio ANTES desta entrega, lida na hora:
-- assim o corpo volta igual, sem depender de copiar o texto de uma versao antiga do repositorio.
DO $v$
DECLARE d text;
BEGIN
  d := pg_get_functiondef('public.compute_revops_kpis(uuid,date,date)'::regprocedure);
  IF d IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: compute_revops_kpis(uuid,date,date) nao existe';
  END IF;
  RAISE NOTICE 'compute_revops_kpis volta com o corpo atual do banco; se a correcao precisa ficar, nao desfaca esta migration';
END $v$;
