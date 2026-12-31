CREATE OR REPLACE FUNCTION public.ic_fila_listar(p_incluir_decididas boolean DEFAULT false)
 RETURNS TABLE(validacao_id uuid, customer_id uuid, company_id uuid, empresa text, cnpj text, vendedor_nome text, entrou_em timestamp with time zone, prazo date, dias_para_prazo integer, atrasada boolean, status text, motivo text, decidido_em timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fn_pode_ver_reprovadas_ic() THEN
    RETURN;
  END IF;
  RETURN QUERY
  SELECT v.id, v.customer_id, v.company_id, coalesce(co.nome_fantasia, co.nome_crm), co.cnpj, u.name, v.entrou_em, v.prazo,
         v.prazo - CURRENT_DATE, (v.status = 'PENDENTE' AND v.prazo < CURRENT_DATE),
         v.status, v.motivo, v.decidido_em
  FROM public.validacoes_ic v
  LEFT JOIN public.companies co ON co.id = v.company_id
  LEFT JOIN public.users u ON u.id = v.vendedor_id
  WHERE v.status = 'PENDENTE'
     OR (p_incluir_decididas AND v.decidido_em > now() - interval '90 days')
  ORDER BY (v.status = 'PENDENTE') DESC, v.prazo ASC, v.entrou_em ASC
  LIMIT 1000;
END;
$function$
