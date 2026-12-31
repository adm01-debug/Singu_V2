CREATE OR REPLACE FUNCTION public.eventos_painel_entrada(p_pendentes boolean DEFAULT false, p_limite integer DEFAULT 100)
 RETURNS TABLE(evento_id uuid, tipo text, origem text, ocorrido_em timestamp with time zone, recebido_em timestamp with time zone, processado_em timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT i.evento_id, i.tipo, i.origem, i.ocorrido_em, i.recebido_em, i.processado_em
    FROM public.evento_inbox i
   WHERE NOT COALESCE(p_pendentes, false) OR i.processado_em IS NULL
   ORDER BY i.recebido_em DESC
   LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500);
END
$function$
