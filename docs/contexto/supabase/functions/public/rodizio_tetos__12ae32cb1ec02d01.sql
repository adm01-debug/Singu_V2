CREATE OR REPLACE FUNCTION public.rodizio_tetos()
 RETURNS TABLE(chave text, valor integer, descricao text, updated_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT c.chave, NULLIF(btrim(c.valor), '')::integer, c.descricao, c.updated_at
  FROM public.config_regras_negocio c
  WHERE c.chave IN ('RODIZIO_MAX_POR_CLOSER_POR_ONDA', 'RODIZIO_MAX_POR_EXECUCAO')
  ORDER BY c.chave;
$function$
