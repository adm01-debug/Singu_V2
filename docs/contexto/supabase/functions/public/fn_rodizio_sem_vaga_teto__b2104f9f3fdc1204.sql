CREATE OR REPLACE FUNCTION public.fn_rodizio_sem_vaga_teto(p_vendedor_atual integer, p_lotados integer[])
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT cardinality(COALESCE(p_lotados, '{}')) > 0 AND EXISTS (
    SELECT 1 FROM public.users u
    WHERE u.id = ANY(p_lotados)
      AND u.participa_rodizio_closer AND u.is_active
      AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
      AND u.id IS DISTINCT FROM p_vendedor_atual
  );
$function$
