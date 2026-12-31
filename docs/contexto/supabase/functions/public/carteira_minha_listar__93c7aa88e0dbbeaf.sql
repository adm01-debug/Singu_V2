CREATE OR REPLACE FUNCTION public.carteira_minha_listar(p_busca text DEFAULT NULL::text, p_filtro text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0)
 RETURNS TABLE(customer_id uuid, company_id uuid, nome text, situacao text, dias_sem_compra integer, dias_na_carteira integer, protegida boolean, protecao_expira_em date, saida_em date, dias_para_sair integer, saida_tipo text, rodizio_trava text, total_count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_ids uuid[];
  v_busca text := NULLIF(btrim(COALESCE(p_busca, '')), '');
BEGIN
  IF auth.uid() IS NULL OR v_vendedor IS NULL THEN
    RETURN;
  END IF;

  SELECT array_agg(c.id) INTO v_ids
  FROM public.customers c
  JOIN public.companies co ON co.id = c.company_id
  WHERE c.vendedor_id = v_vendedor AND c.deleted_at IS NULL AND co.deleted_at IS NULL
    AND (v_busca IS NULL OR coalesce(co.nome_fantasia, co.nome_crm) ILIKE '%' || v_busca || '%' OR co.cnpj LIKE '%' || v_busca || '%');

  IF v_ids IS NULL THEN
    RETURN;
  END IF;

  RETURN QUERY
  SELECT s.customer_id, s.company_id, coalesce(co.nome_fantasia, co.nome_crm), s.situacao, s.dias_sem_compra, s.dias_na_carteira,
         s.protegida, s.protecao_expira_em, s.saida_em, s.dias_para_sair, s.saida_tipo, s.rodizio_trava,
         count(*) OVER ()
  FROM public.fn_carteira_situacao(v_ids) s
  JOIN public.companies co ON co.id = s.company_id
  WHERE p_filtro IS NULL
     OR (p_filtro = 'PROTEGIDAS' AND s.protegida)
     OR (p_filtro = 'SAINDO' AND s.dias_para_sair IS NOT NULL AND s.dias_para_sair <= 90)
  ORDER BY s.protegida DESC, s.dias_para_sair ASC NULLS LAST, coalesce(co.nome_fantasia, co.nome_crm)
  LIMIT LEAST(GREATEST(COALESCE(p_limit, 50), 1), 200) OFFSET GREATEST(COALESCE(p_offset, 0), 0);
END;
$function$
