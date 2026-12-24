CREATE OR REPLACE FUNCTION public.empresa_email(p_company_id uuid)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT ce.email::text FROM company_emails ce
  WHERE ce.company_id = p_company_id AND ce.email IS NOT NULL
  ORDER BY ce.is_primary DESC NULLS LAST, ce.is_verified DESC NULLS LAST,
           ce.updated_at DESC NULLS LAST, ce.id
  LIMIT 1
$function$
