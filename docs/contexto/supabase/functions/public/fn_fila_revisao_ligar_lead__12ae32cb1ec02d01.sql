CREATE OR REPLACE FUNCTION public.fn_fila_revisao_ligar_lead()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.lead_vinculo_revisao v WHERE v.caso_id = NEW.id AND v.acao = 'ligou' AND v.desfeito_em IS NULL) THEN
    PERFORM public.fn_lead_vinculo_aplicar(NEW.id, NULL, NEW.motivo);
  END IF;
  RETURN NULL;
END;
$function$
