CREATE OR REPLACE FUNCTION public.fn_rodizio_cliente_retido(p_customer_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
      SELECT 1 FROM public.carteira_protecoes p
      WHERE p.customer_id = p_customer_id AND p.encerrada_em IS NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      JOIN public.companies co ON co.id = c.company_id
      WHERE c.id = p_customer_id AND co.ic_reprovada_em IS NOT NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.customers c
      WHERE c.id = p_customer_id
        AND c.origem_cadastro = 'CADASTRO_VENDEDOR'
        AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = c.id)
        AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                        WHERE v.customer_id = c.id AND v.status = 'APROVADA')
    );
$function$
