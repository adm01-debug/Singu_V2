CREATE OR REPLACE FUNCTION public.zapp_disc_concluir(p_ids uuid[], p_status text)
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_n int;
BEGIN
  IF p_status NOT IN ('done', 'failed') THEN
    RAISE EXCEPTION 'status inválido: %', p_status;
  END IF;
  UPDATE public.whatsapp_messages
     SET metadata = metadata || jsonb_build_object('disc', p_status), updated_at = now()
   WHERE id = ANY(p_ids) AND (metadata->>'disc') = 'pending';
  GET DIAGNOSTICS v_n = ROW_COUNT;
  RETURN v_n;
END;
$function$
