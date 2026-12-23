CREATE OR REPLACE FUNCTION public.fn_carteira_teve_contato(p_company_id uuid, p_vendedor_id integer, p_desde date)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.interactions i
    WHERE (i.company_id = p_company_id
           OR i.contact_id IN (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = p_company_id))
      AND COALESCE(i.data_interacao, i.created_at) >= p_desde
      AND (i.usuario_responsavel_id = p_vendedor_id
           OR i.user_id IN (SELECT pr.id FROM public.profiles pr WHERE pr.bitrix_user_id = p_vendedor_id)
           OR i.created_by IN (SELECT pr.id FROM public.profiles pr WHERE pr.bitrix_user_id = p_vendedor_id))
  );
$function$
