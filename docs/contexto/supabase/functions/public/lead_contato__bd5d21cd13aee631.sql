CREATE OR REPLACE FUNCTION public.lead_contato(p_lead_id uuid)
 RETURNS TABLE(nome text, cargo text, empresa text, telefone text, email text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT btrim(concat_ws(' ', ct.first_name, ct.last_name)), ct.role_title, emp.nome_crm,
         (SELECT p.numero FROM public.contact_phones p
           WHERE p.contact_id = ct.id AND coalesce(p.phone_type::text, '') NOT IN ('celular_pessoal', 'invalido')
             AND (p.numero_da_empresa OR (p.phone_type::text = 'fixo_comercial' AND p.numero_normalizado ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$'))
           ORDER BY p.is_primary DESC NULLS LAST, p.created_at, p.id LIMIT 1)::text,
         (SELECT m.email FROM public.contact_emails m
           WHERE m.contact_id = ct.id AND m.email_type::text IN ('corporativo', 'comercial', 'compras', 'financeiro', 'marketing', 'nfe')
           ORDER BY m.is_primary DESC NULLS LAST, m.created_at, m.id LIMIT 1)::text
    FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id
    JOIN public.contacts ct ON ct.id = l.contact_id AND ct.deleted_at IS NULL
    LEFT JOIN public.companies emp ON emp.id = ct.company_id AND emp.deleted_at IS NULL
   WHERE l.id = p_lead_id AND l.deleted_at IS NULL AND l.status IS DISTINCT FROM 'desqualificado'
     AND l.owner_id = auth.uid() AND NOT public.fn_empresa_reprovada_ic(ct.company_id)
$function$
