CREATE OR REPLACE FUNCTION public.fn_revisao_lead_abrir(p_caso_id uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_status text;
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RAISE EXCEPTION 'Só admin, gestor ou Inteligência Comercial decidem casos da fila de revisão' USING ERRCODE = '42501';
  END IF;
  SELECT f.status INTO v_status FROM public.fila_revisao f WHERE f.id = p_caso_id AND f.tipo = 'lead_bitrix_vinculo' FOR UPDATE;
  IF v_status IS NULL THEN
    RAISE EXCEPTION 'Caso não encontrado' USING ERRCODE = '22023';
  END IF;
  RETURN v_status;
END;
$function$
