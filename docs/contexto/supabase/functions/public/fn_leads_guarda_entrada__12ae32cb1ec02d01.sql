CREATE OR REPLACE FUNCTION public.fn_leads_guarda_entrada()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF current_user <> 'authenticated' OR NOT EXISTS (SELECT 1 FROM public.lead_entradas e WHERE e.lead_id = OLD.id) THEN
    RETURN NEW;
  END IF;
  IF NEW.owner_id IS DISTINCT FROM OLD.owner_id OR NEW.created_by_id IS DISTINCT FROM OLD.created_by_id THEN
    RAISE EXCEPTION 'A troca de vendedor deste lead é feita pelo gestor, na fila de leads' USING ERRCODE = '42501';
  END IF;
  IF NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
    RAISE EXCEPTION 'Lead não se apaga: marque como desqualificado, com o motivo' USING ERRCODE = '42501';
  END IF;
  IF NEW.contact_id IS DISTINCT FROM OLD.contact_id AND NOT EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = NEW.contact_id) THEN
    RAISE EXCEPTION 'Contato não encontrado' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$
