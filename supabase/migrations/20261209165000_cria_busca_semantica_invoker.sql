-- Busca semântica (trigram) de contatos, empresas e interações.
--
-- A edge `semantic-search` e o hook `useSemanticSearch` chamam `search_contacts_semantic`,
-- `search_companies_semantic` e `search_interactions_semantic`, mas nenhuma das três existe em
-- produção (só `search_products_semantic`): a busca global devolve erro para esses tipos.
--
-- Decisões de segurança (por isso não é a versão da PR #603):
--   * SECURITY INVOKER: a consulta roda sob RLS do usuário que chama. Uma versão DEFINER com
--     `p_user_id` livre deixaria qualquer usuário logado ler a carteira de outro.
--   * Defesa em profundidade: `p_user_id` só vale se for o próprio `auth.uid()` (service_role,
--     sem auth.uid(), segue passando), igual ao contrato de `assert_self_user_id`.
--   * Sem EXECUTE para anon; authenticated e service_role executam.
-- Colunas reais de produção: companies.nome_crm/nome_fantasia/razao_social/industry/notes,
-- contacts.role_title/cargo/notes, interactions.title/conteudo/resumo/type.
-- Idempotente. Rollback:
--   DROP FUNCTION IF EXISTS public.search_contacts_semantic(uuid, text, integer, real);
--   DROP FUNCTION IF EXISTS public.search_companies_semantic(uuid, text, integer, real);
--   DROP FUNCTION IF EXISTS public.search_interactions_semantic(uuid, text, integer, real);

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA extensions;

-- ── contatos ──────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_contacts_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_contacts_semantic(
  p_user_id uuid,
  p_query text,
  p_limit integer DEFAULT 10,
  p_min_similarity real DEFAULT 0.15
)
RETURNS TABLE(
  id uuid,
  first_name text,
  last_name text,
  email text,
  phone text,
  role_title text,
  company_id uuid,
  similarity real
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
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
    WHERE c.user_id = p_user_id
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
$$;

-- ── empresas ──────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_companies_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_companies_semantic(
  p_user_id uuid,
  p_query text,
  p_limit integer DEFAULT 10,
  p_min_similarity real DEFAULT 0.15
)
RETURNS TABLE(
  id uuid,
  name text,
  industry text,
  city text,
  state text,
  similarity real
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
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
    WHERE c.user_id = p_user_id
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
$$;

-- ── interações ────────────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.search_interactions_semantic(uuid, text, integer, real);
CREATE FUNCTION public.search_interactions_semantic(
  p_user_id uuid,
  p_query text,
  p_limit integer DEFAULT 10,
  p_min_similarity real DEFAULT 0.12
)
RETURNS TABLE(
  id uuid,
  title text,
  type text,
  created_at timestamptz,
  contact_id uuid,
  similarity real
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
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
    WHERE i.user_id = p_user_id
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
$$;

-- ── privilégios: nada para anon/public; usuário logado e service_role executam ──
REVOKE ALL ON FUNCTION public.search_contacts_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.search_companies_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.search_interactions_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_contacts_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_companies_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_interactions_semantic(uuid, text, integer, real) TO authenticated, service_role;
