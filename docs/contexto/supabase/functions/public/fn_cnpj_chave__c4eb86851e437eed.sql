CREATE OR REPLACE FUNCTION public.fn_cnpj_chave(p_cnpj text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'pg_catalog'
AS $function$ SELECT nullif(upper(regexp_replace(p_cnpj, '[^0-9A-Za-z]', '', 'g')), '') $function$
