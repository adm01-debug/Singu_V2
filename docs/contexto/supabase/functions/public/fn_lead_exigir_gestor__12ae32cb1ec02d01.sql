CREATE OR REPLACE FUNCTION public.fn_lead_exigir_gestor()
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fn_leads_cuida_da_fila() THEN
    RAISE EXCEPTION 'Só o gestor comercial, ou o administrador com segundo fator, distribui lead' USING ERRCODE = '42501';
  END IF;
END;
$function$
