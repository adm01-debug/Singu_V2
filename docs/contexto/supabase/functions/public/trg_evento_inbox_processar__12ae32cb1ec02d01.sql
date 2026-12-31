CREATE OR REPLACE FUNCTION public.trg_evento_inbox_processar()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_resultado text;
BEGIN
  BEGIN
    v_resultado := public.fn_evento_inbox_aplicar(NEW);
  EXCEPTION WHEN OTHERS THEN
    v_resultado := 'ERRO: ' || SQLERRM;
  END;
  IF v_resultado IN ('OK', 'IGNORADO') THEN
    NEW.processado_em := now();
  ELSE
    INSERT INTO public.integration_logs (action, direction, status, request_data, error_message)
    VALUES ('evento_inbox:' || NEW.tipo, 'inbound', 'error',
            jsonb_build_object('evento_id', NEW.evento_id, 'ids', NEW.ids), v_resultado);
  END IF;
  RETURN NEW;
END;
$function$
