CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT _user_id IS NOT NULL
     AND _user_id = (SELECT auth.uid())
     AND EXISTS (
       SELECT 1 FROM public.user_roles AS ur
       WHERE ur.user_id = _user_id AND ur.role = _role
     )
$function$
