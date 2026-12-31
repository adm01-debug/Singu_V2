CREATE OR REPLACE FUNCTION public.fn_listar_colegas()
 RETURNS TABLE(id uuid, nome text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p.id, COALESCE(p.full_name, 'Sem nome') AS nome
  FROM profiles p
  WHERE COALESCE(p.is_active, true) = true
    AND p.id <> (SELECT auth.uid())
  ORDER BY 2;
$function$
