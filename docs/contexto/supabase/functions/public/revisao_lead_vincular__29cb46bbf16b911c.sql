CREATE OR REPLACE FUNCTION public.revisao_lead_vincular(p_caso_id uuid, p_escolha uuid, p_motivo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF public.fn_revisao_lead_abrir(p_caso_id) <> 'pendente' THEN
    RAISE EXCEPTION 'Este caso já foi decidido' USING ERRCODE = '55000';
  END IF;
  IF p_escolha IS NULL THEN
    RAISE EXCEPTION 'Escolha qual cadastro é o certo' USING ERRCODE = '22023';
  END IF;
  PERFORM public.fn_lead_vinculo_aplicar(p_caso_id, p_escolha, p_motivo);
  UPDATE public.fila_revisao SET status = 'aprovada', decidido_por = auth.uid(), decidido_em = now(), motivo = nullif(btrim(coalesce(p_motivo, '')), '') WHERE id = p_caso_id;
  RETURN jsonb_build_object('status', 'success');
END;
$function$
