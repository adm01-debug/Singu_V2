CREATE OR REPLACE FUNCTION public.revisao_fila_contagem()
 RETURNS TABLE(tipo text, pendentes bigint, aprovadas bigint, recusadas bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT f.tipo,
         count(*) FILTER (WHERE f.status = 'pendente'),
         count(*) FILTER (WHERE f.status = 'aprovada'),
         count(*) FILTER (WHERE f.status = 'recusada')
  FROM public.fila_revisao f
  GROUP BY f.tipo
  ORDER BY f.tipo;
$function$
