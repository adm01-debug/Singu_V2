CREATE OR REPLACE FUNCTION public.fn_rodizio_teto_pode_alterar(p_uid uuid DEFAULT auth.uid())
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
DECLARE
  v_email text;
BEGIN
  IF p_uid IS NULL THEN
    RETURN false;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = p_uid AND ur.role::text IN ('admin', 'manager')
  ) THEN
    RETURN true;
  END IF;

  v_email := lower(btrim(COALESCE(auth.jwt() ->> 'email', '')));
  IF v_email = '' THEN
    RETURN false;
  END IF;

  RETURN EXISTS (
    SELECT 1 FROM public.users u
    WHERE lower(btrim(COALESCE(u.email, ''))) = v_email
      AND COALESCE(u.is_active, true)
      AND (u.cargo ILIKE '%coordenador%' OR u.cargo ILIKE '%gestor%' OR u.cargo ILIKE '%diretor%')
  );
END;
$function$
