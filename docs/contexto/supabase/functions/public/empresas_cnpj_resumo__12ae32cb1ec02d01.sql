CREATE OR REPLACE FUNCTION public.empresas_cnpj_resumo()
 RETURNS TABLE(grupo text, classe text, total bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT 'sem_cnpj', v.classe, count(*) FROM public.vw_empresas_sem_cnpj v GROUP BY v.classe
  UNION ALL
  SELECT 'cnpj_repetido', 'cadastros', coalesce(sum(x.n), 0)::bigint
    FROM (SELECT count(*) AS n FROM public.companies c
           WHERE c.deleted_at IS NULL AND length(public.fn_cnpj_chave(c.cnpj)) = 14
           GROUP BY public.fn_cnpj_chave(c.cnpj) HAVING count(*) > 1) x
$function$
