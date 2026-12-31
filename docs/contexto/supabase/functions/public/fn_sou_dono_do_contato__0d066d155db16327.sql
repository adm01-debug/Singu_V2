CREATE OR REPLACE FUNCTION public.fn_sou_dono_do_contato(p_contact_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p_contact_id IS NOT NULL AND EXISTS (
    SELECT 1 FROM public.contacts c
    WHERE c.id = p_contact_id
      AND c.user_id = (SELECT auth.uid())
  );
$function$
