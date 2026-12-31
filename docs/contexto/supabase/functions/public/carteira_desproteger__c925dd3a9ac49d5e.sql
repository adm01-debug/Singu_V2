CREATE OR REPLACE FUNCTION public.carteira_desproteger(p_customer_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_gestor boolean;
  v_prot RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_vendedor := public.fn_usuario_app_id();
  v_gestor := EXISTS (SELECT 1 FROM public.user_roles ur
                      WHERE ur.user_id = v_uid AND ur.role::text IN ('admin', 'manager'));

  SELECT * INTO v_prot FROM public.carteira_protecoes
  WHERE customer_id = p_customer_id AND encerrada_em IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PROTECAO_ATIVA');
  END IF;

  IF NOT v_gestor AND v_prot.vendedor_id IS DISTINCT FROM v_vendedor THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO');
  END IF;

  UPDATE public.carteira_protecoes
  SET encerrada_em = now(), motivo_fim = 'RETIRADA', encerrada_por = v_uid
  WHERE id = v_prot.id;

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (p_customer_id, v_prot.company_id, 'CARTEIRA_PROTECAO_RETIRADA', CURRENT_DATE, v_prot.vendedor_id,
    jsonb_build_object('protecao_id', v_prot.id, 'retirada_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'protecao_id', v_prot.id);
END;
$function$
