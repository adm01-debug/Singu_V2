CREATE OR REPLACE FUNCTION public.ic_reprovar(p_validacao_id uuid, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_val RECORD;
  v_motivo text := NULLIF(btrim(COALESCE(p_motivo, '')), '');
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('inteligencia_comercial', 'admin')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só a Inteligência Comercial (ou admin) valida empresa nova');
  END IF;

  IF v_motivo IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'MOTIVO_OBRIGATORIO');
  END IF;

  SELECT * INTO v_val FROM public.validacoes_ic WHERE id = p_validacao_id FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_NAO_ENCONTRADA');
  END IF;
  IF v_val.status <> 'PENDENTE' THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'VALIDACAO_JA_DECIDIDA', 'status_atual', v_val.status);
  END IF;

  UPDATE public.validacoes_ic
  SET status = 'REPROVADA', motivo = v_motivo, decidido_por = v_uid, decidido_em = now()
  WHERE id = p_validacao_id;

  -- empresa marcada: continua no banco, sem acesso de vendedor (policy companies_reprovada_ic_restrita)
  UPDATE public.companies
  SET ic_reprovada_em = now(), ic_reprovada_motivo = v_motivo, ic_reprovada_por = v_uid
  WHERE id = v_val.company_id;

  -- sai da carteira e do rodízio
  UPDATE public.customer_ownership_history
  SET data_fim = CURRENT_DATE, motivo_saida = 'REPROVADA_IC'
  WHERE customer_id = v_val.customer_id AND data_fim IS NULL;

  UPDATE public.customers
  SET vendedor_id = NULL, vendedor_nome = NULL, updated_at = now()
  WHERE id = v_val.customer_id;

  INSERT INTO public.customer_rotation_state (customer_id, segmento, proxima_rotacao_closer, updated_at)
  VALUES (v_val.customer_id, 'FORA_RODIZIO', NULL, now())
  ON CONFLICT (customer_id) DO UPDATE
    SET segmento = 'FORA_RODIZIO', proxima_rotacao_closer = NULL, updated_at = now();

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, motivo, dados_extras)
  VALUES (v_val.customer_id, v_val.company_id, 'IC_REPROVADA', CURRENT_DATE, v_val.vendedor_id, v_motivo,
    jsonb_build_object('validacao_id', v_val.id, 'decidido_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'validacao_id', v_val.id, 'resultado', 'REPROVADA');
END;
$function$
