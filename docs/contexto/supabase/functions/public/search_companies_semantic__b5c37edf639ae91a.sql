CREATE OR REPLACE FUNCTION public.search_companies_semantic(p_user_id uuid, p_query text, p_limit integer DEFAULT 10, p_min_similarity real DEFAULT 0.15)
 RETURNS TABLE(id uuid, name text, industry text, city text, state text, similarity real)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_catalog', 'pg_temp'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn),
  base AS (
    SELECT
      c.id,
      COALESCE(c.nome_crm, c.nome_fantasia, c.razao_social) AS name,
      c.industry,
      public.empresa_cidade(c.id) AS city,
      public.empresa_uf(c.id) AS state,
      GREATEST(
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.nome_crm, ''))), q.qn),
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, ''))), q.qn) * 0.9,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.razao_social, ''))), q.qn) * 0.85,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.industry, ''))), q.qn) * 0.5,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.notes, ''))), q.qn) * 0.4
      )::real AS similarity
    FROM public.companies c, q
    WHERE p_user_id IS NOT NULL
      AND c.user_id = p_user_id
      AND c.deleted_at IS NULL
      AND (auth.uid() IS NULL OR p_user_id = auth.uid())
      AND length(btrim(p_query)) >= 2
      AND (
        public.immutable_unaccent(lower(COALESCE(c.nome_crm, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.razao_social, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.industry, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.notes, ''))) ILIKE '%' || q.qn || '%'
      )
  )
  SELECT b.id, b.name, b.industry, b.city, b.state, b.similarity
  FROM base b
  WHERE b.similarity >= p_min_similarity
  ORDER BY b.similarity DESC
  LIMIT LEAST(GREATEST(p_limit, 1), 100);
$function$
