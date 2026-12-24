CREATE OR REPLACE FUNCTION public.search_companies_unaccent(p_user_id uuid, p_query text, p_limit integer DEFAULT 5)
 RETURNS TABLE(id uuid, name text, industry text, city text, state text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS norm_q)
  SELECT c.id,
         COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social) AS name,
         c.industry,
         ca.cidade AS city,
         ca.estado::text AS state
  FROM public.companies c
  CROSS JOIN q
  LEFT JOIN LATERAL (
    SELECT a.cidade, a.estado
    FROM public.company_addresses a
    WHERE a.company_id = c.id
    ORDER BY a.is_primary DESC NULLS LAST, a.created_at
    LIMIT 1
  ) ca ON true
  WHERE c.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social, ''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(c.industry,''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(ca.cidade,''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(c.nome_crm,''))) OPERATOR(extensions.%) q.norm_q
    )
  ORDER BY extensions.similarity(
             public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social, ''))),
             q.norm_q
           ) DESC NULLS LAST
  LIMIT p_limit;
$function$
