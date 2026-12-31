CREATE OR REPLACE FUNCTION public.fn_evento_inbox_reprocessar(p_limite integer DEFAULT 200)
 RETURNS TABLE(evento_id uuid, tipo text, resultado text)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  r record;
  v_ret jsonb;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;
  FOR r IN
    SELECT e.evento_id AS id, e.tipo AS t FROM public.evento_inbox e
     WHERE e.processado_em IS NULL
       AND e.tipo IN ('pedido.formalizado', 'orcamento.enviado', 'compra.emitida', 'pagamento.efetuado', 'ocorrencia.aberta',
                      'ligacao.registrada', 'lead.captado')
     ORDER BY e.recebido_em LIMIT greatest(p_limite, 1)
  LOOP
    v_ret := public.evento_inbox_processar(r.id, NULL);
    evento_id := r.id; tipo := r.t;
    resultado := coalesce(v_ret->>'resultado',
                          (SELECT x.erro FROM public.evento_inbox_erros x WHERE x.evento_id = r.id AND x.resolvido_em IS NULL),
                          'OK');
    RETURN NEXT;
  END LOOP;
END;
$function$
