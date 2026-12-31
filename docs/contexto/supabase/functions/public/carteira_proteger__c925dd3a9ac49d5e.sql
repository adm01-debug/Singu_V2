CREATE OR REPLACE FUNCTION public.carteira_proteger(p_customer_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_customer RECORD;
  v_ultima_compra date;
  v_dias_ativo int;
  v_max int;
  v_meses int;
  v_ativas int;
  v_expira date;
  v_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_vendedor := public.fn_usuario_app_id();
  IF v_vendedor IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_VINCULO_VENDEDOR',
      'message', 'Seu login não está ligado a um vendedor (profiles.bitrix_user_id vazio)');
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR'), '')::int, 20),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_PROTECAO'), '')::int, 6),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO'), '')::int, 180)
    INTO v_max, v_meses, v_dias_ativo
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR', 'RODIZIO_MESES_PROTECAO', 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO');

  -- serializa as proteções do mesmo vendedor (duas abas não furam o limite de 20)
  PERFORM pg_advisory_xact_lock(hashtext('carteira_protecoes:vendedor:' || v_vendedor));

  SELECT * INTO v_customer FROM public.customers
  WHERE id = p_customer_id AND deleted_at IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_NAO_ENCONTRADO');
  END IF;

  IF v_customer.vendedor_id IS DISTINCT FROM v_vendedor THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'FORA_DA_SUA_CARTEIRA');
  END IF;

  SELECT max(data_pedido) INTO v_ultima_compra
  FROM public.customer_purchases WHERE customer_id = p_customer_id;

  IF v_ultima_compra IS NOT NULL AND CURRENT_DATE - v_ultima_compra < v_dias_ativo THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_ATIVO',
      'message', 'Cliente ativo não ocupa vaga: já não sai no rodízio');
  END IF;

  IF EXISTS (SELECT 1 FROM public.carteira_protecoes
             WHERE customer_id = p_customer_id AND encerrada_em IS NULL) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_PROTEGIDA');
  END IF;

  -- uma vez por ciclo: proteção encerrada sem compra depois da última compra (ou sem compra nenhuma)
  IF EXISTS (
    SELECT 1 FROM public.carteira_protecoes
    WHERE customer_id = p_customer_id
      AND encerrada_em IS NOT NULL
      AND motivo_fim <> 'COMPROU'
      AND (v_ultima_compra IS NULL OR protegida_em > v_ultima_compra)
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_FOI_PROTEGIDA',
      'message', 'Esta empresa já usou a proteção neste ciclo; só volta a poder depois de uma nova compra');
  END IF;

  SELECT count(*) INTO v_ativas FROM public.carteira_protecoes
  WHERE vendedor_id = v_vendedor AND encerrada_em IS NULL;

  IF v_ativas >= v_max THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'LIMITE_ATINGIDO',
      'vagas_usadas', v_ativas, 'vagas_max', v_max);
  END IF;

  v_expira := (CURRENT_DATE + make_interval(months => v_meses))::date;

  INSERT INTO public.carteira_protecoes
    (customer_id, company_id, vendedor_id, protegida_em, expira_em, criada_por)
  VALUES
    (p_customer_id, v_customer.company_id, v_vendedor, CURRENT_DATE, v_expira, v_uid)
  RETURNING id INTO v_id;

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (p_customer_id, v_customer.company_id, 'CARTEIRA_PROTEGIDA', CURRENT_DATE, v_vendedor,
    jsonb_build_object('protecao_id', v_id, 'expira_em', v_expira));

  RETURN jsonb_build_object('status', 'success', 'protecao_id', v_id, 'expira_em', v_expira,
    'vagas_usadas', v_ativas + 1, 'vagas_max', v_max);
END;
$function$
