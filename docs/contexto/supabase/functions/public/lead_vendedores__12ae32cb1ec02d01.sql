CREATE OR REPLACE FUNCTION public.lead_vendedores()
 RETURNS TABLE(id uuid, nome text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  RETURN QUERY
    SELECT p.id, coalesce(nullif(btrim(p.full_name), ''), u.name, p.email)
      FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id
     WHERE p.is_active IS TRUE AND u.is_active IS TRUE AND u.is_vendedor IS TRUE
     ORDER BY 2;
END;
$function$
