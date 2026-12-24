CREATE OR REPLACE FUNCTION public.cadastro_papel_empresa(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN (c.is_customer IS TRUE)::int + (c.is_supplier IS TRUE)::int + (c.is_carrier IS TRUE)::int <> 1 THEN NULL
    WHEN c.is_customer THEN 'cliente'
    WHEN c.is_carrier THEN 'transportadora'
    WHEN EXISTS (SELECT 1 FROM public.suppliers s
                  WHERE s.company_id = c.id AND s.tipo_fornecedor = 'prestador de serviço') THEN 'prestador'
    ELSE 'fornecedor'
  END
  FROM public.companies c
  WHERE c.id = p_company_id AND c.deleted_at IS NULL
$function$
