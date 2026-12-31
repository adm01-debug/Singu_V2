CREATE OR REPLACE FUNCTION public.fn_vinculos_seguir_fusao()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_tipo public.entity_type;
  v_fica uuid;
BEGIN
  IF TG_TABLE_NAME = 'contacts' THEN
    v_tipo := 'contact';
    v_fica := NEW.duplicate_of;
  ELSE
    v_tipo := 'company';
    v_fica := CASE WHEN coalesce(NEW.merge_notes->>'merged_into', '') ~ '^[0-9a-fA-F-]{36}$'
                   THEN (NEW.merge_notes->>'merged_into')::uuid END;
  END IF;
  IF v_fica IS NULL OR v_fica = NEW.id OR NEW.deleted_at IS NULL THEN
    RETURN NULL;
  END IF;
  -- O que viraria repetido, ou ligaria a empresa a ela mesma, é encerrado e fica no histórico.
  UPDATE public.entity_relationships r SET ended_at = greatest(current_date, r.started_at), updated_at = now()
   WHERE r.ended_at IS NULL
     AND ((r.from_type = v_tipo AND r.from_id = NEW.id) OR (r.to_type = v_tipo AND r.to_id = NEW.id))
     AND (  (r.from_type = v_tipo AND r.from_id = v_fica) OR (r.to_type = v_tipo AND r.to_id = v_fica)
         OR EXISTS (SELECT 1 FROM public.entity_relationships x
              WHERE x.ended_at IS NULL AND x.id <> r.id AND x.role = r.role
                AND x.from_type = r.from_type AND x.to_type = r.to_type
                AND x.from_id = CASE WHEN r.from_type = v_tipo AND r.from_id = NEW.id THEN v_fica ELSE r.from_id END
                AND x.to_id = CASE WHEN r.to_type = v_tipo AND r.to_id = NEW.id THEN v_fica ELSE r.to_id END));
  UPDATE public.entity_relationships r SET from_id = v_fica, updated_at = now()
   WHERE r.ended_at IS NULL AND r.from_type = v_tipo AND r.from_id = NEW.id;
  UPDATE public.entity_relationships r SET to_id = v_fica, updated_at = now()
   WHERE r.ended_at IS NULL AND r.to_type = v_tipo AND r.to_id = NEW.id;
  RETURN NULL;
END;
$function$
