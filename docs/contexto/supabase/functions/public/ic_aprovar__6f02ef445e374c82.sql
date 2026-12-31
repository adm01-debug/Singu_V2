CREATE OR REPLACE FUNCTION public.ic_aprovar(p_validacao_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_val RECORD;
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('inteligencia_comercial', 'admin')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só a Inteligência Comercial (ou admin) valida empresa nova');
  END IF;

  SELECT * INTO v_val FROM public.validacoes_ic WHERE id = p_validacao_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_NAO_ENCONTRADA');
  END IF;
  IF v_val.status <> 'PENDENTE' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_JA_DECIDIDA', 'status_atual', v_val.status);
  END IF;

  UPDATE public.validacoes_ic
  SET status = 'APROVADA', decidido_por = v_uid, decidido_em = now()
  WHERE id = p_validacao_id;

  -- entra no rodízio normal (a trava de compras/RODIZIO_LIBERADO continua valendo)
  INSERT INTO public.customer_rotation_state (customer_id, proxima_rotacao_closer, updated_at)
  VALUES (v_val.customer_id, CURRENT_DATE, now())
  ON CONFLICT (customer_id) DO UPDATE SET proxima_rotacao_closer = CURRENT_DATE, updated_at = now();

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (v_val.customer_id, v_val.company_id, 'IC_APROVADA', CURRENT_DATE, v_val.vendedor_id,
    jsonb_build_object('validacao_id', v_val.id, 'decidido_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'validacao_id', v_val.id, 'resultado', 'APROVADA');
END;
$function$
