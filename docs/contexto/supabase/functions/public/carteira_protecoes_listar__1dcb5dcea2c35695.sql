CREATE OR REPLACE FUNCTION public.carteira_protecoes_listar(p_incluir_encerradas boolean DEFAULT false)
 RETURNS TABLE(protecao_id uuid, customer_id uuid, company_id uuid, empresa text, vendedor_id integer, vendedor_nome text, protegida_em date, expira_em date, encerrada_em timestamp with time zone, motivo_fim text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fn_eh_gestor_ou_admin() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT p.id, p.customer_id, p.company_id, coalesce(co.nome_fantasia, co.nome_crm), p.vendedor_id, u.name, p.protegida_em, p.expira_em,
         p.encerrada_em, p.motivo_fim
  FROM public.carteira_protecoes p
  LEFT JOIN public.companies co ON co.id = p.company_id
  LEFT JOIN public.users u ON u.id = p.vendedor_id
  WHERE p.encerrada_em IS NULL
     OR (p_incluir_encerradas AND p.encerrada_em > now() - interval '90 days')
  ORDER BY (p.encerrada_em IS NULL) DESC, u.name, p.expira_em
  LIMIT 2000;
END;
$function$
