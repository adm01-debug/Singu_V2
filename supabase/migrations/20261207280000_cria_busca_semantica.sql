-- Busca semântica (trigram) para contatos, empresas e interações.
--
-- A edge funcionario `semantic-search` e o hook `useSemanticSearch` já chamavam
-- `search_companies_semantic`, `search_contacts_semantic` e
-- `search_interactions_semantic` desde 2026-04, mas apenas `search_contacts_semantic`
-- e `search_interactions_semantic` haviam sido criadas; `search_companies_semantic`
-- nunca existiu (havia somente o REVOKE em 20260723103825). Além disso, todas usavam
-- `contacts.role_title`/`companies.name`, colunas que a produção não tem.
-- Aqui as três são criadas sobre as colunas reais (nome_crm, cargo, conteudo...),
-- com a mesma assinatura esperada pelas edge functions (p_user_id, p_query, p_limit,
-- p_min_similarity) e pela projection `SemanticCompanyRow` do front (name, industry,
-- city, state, similarity).

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;

-- ── search_contacts_semantic ──────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_contacts_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_contacts_semantic(
  p_user_id UUID,
  p_query TEXT,
  p_limit INTEGER DEFAULT 10,
  p_min_similarity REAL DEFAULT 0.15
)
RETURNS TABLE(
  id UUID,
  first_name TEXT,
  last_name TEXT,
  email TEXT,
  phone TEXT,
  role_title TEXT,
  company_id UUID,
  similarity REAL
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, extensions
AS $$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn)
  SELECT
    c.id, c.first_name, c.last_name, c.email, c.phone,
    COALESCE(c.role_title, c.cargo) AS role_title,
    c.company_id,
    GREATEST(
      similarity(public.immutable_unaccent(lower(COALESCE(c.first_name, '') || ' ' || COALESCE(c.last_name, ''))), q.qn),
      similarity(public.immutable_unaccent(lower(COALESCE(c.email, ''))), q.qn) * 0.85,
      similarity(public.immutable_unaccent(lower(COALESCE(c.role_title, c.cargo, ''))), q.qn) * 0.6,
      similarity(public.immutable_unaccent(lower(COALESCE(c.notes, ''))), q.qn) * 0.4
    )::real AS similarity
  FROM public.contacts c, q
  WHERE c.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(COALESCE(c.first_name, '') || ' ' || COALESCE(c.last_name, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.email, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.role_title, c.cargo, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.notes, ''))) ILIKE '%' || q.qn || '%'
    )
  ORDER BY similarity DESC
  LIMIT p_limit;
$$;

-- ── search_companies_semantic ─────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_companies_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_companies_semantic(
  p_user_id UUID,
  p_query TEXT,
  p_limit INTEGER DEFAULT 10,
  p_min_similarity REAL DEFAULT 0.15
)
RETURNS TABLE(
  id UUID,
  name TEXT,
  industry TEXT,
  city TEXT,
  state TEXT,
  similarity REAL
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, extensions
AS $$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn)
  SELECT
    c.id,
    COALESCE(c.nome_crm, c.nome_fantasia, c.razao_social) AS name,
    c.industry,
    public.empresa_cidade(c.id) AS city,
    public.empresa_uf(c.id) AS state,
    GREATEST(
      similarity(public.immutable_unaccent(lower(COALESCE(c.nome_crm, ''))), q.qn),
      similarity(public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, ''))), q.qn) * 0.9,
      similarity(public.immutable_unaccent(lower(COALESCE(c.razao_social, ''))), q.qn) * 0.85,
      similarity(public.immutable_unaccent(lower(COALESCE(c.industry, ''))), q.qn) * 0.5,
      similarity(public.immutable_unaccent(lower(COALESCE(c.notes, ''))), q.qn) * 0.4
    )::real AS similarity
  FROM public.companies c, q
  WHERE c.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(COALESCE(c.nome_crm, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.nome_fantasia, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.razao_social, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.industry, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(c.notes, ''))) ILIKE '%' || q.qn || '%'
    )
  ORDER BY similarity DESC
  LIMIT p_limit;
$$;

-- ── search_interactions_semantic ──────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_interactions_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_interactions_semantic(
  p_user_id UUID,
  p_query TEXT,
  p_limit INTEGER DEFAULT 10,
  p_min_similarity REAL DEFAULT 0.12
)
RETURNS TABLE(
  id UUID,
  title TEXT,
  type TEXT,
  created_at TIMESTAMPTZ,
  contact_id UUID,
  similarity REAL
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, extensions
AS $$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS qn)
  SELECT
    i.id, i.title, i.type, i.created_at, i.contact_id,
    GREATEST(
      similarity(public.immutable_unaccent(lower(COALESCE(i.title, ''))), q.qn),
      similarity(public.immutable_unaccent(lower(COALESCE(i.conteudo, ''))), q.qn) * 0.7,
      similarity(public.immutable_unaccent(lower(COALESCE(i.resumo, ''))), q.qn) * 0.6,
      similarity(public.immutable_unaccent(lower(COALESCE(i.type, ''))), q.qn) * 0.4
    )::real AS similarity
  FROM public.interactions i, q
  WHERE i.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(COALESCE(i.title, ''))) % q.qn
      OR public.immutable_unaccent(lower(COALESCE(i.conteudo, ''))) ILIKE '%' || q.qn || '%'
      OR public.immutable_unaccent(lower(COALESCE(i.resumo, ''))) ILIKE '%' || q.qn || '%'
      OR public.immutable_unaccent(lower(COALESCE(i.type, ''))) % q.qn
    )
  ORDER BY similarity DESC, i.created_at DESC
  LIMIT p_limit;
$$;

-- ── índices trigram sobre as colunas reais ────────────────────────────────
CREATE INDEX IF NOT EXISTS idx_companies_nome_crm_trgm
  ON public.companies USING gin (public.immutable_unaccent(lower(nome_crm)) extensions.gin_trgm_ops);

GRANT EXECUTE ON FUNCTION public.search_contacts_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_companies_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_interactions_semantic(uuid, text, integer, real) TO authenticated, service_role;
