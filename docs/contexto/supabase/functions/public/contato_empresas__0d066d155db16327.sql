CREATE OR REPLACE FUNCTION public.contato_empresas(p_contact_id uuid)
 RETURNS TABLE(vinculo_id uuid, company_id uuid, empresa text, papel text, cargo text, principal boolean, desde date, abre_ficha boolean)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT NULL::uuid, c.id, c.nome_crm, 'employee_of', ct.role_title, true, NULL::date, true
    FROM public.contacts ct JOIN public.companies c ON c.id = ct.company_id
   WHERE ct.id = p_contact_id
  UNION ALL
  SELECT r.id, r.to_id, coalesce(c.nome_crm, 'Empresa de outra carteira'), r.role::text, r.metadata->>'cargo', false, r.started_at, c.id IS NOT NULL
    FROM public.entity_relationships r LEFT JOIN public.companies c ON c.id = r.to_id
   WHERE r.from_type = 'contact' AND r.from_id = p_contact_id AND r.to_type = 'company'
     AND (r.ended_at IS NULL OR r.ended_at > current_date) AND c.deleted_at IS NULL
   ORDER BY 6 DESC, 3
$function$
