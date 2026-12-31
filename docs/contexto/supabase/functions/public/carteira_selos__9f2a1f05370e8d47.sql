CREATE OR REPLACE FUNCTION public.carteira_selos(p_company_ids uuid[])
 RETURNS TABLE(company_id uuid, customer_id uuid, eh_sua boolean, situacao text, dias_sem_compra integer, dias_na_carteira integer, protegida boolean, protecao_expira_em date, saida_em date, dias_para_sair integer, saida_tipo text, rodizio_trava text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_vendedor integer;
  v_gestor boolean;
  v_ids uuid[];
BEGIN
  IF auth.uid() IS NULL OR p_company_ids IS NULL OR cardinality(p_company_ids) = 0 THEN
    RETURN;
  END IF;
  v_vendedor := public.fn_usuario_app_id();
  v_gestor := public.fn_eh_gestor_ou_admin();
  IF v_vendedor IS NULL AND NOT v_gestor THEN
    RETURN;
  END IF;

  SELECT array_agg(c.id) INTO v_ids
  FROM public.customers c
  WHERE c.company_id = ANY (p_company_ids[1:200]) AND c.deleted_at IS NULL
    AND (v_gestor OR c.vendedor_id = v_vendedor);

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.company_id, s.customer_id, (v_vendedor IS NOT NULL AND s.vendedor_id = v_vendedor),
         s.situacao, s.dias_sem_compra, s.dias_na_carteira, s.protegida, s.protecao_expira_em,
         s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava
  FROM public.fn_carteira_situacao(v_ids) s;
END;
$function$
