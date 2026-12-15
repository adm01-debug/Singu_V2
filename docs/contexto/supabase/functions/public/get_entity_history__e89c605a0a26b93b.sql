CREATE OR REPLACE FUNCTION public.get_entity_history(p_entity_type text, p_entity_id uuid, p_limit integer DEFAULT 50)
 RETURNS TABLE(log_id uuid, action text, changed_fields text[], old_value jsonb, new_value jsonb, changed_by text, changed_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    l.id         AS log_id,
    l.action,
    l.changed_fields,
    l.old_data   AS old_value,
    l.new_data   AS new_value,
    p.full_name  AS changed_by,
    l.created_at AS changed_at
  FROM audit_log l
  LEFT JOIN profiles p ON p.id = l.user_id
  WHERE l.entity_type = p_entity_type
    AND l.entity_id = p_entity_id
  ORDER BY l.created_at DESC
  LIMIT p_limit;
EXCEPTION WHEN undefined_table THEN
  RETURN;
END;
$function$
