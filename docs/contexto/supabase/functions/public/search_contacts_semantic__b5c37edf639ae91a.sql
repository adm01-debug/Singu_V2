CREATE OR REPLACE FUNCTION public.search_contacts_semantic(p_user_id uuid, p_query text, p_limit integer DEFAULT 10, p_min_similarity real DEFAULT 0.15)
 RETURNS TABLE(id uuid, first_name text, last_name text, email text, phone text, role_title text, company_id uuid, similarity real)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'extensions', 'pg_catalog', 'pg_temp'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn),
  base AS (
    SELECT
      c.id, c.first_name, c.last_name, c.email, c.phone,
      COALESCE(c.role_title, c.cargo) AS role_title,
      c.company_id,
      GREATEST(
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.first_name, '') || ' ' || COALESCE(c.last_name, ''))), q.qn),
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.email, ''))), q.qn) * 0.85,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.role_title, c.cargo, ''))), q.qn) * 0.6,
        extensions.similarity(public.immutable_unaccent(lower(COALESCE(c.notes, ''))), q.qn) * 0.4
      )::real AS similarity
    FROM public.contacts c, q
    WHERE p_user_id IS NOT NULL
      AND c.user_id = p_user_id
      AND (auth.uid() IS NULL OR p_user_id = auth.uid())
      AND length(btrim(p_query)) >= 2
      AND (
        public.immutable_unaccent(lower(COALESCE(c.first_name, '') || ' ' || COALESCE(c.last_name, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.email, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.role_title, c.cargo, ''))) OPERATOR(extensions.%) q.qn
        OR public.immutable_unaccent(lower(COALESCE(c.notes, ''))) ILIKE '%' || q.qn || '%'
      )
  )
  SELECT b.id, b.first_name, b.last_name, b.email, b.phone, b.role_title, b.company_id, b.similarity
  FROM base b
  WHERE b.similarity >= p_min_similarity
  ORDER BY b.similarity DESC
  LIMIT LEAST(GREATEST(p_limit, 1), 100);
$function$
