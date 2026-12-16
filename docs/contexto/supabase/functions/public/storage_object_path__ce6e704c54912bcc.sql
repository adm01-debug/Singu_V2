CREATE OR REPLACE FUNCTION public.storage_object_path(p_valor text, p_bucket text)
 RETURNS text
 LANGUAGE plpgsql
 IMMUTABLE
AS $function$
DECLARE
  v_resto text;
  v_barra int;
  v_bucket text;
BEGIN
  IF p_valor IS NULL OR btrim(p_valor) = '' THEN
    RETURN NULL;
  END IF;
  IF position('/storage/v1/object/' IN p_valor) = 0 THEN
    RETURN ltrim(btrim(p_valor), '/');
  END IF;
  v_resto := regexp_replace(p_valor, '^.*/storage/v1/object/(sign|public|authenticated)/', '');
  v_barra := position('/' IN v_resto);
  IF v_barra = 0 THEN
    RETURN NULL;
  END IF;
  v_bucket := substr(v_resto, 1, v_barra - 1);
  IF v_bucket <> p_bucket THEN
    RETURN NULL;
  END IF;
  RETURN ltrim(split_part(substr(v_resto, v_barra + 1), '?', 1), '/');
END;
$function$
