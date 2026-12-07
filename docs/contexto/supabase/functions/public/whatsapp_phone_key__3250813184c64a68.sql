CREATE OR REPLACE FUNCTION public.whatsapp_phone_key(p_phone text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE WHEN length(d) BETWEEN 10 AND 11 THEN left(d, 2) || right(d, 8) END
  FROM (
    SELECT CASE WHEN d0 LIKE '55%' AND length(d0) >= 12 THEN substr(d0, 3) ELSE d0 END AS d
    FROM (SELECT regexp_replace(coalesce(p_phone, ''), '\D', '', 'g') AS d0) a
  ) b
$function$
