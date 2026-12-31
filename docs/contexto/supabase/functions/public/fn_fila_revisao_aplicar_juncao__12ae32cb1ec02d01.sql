CREATE OR REPLACE FUNCTION public.fn_fila_revisao_aplicar_juncao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_fica uuid := (NEW.payload->'referencias'->>'company_id')::uuid;
  v_arquiva uuid := (NEW.payload->'referencias'->>'arquiva_id')::uuid;
BEGIN
  -- Já resolvido por outro caminho: só fica registrada a decisão.
  IF (SELECT count(*) FROM public.companies c WHERE c.id IN (v_fica, v_arquiva) AND c.deleted_at IS NULL) = 2 THEN
    PERFORM public.empresa_juntar_duplicada(v_fica, v_arquiva, coalesce(NEW.motivo, 'Aprovado na fila de revisão'), NEW.id);
  END IF;
  RETURN NULL;
END;
$function$
