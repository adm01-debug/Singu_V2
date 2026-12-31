CREATE OR REPLACE FUNCTION public.eventos_tratador_do_sistema(p_evento_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_evento public.evento_inbox;
  v_resultado text;
BEGIN
  SELECT * INTO v_evento FROM public.evento_inbox e WHERE e.evento_id = p_evento_id;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;
  IF v_evento.tipo = 'lead.captado' THEN
    v_resultado := public.fn_evento_inbox_aplicar_lead(v_evento);
  ELSE
    v_resultado := public.fn_evento_inbox_aplicar(v_evento);
  END IF;
  IF v_resultado IS DISTINCT FROM 'OK' AND v_resultado IS DISTINCT FROM 'IGNORADO' THEN
    RAISE EXCEPTION '%', coalesce(v_resultado, 'SEM_RESULTADO');
  END IF;
  -- IGNORADO em tipo que o Singu conhece e decisao da regra (ligacao de ramal); em tipo que ele nao
  -- conhece, e aviso sem quem trate: fica visivel ate alguem tratar (kit 0.23.0).
  IF v_resultado = 'IGNORADO' AND v_evento.tipo NOT IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida',
       'pagamento.efetuado', 'ocorrencia.aberta', 'ligacao.registrada', 'kit.rota.teste') THEN
    RETURN jsonb_build_object('resultado', v_resultado, 'sem_tratador', true);
  END IF;
  RETURN jsonb_build_object('resultado', v_resultado);
END;
$function$
