CREATE OR REPLACE FUNCTION public.fn_contato_de_empresa_reprovada_ic(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    JOIN public.companies co ON co.id = c.company_id
    WHERE c.id = p_contact_id AND co.ic_reprovada_em IS NOT NULL
  );
$function$
