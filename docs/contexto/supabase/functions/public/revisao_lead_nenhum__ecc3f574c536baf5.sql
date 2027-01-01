CREATE OR REPLACE FUNCTION public.revisao_lead_nenhum(p_caso_id uuid, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF public.fn_revisao_lead_abrir(p_caso_id) <> 'pendente' THEN
    RAISE EXCEPTION 'Este caso já foi decidido' USING ERRCODE = '55000';
  END IF;
  IF length(btrim(coalesce(p_motivo, ''))) NOT BETWEEN 3 AND 1000 THEN
    RAISE EXCEPTION 'Diga por que nenhum destes serve' USING ERRCODE = '22023';
  END IF;
  INSERT INTO public.lead_vinculo_revisao (caso_id, acao, motivo, feito_por) VALUES (p_caso_id, 'nenhum', btrim(p_motivo), auth.uid());
  RETURN jsonb_build_object('status', 'success');
END;
$function$
