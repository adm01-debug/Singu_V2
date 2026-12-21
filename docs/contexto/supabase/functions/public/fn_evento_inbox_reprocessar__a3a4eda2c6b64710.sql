CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
 RETURNS TABLE(evento_id uuid, tipo text, resultado text)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  r public.evento_inbox;
  v_resultado text;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT * FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    BEGIN
      v_resultado := public.fn_evento_inbox_aplicar(r);
    EXCEPTION WHEN OTHERS THEN
      v_resultado := 'ERRO: ' || SQLERRM;
    END;
    IF v_resultado = 'OK' THEN
      UPDATE public.evento_inbox e SET processado_em = now() WHERE e.evento_id = r.evento_id;
    END IF;
    evento_id := r.evento_id; tipo := r.tipo; resultado := v_resultado;
    RETURN NEXT;
  END LOOP;
END;
$function$
