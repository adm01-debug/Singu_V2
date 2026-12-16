CREATE OR REPLACE FUNCTION public.fn_negocio_em_jogo(p_status text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE PARALLEL SAFE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT coalesce(p_status, '') IN ('aberto', 'negociando', 'proposta');
$function$
