CREATE OR REPLACE FUNCTION public.compare_entity_versions(p_entity_type text, p_entity_id uuid, p_version1_id uuid, p_version2_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_v1   record;
  v_v2   record;
  v_diff jsonb := '{}'::jsonb;
BEGIN
  SELECT * INTO v_v1 FROM audit_log WHERE id = p_version1_id;
  SELECT * INTO v_v2 FROM audit_log WHERE id = p_version2_id;

  IF v_v1 IS NULL OR v_v2 IS NULL THEN
    RETURN jsonb_build_object('error', 'Version not found');
  END IF;

  -- Uniao das chaves dos dois lados: uma chave que existe so em um deles tambem e diferenca.
  SELECT COALESCE(
           jsonb_object_agg(
             c.k,
             jsonb_build_object('de', v_v1.new_data -> c.k, 'para', v_v2.new_data -> c.k)
           ),
           '{}'::jsonb
         )
    INTO v_diff
    FROM (
      SELECT k FROM jsonb_object_keys(COALESCE(v_v1.new_data, '{}'::jsonb)) k
      UNION
      SELECT k FROM jsonb_object_keys(COALESCE(v_v2.new_data, '{}'::jsonb)) k
    ) c
   WHERE COALESCE(v_v1.new_data -> c.k, 'null'::jsonb)
         IS DISTINCT FROM COALESCE(v_v2.new_data -> c.k, 'null'::jsonb);

  RETURN jsonb_build_object(
    'entity_type', p_entity_type,
    'entity_id', p_entity_id,
    'version1', jsonb_build_object(
      'id', v_v1.id,
      'action', v_v1.action,
      'data', v_v1.new_data,
      'date', v_v1.created_at
    ),
    'version2', jsonb_build_object(
      'id', v_v2.id,
      'action', v_v2.action,
      'data', v_v2.new_data,
      'date', v_v2.created_at
    ),
    'differences', v_diff
  );
END;
$function$
