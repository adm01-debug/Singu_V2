CREATE OR REPLACE FUNCTION public.triagem_confirmar(p_contact_id uuid, p_papel text, p_company_id uuid DEFAULT NULL::uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_papel IS NULL OR p_papel NOT IN
     ('cliente', 'fornecedor', 'prestador', 'transportadora', 'parceiro', 'concorrente', 'outro') THEN
    RAISE EXCEPTION 'Papel inválido' USING ERRCODE = '22023';
  END IF;
  UPDATE public.cadastro_triagem t
     SET status = 'confirmado', papel = p_papel, company_id = p_company_id,
         decidido_por = auth.uid(), decidido_em = now(), updated_at = now()
   WHERE t.contact_id = p_contact_id AND t.status IN ('aguardando', 'sugerido');
  IF NOT FOUND OR NOT public.triagem_fechar_contato(p_contact_id, p_company_id) THEN
    RAISE EXCEPTION 'Cadastro já triado ou sem permissão para editar' USING ERRCODE = '42501';
  END IF;
END;
$function$
