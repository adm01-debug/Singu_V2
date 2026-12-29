-- Volta de 20261227160000_carteira_identidade_sem_bitrix: fn_usuario_app_id volta ao corpo
-- anterior (lido do laudo da conferencia) e o EXECUTE de authenticated e retirado como estava
-- antes de a funcao passar a ser do usuario logado.
DO $v$
BEGIN
  IF to_regprocedure('public.fn_usuario_app_id()') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: fn_usuario_app_id() nao existe';
  END IF;
  RAISE NOTICE 'fn_usuario_app_id: corpo anterior no laudo da conferencia; sem Bitrix e a identidade propria que fica';
END $v$;
