CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_fornecedor(p_evento evento_inbox)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_ref text := nullif(p_evento.ids->>'supply_pedido_compra_id', '');
  v_forn text := coalesce(p_evento.ids->>'singu_fornecedor_id', '');
  v_empresa uuid;
  v_fornecedor uuid;
  v_compra uuid;
  v_itens jsonb;
  v_resultado text;
  r public.evento_inbox;
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
BEGIN
  IF v_ref IS NULL THEN
    RETURN 'SEM_COMPRA';
  END IF;

  IF p_evento.tipo = 'compra.emitida' THEN
    IF v_forn !~ c_uuid THEN
      RETURN 'SEM_FORNECEDOR_DO_SINGU';
    END IF;
    -- o id pode ser o do cadastro de fornecedor ou o da empresa marcada como fornecedora
    SELECT s.id, s.company_id INTO v_fornecedor, v_empresa FROM public.suppliers s WHERE s.id = v_forn::uuid;
    IF v_empresa IS NULL THEN
      SELECT c.id INTO v_empresa FROM public.companies c WHERE c.id = v_forn::uuid;
      SELECT s.id INTO v_fornecedor FROM public.suppliers s WHERE s.company_id = v_empresa ORDER BY s.created_at LIMIT 1;
    END IF;
    IF v_empresa IS NULL THEN
      RETURN 'FORNECEDOR_NAO_ENCONTRADO';
    END IF;
    v_itens := CASE WHEN jsonb_typeof(p_evento.dados->'itens') = 'array' THEN p_evento.dados->'itens' ELSE '[]'::jsonb END;
    INSERT INTO public.supplier_purchases
      (company_id, supplier_id, origem, origem_compra_id, numero, emitida_em, previsao_chegada, valor_total,
       moeda, qtd_itens, pedidos_champions, raw)
    VALUES
      (v_empresa, v_fornecedor, 'SUPPLY', v_ref, p_evento.dados->>'numero',
       coalesce(nullif(p_evento.dados->>'emitida_em', '')::timestamptz, p_evento.ocorrido_em, now()),
       nullif(p_evento.dados->>'previsao_chegada', '')::timestamptz,
       nullif(p_evento.dados->>'valor_total', '')::numeric(14,2),
       nullif(p_evento.dados->>'moeda', ''),
       jsonb_array_length(v_itens),
       coalesce(ARRAY(SELECT DISTINCT i->>'champions_pedido_id' FROM jsonb_array_elements(v_itens) i
                       WHERE nullif(i->>'champions_pedido_id', '') IS NOT NULL ORDER BY 1), '{}'),
       jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
    ON CONFLICT (origem, origem_compra_id) DO UPDATE SET
      -- reemissão da mesma ordem: vale o dado mais recente; a data de emissão original é preservada
      numero = coalesce(EXCLUDED.numero, public.supplier_purchases.numero),
      previsao_chegada = coalesce(EXCLUDED.previsao_chegada, public.supplier_purchases.previsao_chegada),
      valor_total = coalesce(EXCLUDED.valor_total, public.supplier_purchases.valor_total),
      moeda = coalesce(EXCLUDED.moeda, public.supplier_purchases.moeda),
      qtd_itens = EXCLUDED.qtd_itens,
      pedidos_champions = EXCLUDED.pedidos_champions,
      raw = EXCLUDED.raw,
      updated_at = now();
    -- pagamento ou ocorrência que chegou antes da compra estava esperando por ela
    FOR r IN
      SELECT * FROM public.evento_inbox e
       WHERE e.processado_em IS NULL AND e.tipo IN ('pagamento.efetuado', 'ocorrencia.aberta')
         AND e.ids->>'supply_pedido_compra_id' = v_ref AND e.evento_id <> p_evento.evento_id
       ORDER BY e.recebido_em
    LOOP
      BEGIN
        v_resultado := public.fn_evento_inbox_aplicar_fornecedor(r);
      EXCEPTION WHEN OTHERS THEN
        v_resultado := 'ERRO';
      END;
      IF v_resultado = 'OK' THEN
        UPDATE public.evento_inbox e SET processado_em = now() WHERE e.evento_id = r.evento_id;
      END IF;
    END LOOP;
    RETURN 'OK';
  END IF;

  SELECT p.id INTO v_compra FROM public.supplier_purchases p WHERE p.origem = 'SUPPLY' AND p.origem_compra_id = v_ref;
  IF v_compra IS NULL THEN
    RETURN 'COMPRA_NAO_ENCONTRADA';  -- fica pendente até a compra.emitida chegar
  END IF;

  IF p_evento.tipo = 'pagamento.efetuado' THEN
    IF nullif(p_evento.dados->>'pagamento_id', '') IS NULL THEN
      RETURN 'SEM_PAGAMENTO';
    END IF;
    INSERT INTO public.supplier_purchase_events (purchase_id, tipo, origem_ref, ocorrido_em, valor, parcela_numero, raw)
    VALUES (v_compra, 'PAGAMENTO', p_evento.dados->>'pagamento_id',
            coalesce(nullif(p_evento.dados->>'pago_em', '')::timestamptz, p_evento.ocorrido_em, now()),
            nullif(p_evento.dados->>'valor', '')::numeric(14,2),
            nullif(p_evento.dados->>'parcela_numero', '')::integer,
            jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
    ON CONFLICT (tipo, origem_ref) DO NOTHING;
    RETURN 'OK';
  END IF;

  -- ocorrencia.aberta
  IF nullif(p_evento.dados->>'ocorrencia_id', '') IS NULL THEN
    RETURN 'SEM_OCORRENCIA';
  END IF;
  INSERT INTO public.supplier_purchase_events (purchase_id, tipo, origem_ref, ocorrido_em, quantidade, motivo, raw)
  VALUES (v_compra, 'OCORRENCIA', p_evento.dados->>'ocorrencia_id',
          coalesce(nullif(p_evento.dados->>'aberta_em', '')::timestamptz, p_evento.ocorrido_em, now()),
          nullif(p_evento.dados->>'quantidade_divergente', '')::numeric,
          left(p_evento.dados->>'motivo', 500),
          jsonb_build_object('evento_id', p_evento.evento_id, 'ids', p_evento.ids))
  ON CONFLICT (tipo, origem_ref) DO NOTHING;
  RETURN 'OK';
END;
$function$
