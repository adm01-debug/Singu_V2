CREATE OR REPLACE FUNCTION public.fn_contato_editavel(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = p_contact_id AND c.deleted_at IS NULL
    AND (c.user_id = auth.uid() OR c.company_id IN (SELECT public.fn_carteira_minhas_empresas()) OR public.fn_gestao_com_segundo_fator()
         OR EXISTS (SELECT 1 FROM public.user_contacts_link l WHERE l.contact_id = c.id AND l.user_id = auth.uid() AND l.shared_by = c.user_id AND l.permission IN ('edit', 'admin'))))
$function$
