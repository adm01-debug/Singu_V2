CREATE OR REPLACE FUNCTION public.validate_entity_relationship()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_existe boolean;
BEGIN
  IF TG_OP = 'INSERT' OR (NEW.from_type, NEW.from_id) IS DISTINCT FROM (OLD.from_type, OLD.from_id) THEN
    v_existe := CASE NEW.from_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies WHERE id = NEW.from_id)
                                   ELSE EXISTS (SELECT 1 FROM public.contacts WHERE id = NEW.from_id) END;
    IF NOT v_existe THEN RAISE EXCEPTION 'from entity % % não existe', NEW.from_type, NEW.from_id; END IF;
  END IF;
  IF TG_OP = 'INSERT' OR (NEW.to_type, NEW.to_id) IS DISTINCT FROM (OLD.to_type, OLD.to_id) THEN
    v_existe := CASE NEW.to_type WHEN 'company' THEN EXISTS (SELECT 1 FROM public.companies WHERE id = NEW.to_id)
                                 ELSE EXISTS (SELECT 1 FROM public.contacts WHERE id = NEW.to_id) END;
    IF NOT v_existe THEN RAISE EXCEPTION 'to entity % % não existe', NEW.to_type, NEW.to_id; END IF;
  END IF;
  RETURN NEW;
END;
$function$
