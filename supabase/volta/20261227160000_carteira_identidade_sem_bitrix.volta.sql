-- Volta de 20261227160000_carteira_identidade_sem_bitrix: fn_usuario_app_id volta ao corpo
-- anterior e o EXECUTE de authenticated e retirado como estava antes de a funcao passar a ser
-- do usuario logado.
-- O corpo anterior e o do MODELO (o banco de producao sem o Bitrix) e veio do laudo da
-- conferencia; antes esta volta so avisava e a funcao ficava com o corpo novo, e o conferente
-- reprovava "voltar devolve o original". Corpo identico ao que o modelo tem.
DO $v$
BEGIN
  IF to_regprocedure('public.fn_usuario_app_id()') IS NULL THEN
    RAISE EXCEPTION 'desfazer recusado: fn_usuario_app_id() nao existe';
  END IF;
  EXECUTE $f$
    CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
    RETURNS integer
    LANGUAGE sql
    STABLE
    SECURITY DEFINER
    SET search_path TO 'public', 'pg_catalog', 'pg_temp'
    AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$
  $f$;
  EXECUTE 'REVOKE ALL ON FUNCTION public.fn_usuario_app_id() FROM PUBLIC, anon';
  GRANT EXECUTE ON FUNCTION public.fn_usuario_app_id() TO authenticated, service_role;
  RAISE NOTICE 'fn_usuario_app_id: corpo anterior devolvido (ficha do Bitrix)';
END $v$;
