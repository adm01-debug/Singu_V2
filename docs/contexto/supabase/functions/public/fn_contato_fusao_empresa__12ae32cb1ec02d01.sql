CREATE OR REPLACE FUNCTION public.fn_contato_fusao_empresa()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.empresa_do_certo := (SELECT c.company_id FROM public.contacts c WHERE c.id = NEW.contato_fica_id);
  ELSE
    -- Só o lead que voltou para o contato arquivado e ainda está com a empresa que a junção lhe deu.
    UPDATE public.leads l SET company_id = (x->>'company_id')::uuid
      FROM jsonb_array_elements(NEW.leads_antes) x
     WHERE l.id = (x->>'id')::uuid AND l.contact_id = NEW.contato_arquivado_id
       AND l.company_id = NEW.empresa_do_certo AND l.company_id IS DISTINCT FROM (x->>'company_id')::uuid;
  END IF;
  RETURN NEW;
END;
$function$
