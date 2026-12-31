CREATE OR REPLACE FUNCTION public.fn_leads_gestores()
 RETURNS SETOF uuid
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH g AS (
    SELECT DISTINCT p.id, ur.role FROM public.profiles p JOIN public.user_roles ur ON ur.user_id = p.id
     WHERE p.is_active IS TRUE AND ur.role IN ('manager', 'admin')
  )
  SELECT id FROM g WHERE role = 'manager'
  UNION
  SELECT id FROM g WHERE role = 'admin' AND NOT EXISTS (SELECT 1 FROM g WHERE role = 'manager')
$function$
