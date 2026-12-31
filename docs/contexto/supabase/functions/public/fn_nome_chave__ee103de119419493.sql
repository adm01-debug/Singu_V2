CREATE OR REPLACE FUNCTION public.fn_nome_chave(p_nome text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'extensions', 'pg_catalog'
AS $function$ SELECT nullif(lower(regexp_replace(unaccent(coalesce(p_nome, '')), '[^a-zA-Z0-9]', '', 'g')), '') $function$
