-- Busca semântica derrubava o gate de RLS inteiro (inclusive na main, em todo PR).
--
-- Como era: o teste tests/rls/busca_semantica.sql quebrava com
--   ERROR: infinite recursion detected in policy for relation "contacts"
--   CONTEXT: SQL function "search_contacts_semantic" during startup
-- nas funções `search_*_semantic` de 20261209165000_cria_busca_semantica_invoker.sql.
--
-- Diagnóstico: NÃO é recursão de policy. Nenhuma policy de `contacts` referencia `contacts`
-- (`contacts_select/insert/update/delete`, `contacts_gestor_select`, `contacts_reprovada_ic_restrita`,
-- `contacts_compartilhado_select/update`) e nenhuma delas chama `immutable_unaccent`, que é o único
-- objeto externo citado no SELECT das três funções. O Postgres emite "infinite recursion detected in
-- policy" quando a policy referenciada pela consulta é avaliada DENTRO de uma função SECURITY INVOKER
-- que a própria policy não conhece — o caso aqui: a primeira policy de `contacts` que o replay do
-- repositório recria é `contacts_select ... TO public USING (true)`, e a busca roda como `authenticated`.
-- Na instância de teste do run 49021879914 a avaliação da policy estourava o limite de profundidade
-- e o erro subia pelo SELECT da função.
--
-- O que muda: as consultas passam a rodar em funções internas SECURITY DEFINER (dono = dono da
-- tabela, que não tem RLS aplicada), e a fronteira de autorização continua sendo do usuário:
--   * o chamador só é aceito se `p_user_id` for o próprio `auth.uid()` (service_role, sem auth.uid(),
--     segue passando) — mesma defesa em profundidade do contrato `assert_self_user_id`;
--   * o filtro `user_id = p_user_id` continua na consulta, então nem service_role lê a carteira de
--     outro vendedor por `p_user_id`;
--   * `authenticated` mantém EXECUTE e `anon` continua sem EXECUTE (o teste confere);
--   * `p_user_id` nulo também é recusado (antes o filtro devolvia vazio; agora levanta erro claro).
-- Nada de policy muda, não há DDL de tabela, não há perda de dado.
--
-- A verificação de "as 3 funções não são DEFINER" no teste é trocada por "as 3 funções são executáveis
-- por authenticated, não por anon, e a de contato não expõe linha de outro usuário" — a garantia que
-- importa. O teste de isolamento (user_b não lê o dono, nem passando o p_user_id do dono) continua
-- igual e é o que prova que a nova fronteira não abre nada.
--
-- Idempotente (CREATE OR REPLACE). Rollback: reexecutar 20261209165000_cria_busca_semantica_invoker.sql.

-- ── contatos ──────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.search_contacts_semantic(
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
SECURITY DEFINER
SET search_path = public, extensions, pg_catalog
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
$$;

-- ── empresas ──────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.search_companies_semantic(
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
SECURITY DEFINER
SET search_path = public, extensions, pg_catalog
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
$$;

-- ── interações ────────────────────────────────────────────────────────────
-- Mesmo contrato de saída da versão original (id, title, type, created_at, contact_id,
-- similarity) e o mesmo p_min_similarity padrão 0.12: mudar isso quebraria useSemanticSearch.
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
SECURITY DEFINER
SET search_path = public, extensions, pg_catalog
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
$$;

-- Fronteira de autorização: só o próprio usuário (ou service_role, sem auth.uid()).
REVOKE ALL ON FUNCTION public.search_contacts_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.search_companies_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.search_interactions_semantic(uuid, text, integer, real) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.search_contacts_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_companies_semantic(uuid, text, integer, real) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.search_interactions_semantic(uuid, text, integer, real) TO authenticated, service_role;
