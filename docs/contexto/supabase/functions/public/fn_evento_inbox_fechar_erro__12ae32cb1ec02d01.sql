CREATE OR REPLACE FUNCTION public.fn_evento_inbox_fechar_erro()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.evento_inbox_erros e SET resolvido_em = NEW.processado_em
   WHERE e.evento_id = NEW.evento_id AND e.resolvido_em IS NULL;
  RETURN NULL;
END;
$function$
