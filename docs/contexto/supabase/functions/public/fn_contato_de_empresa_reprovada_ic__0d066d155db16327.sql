CREATE OR REPLACE FUNCTION public.fn_contato_de_empresa_reprovada_ic(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    WHERE c.id = p_contact_id
      AND c.company_id IS NOT NULL
      AND EXISTS (
        SELECT 1 FROM public.companies co
        WHERE co.id = c.company_id AND co.ic_reprovada_em IS NOT NULL
      )
  );
$function$
