CREATE OR REPLACE FUNCTION public.search_interactions_semantic(p_user_id uuid, p_query text, p_limit integer DEFAULT 10, p_min_similarity real DEFAULT 0.12)
 RETURNS TABLE(id uuid, title text, type text, created_at timestamp with time zone, contact_id uuid, similarity real)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_catalog', 'pg_temp'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn),
  base AS (
    SELECT
      i.id, i.title, i.type, i.created_at, i.contact_id,
      GREATEST(
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(i.title, ''))), q.qn),
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(i.conteudo, ''))), q.qn) * 0.7,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(i.resumo, ''))), q.qn) * 0.6,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(i.type, ''))), q.qn) * 0.4
      )::real AS similarity
    FROM public.interactions i, q
    WHERE p_user_id IS NOT NULL
      AND i.user_id = p_user_id
      AND (auth.uid() IS NULL OR p_user_id = auth.uid())
      AND length(btrim(p_query)) >= 2
      AND (
        public.immutable_unaccent(lower(COALESCE(i.title, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(i.conteudo, ''))) ILIKE '%' || q.qn || '%'
        OR public.immutable_unaccent(lower(COALESCE(i.resumo, ''))) ILIKE '%' || q.qn || '%'
        OR public.immutable_unaccent(lower(COALESCE(i.type, ''))) OPERATOR(extensions.%) q.qn
      )
  )
  SELECT b.id, b.title, b.type, b.created_at, b.contact_id, b.similarity
  FROM base b
  WHERE b.similarity >= p_min_similarity
  ORDER BY b.similarity DESC, b.created_at DESC
  LIMIT LEAST(GREATEST(p_limit, 1), 100);
$function$
