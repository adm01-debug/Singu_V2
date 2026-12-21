CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar(p_evento evento_inbox)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_empresa uuid;
  v_contato uuid;
  v_ref text;
  v_orc text;
  v_quando timestamptz;
  v_res jsonb;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
  IF p_evento.tipo IN ('compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta') THEN
    RETURN public.fn_evento_inbox_aplicar_fornecedor(p_evento);
  END IF;
  IF p_evento.tipo = 'ligacao.registrada' THEN
    RETURN public.fn_evento_inbox_aplicar_ligacao(p_evento);
  END IF;
  IF p_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado') THEN
    RETURN 'IGNORADO';  -- tipo que o Singu recebe mas não transforma em registro
  END IF;

  IF coalesce(p_evento.ids->>'singu_empresa_id', '') !~ c_uuid THEN
    RETURN 'SEM_EMPRESA_DO_SINGU';
  END IF;
  SELECT id INTO v_empresa FROM public.companies WHERE id = (p_evento.ids->>'singu_empresa_id')::uuid;
  IF v_empresa IS NULL THEN
    RETURN 'EMPRESA_NAO_ENCONTRADA';
  END IF;
  IF coalesce(p_evento.ids->>'singu_contato_id', '') ~ c_uuid THEN
    SELECT id INTO v_contato FROM public.contacts WHERE id = (p_evento.ids->>'singu_contato_id')::uuid;
  END IF;

  IF p_evento.tipo = 'pedido.formalizado' THEN
    v_ref := nullif(p_evento.ids->>'champions_pedido_id', '');
    v_quando := coalesce(nullif(p_evento.dados->>'formalizado_em', '')::timestamptz, p_evento.ocorrido_em, now());
    IF v_ref IS NULL THEN
      RETURN 'SEM_PEDIDO';
    END IF;
    v_res := public.registrar_pedido_erp(jsonb_build_object(
      'company_id', v_empresa,
      'pedido_id', v_ref,
      'data_pedido', (v_quando AT TIME ZONE 'America/Sao_Paulo')::date,
      'valor', p_evento.dados->>'valor_total',
      'origem', 'ERP',
      'evento_id', p_evento.evento_id,
      'ids', p_evento.ids,
      'dados', p_evento.dados));
    IF v_res->>'status' = 'error' THEN
      RETURN v_res->>'code';
    END IF;
    IF v_contato IS NOT NULL THEN
      UPDATE public.customer_purchases SET contact_id = v_contato
       WHERE origem = 'ERP' AND origem_pedido_id = v_ref AND contact_id IS NULL;
    END IF;
    -- o contrato do pedido.formalizado fecha `ids`; o orçamento de origem viaja em `dados`
    v_orc := coalesce(nullif(p_evento.dados->>'gifts_orcamento_id', ''), nullif(p_evento.ids->>'gifts_orcamento_id', ''));
    IF v_orc IS NOT NULL THEN
      UPDATE public.customer_quotes SET pedido_id = v_ref, convertido_em = v_quando, updated_at = now()
       WHERE origem = 'GIFTS' AND origem_orcamento_id = v_orc AND pedido_id IS NULL;
    END IF;
    RETURN 'OK';
  END IF;

  -- orcamento.enviado
  v_ref := nullif(p_evento.ids->>'gifts_orcamento_id', '');
  IF v_ref IS NULL THEN
    RETURN 'SEM_ORCAMENTO';
  END IF;
  v_quando := coalesce(nullif(p_evento.dados->>'enviado_em', '')::timestamptz, p_evento.ocorrido_em, now());
  INSERT INTO public.customer_quotes
    (company_id, contact_id, origem, origem_orcamento_id, numero, enviado_em, validade, valor_total, canais, raw)
  VALUES
    (v_empresa, v_contato, 'GIFTS', v_ref, p_evento.dados->>'numero', v_quando,
     nullif(p_evento.dados->>'validade', '')::date,
     nullif(p_evento.dados->>'valor_total', '')::numeric(14,2),
     coalesce(ARRAY(SELECT jsonb_array_elements_text(
       CASE WHEN jsonb_typeof(p_evento.dados->'canais') = 'array' THEN p_evento.dados->'canais' ELSE '[]'::jsonb END)), '{}'),
     jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids, 'dados', p_evento.dados))
  ON CONFLICT (origem, origem_orcamento_id) DO UPDATE SET
    -- reenvio do mesmo orçamento: vale o envio mais recente; o vínculo com o pedido é preservado
    contact_id = coalesce(EXCLUDED.contact_id, public.customer_quotes.contact_id),
    numero = coalesce(EXCLUDED.numero, public.customer_quotes.numero),
    enviado_em = GREATEST(EXCLUDED.enviado_em, public.customer_quotes.enviado_em),
    validade = coalesce(EXCLUDED.validade, public.customer_quotes.validade),
    valor_total = coalesce(EXCLUDED.valor_total, public.customer_quotes.valor_total),
    canais = EXCLUDED.canais,
    raw = EXCLUDED.raw,
    updated_at = now();
  RETURN 'OK';
END;
$function$
