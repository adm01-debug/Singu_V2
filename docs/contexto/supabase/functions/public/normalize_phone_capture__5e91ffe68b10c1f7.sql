CREATE OR REPLACE FUNCTION public.normalize_phone_capture(_phone text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public'
AS $function$
  SELECT CASE
    WHEN d IS NULL OR d = '' THEN NULL
    WHEN length(d) IN (12, 13) AND left(d, 2) = '55' THEN substr(d, 3)
    ELSE d
  END
  FROM (SELECT regexp_replace(COALESCE(_phone, ''), '[^0-9]', '', 'g') AS d) t;
$function$
