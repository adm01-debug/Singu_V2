CREATE OR REPLACE FUNCTION public.fn_vinculo_contato_e_meu(p_from_type entity_type, p_from_id uuid, p_to_type entity_type, p_to_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (SELECT 1 FROM public.contacts c
                  WHERE c.user_id = auth.uid()
                    AND c.id IN (CASE WHEN p_from_type = 'contact' THEN p_from_id END, CASE WHEN p_to_type = 'contact' THEN p_to_id END))
$function$
