CREATE OR REPLACE FUNCTION public.fn_vinculo_ponta_minha(p_tipo entity_type, p_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.has_role(auth.uid(), 'admin'::public.app_role)
    OR CASE p_tipo
         WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies c WHERE c.id = p_id AND c.deleted_at IS NULL)
         ELSE EXISTS (SELECT 1 FROM public.contacts c
                       WHERE c.id = p_id AND c.deleted_at IS NULL
                         AND (c.user_id = auth.uid() OR c.company_id IN (SELECT public.fn_carteira_minhas_empresas())
                              OR public.has_role(auth.uid(), 'manager'::public.app_role)))
       END
$function$
