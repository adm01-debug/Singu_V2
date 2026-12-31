CREATE OR REPLACE FUNCTION public.fn_lead_acao_do_vendedor()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.lead_entradas SET ultima_acao_em = now(), prazo_em = NULL, alerta_parado_em = NULL WHERE lead_id = NEW.id;
  IF FOUND AND NEW.data_primeiro_contato IS NULL AND NEW.status IS DISTINCT FROM 'desqualificado' THEN
    UPDATE public.leads SET data_primeiro_contato = now() WHERE id = NEW.id;
  END IF;
  RETURN NULL;
END;
$function$
