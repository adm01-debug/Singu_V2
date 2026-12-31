CREATE OR REPLACE FUNCTION public.carteira_minhas_vagas()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_max int;
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;
  SELECT COALESCE(NULLIF(valor, '')::int, 20) INTO v_max
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR';
  RETURN jsonb_build_object('status', 'success',
    'vendedor_vinculado', v_vendedor IS NOT NULL,
    'usadas', (SELECT count(*) FROM public.carteira_protecoes
               WHERE vendedor_id = v_vendedor AND encerrada_em IS NULL),
    'max', COALESCE(v_max, 20));
END;
$function$
