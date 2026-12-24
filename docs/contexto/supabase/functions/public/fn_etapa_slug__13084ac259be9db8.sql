CREATE OR REPLACE FUNCTION public.fn_etapa_slug(p_texto text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT nullif(
    btrim(
      regexp_replace(
        lower(
          translate(
            coalesce(p_texto, ''),
            'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇáàâãäéèêëíìîïóòôõöúùûüç',
            'AAAAAEEEEIIIIOOOOOUUUUCaaaaaeeeeiiiiooooouuuuc'
          )
        ),
        '[^a-z0-9]+', '_', 'g'
      ),
      '_'
    ),
    ''
  );
$function$
