CREATE OR REPLACE FUNCTION public.fn_entity_relationships_um_principal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.entity_relationships SET is_primary = false
   WHERE from_type = NEW.from_type AND from_id = NEW.from_id AND role = NEW.role AND id <> NEW.id AND is_primary;
  RETURN NULL;
END;
$function$
