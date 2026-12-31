CREATE OR REPLACE FUNCTION public.fn_entity_relationships_pontas_fixas()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF current_user <> 'authenticated' THEN
    RETURN NEW;
  END IF;
  IF (NEW.from_type, NEW.from_id, NEW.to_type, NEW.to_id, NEW.created_by)
       IS DISTINCT FROM (OLD.from_type, OLD.from_id, OLD.to_type, OLD.to_id, OLD.created_by) THEN
    RAISE EXCEPTION 'As pontas do vínculo não mudam: encerre e crie outro' USING ERRCODE = '42501';
  END IF;
  IF OLD.ended_at IS NOT NULL AND (NEW.ended_at IS NULL OR NEW.ended_at > OLD.ended_at) THEN
    RAISE EXCEPTION 'Vínculo encerrado não volta: crie outro' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END;
$function$
