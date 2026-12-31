CREATE OR REPLACE FUNCTION public.triagem_fechar_contato(p_contact_id uuid, p_company_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.contacts c
     SET tags = array_remove(c.tags, 'cadastro_pendente'),
         company_id = coalesce(c.company_id, p_company_id)
   WHERE c.id = p_contact_id AND c.deleted_at IS NULL;
  IF NOT FOUND THEN RETURN false; END IF;
  UPDATE public.tasks t SET status = 'completed', completed_at = now()
   WHERE t.contact_id = p_contact_id AND t.title LIKE 'Cadastro pendente:%'
     AND t.status IN ('pending', 'in_progress');
  RETURN true;
END;
$function$
