CREATE OR REPLACE FUNCTION public.apply_retention_policies(p_dry_run boolean DEFAULT false)
 RETURNS TABLE(tbl text, deleted_count bigint, error_message text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  pol RECORD;
  del_count BIGINT;
  sql_cmd TEXT;
  where_clause TEXT;
BEGIN
  FOR pol IN SELECT * FROM public.data_retention_policies WHERE is_active = true ORDER BY table_name LOOP
    BEGIN
      where_clause := format('%I < now() - (%s || '' days'')::interval', pol.date_column, pol.retention_days);
      IF pol.extra_where IS NOT NULL AND length(trim(pol.extra_where)) > 0 THEN
        where_clause := where_clause || ' AND (' || pol.extra_where || ')';
      END IF;

      IF p_dry_run THEN
        EXECUTE format('SELECT count(*) FROM public.%I WHERE %s', pol.table_name, where_clause)
          INTO del_count;
      ELSE
        EXECUTE format('DELETE FROM public.%I WHERE %s', pol.table_name, where_clause);
        GET DIAGNOSTICS del_count = ROW_COUNT;

        UPDATE public.data_retention_policies
          SET last_run_at = now(), last_deleted_count = del_count
          WHERE id = pol.id;

        INSERT INTO public.audit_log (table_name, record_id, action, new_data)
        VALUES (pol.table_name, pol.id, 'DELETE',
                jsonb_build_object('deleted', del_count,
                                   'retention_days', pol.retention_days,
                                   'source', 'apply_retention_policies'));
      END IF;

      tbl := pol.table_name; deleted_count := del_count; error_message := NULL;
      RETURN NEXT;
    EXCEPTION WHEN OTHERS THEN
      tbl := pol.table_name; deleted_count := 0; error_message := SQLERRM;
      RETURN NEXT;
    END;
  END LOOP;
END;
$function$
