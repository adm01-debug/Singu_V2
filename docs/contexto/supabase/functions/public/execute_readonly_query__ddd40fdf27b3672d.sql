CREATE OR REPLACE FUNCTION public.execute_readonly_query(query_text text)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  result json;
  consulta text;
  sem_literais text;
BEGIN
  consulta := trim(coalesce(query_text, ''));

  IF length(consulta) = 0 OR length(consulta) > 2000 THEN
    RAISE EXCEPTION 'Query size out of bounds';
  END IF;

  IF consulta !~* '^select\s' THEN
    RAISE EXCEPTION 'Only SELECT queries are allowed';
  END IF;

  -- Dollar-quoting permitiria esconder texto das guardas abaixo.
  IF consulta ~ '\$' THEN
    RAISE EXCEPTION 'Dollar-quoted strings are not allowed';
  END IF;

  -- Guardas sobre a consulta sem literais de texto.
  sem_literais := regexp_replace(rtrim(consulta, ';'), '''[^'']*''', '''''', 'g');

  IF sem_literais ~ ';' THEN
    RAISE EXCEPTION 'Multiple statements are not allowed';
  END IF;

  IF sem_literais ~ '--' OR sem_literais ~ '/\*' THEN
    RAISE EXCEPTION 'SQL comments are not allowed';
  END IF;

  IF sem_literais ~* '\y(insert|update|delete|drop|alter|create|truncate|grant|revoke|copy|call|do|vacuum|analyze|cluster|listen|notify|reindex|refresh|lock)\y' THEN
    RAISE EXCEPTION 'Query contains forbidden keywords';
  END IF;

  IF sem_literais ~* '\y(pg_sleep|pg_sleep_for|pg_sleep_until|dblink|dblink_exec|lo_import|lo_export|pg_read_file|pg_read_binary_file|pg_ls_dir|pg_stat_file|query_to_xml|pg_logical_emit_message|generate_series|generate_subscripts|repeat|random|setseed)\y' THEN
    RAISE EXCEPTION 'Query contains forbidden functions';
  END IF;

  -- Case-insensitive: era este o bug que deixava 'FROM AUTH.USERS' passar.
  IF sem_literais ~* '(auth\.|pg_|information_schema|supabase_|vault\.|storage\.|extensions\.|graphql\.)' THEN
    RAISE EXCEPTION 'Access to system schemas is not allowed';
  END IF;

  -- Papeis ficam fora do alcance da IA: a consulta roda como service_role,
  -- entao sem esta guarda um SELECT em user_roles devolveria o papel de todos.
  IF sem_literais ~* '\y(user_roles|has_role|has_permission)\y' THEN
    RAISE EXCEPTION 'Roles are not queryable by AI';
  END IF;

  EXECUTE 'SELECT coalesce(json_agg(row_to_json(t)), ''[]''::json) FROM ('
    || rtrim(consulta, ';') || ') t'
    INTO result;

  RETURN result;
END;
$function$
