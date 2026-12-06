-- A busca global do app (src/components/search/GlobalSearch.tsx) esta quebrada
-- para TODOS os usuarios. Ela chama tres RPCs em Promise.all e qualquer erro
-- derruba a busca inteira com o toast "Nao foi possivel completar a busca agora":
--   search_contacts_unaccent, search_companies_unaccent, search_interactions_unaccent
--
-- Duas causas, as duas confirmadas em producao:
--
-- 1) As tres funcoes chamam public.similarity(text, text), que NAO existe.
--    A extensao pg_trgm esta instalada no schema "extensions" (pg_extension),
--    e o search_path das funcoes e so 'public'. Pelo mesmo motivo o operador %
--    (trigram) tambem nao resolve.
--    Verificado: SELECT ... FROM pg_proc WHERE proname='similarity' devolve
--    apenas extensions.similarity.
--
-- 2) search_companies_unaccent le c.name, c.city e c.state. A tabela
--    public.companies nao tem nenhuma das tres (verificado em pg_attribute).
--    Chamada real em producao:
--      SELECT public.search_companies_unaccent('...'::uuid,'teste',1);
--      ERROR 42703: column c.name does not exist
--
-- O que muda:
--   * public.similarity(...)  -> extensions.similarity(...)
--   * operador %              -> OPERATOR(extensions.%)  (explicito, sem mexer
--                                no search_path das funcoes)
--   * c.name  -> COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)
--   * c.city  -> cidade do endereco principal (company_addresses)
--   * c.state -> estado do endereco principal (company_addresses), com ::text
--                porque a coluna e varchar(2) e a funcao devolve text
--
-- Assinatura, RETURNS TABLE, STABLE, search_path, SECURITY INVOKER e os GRANTs
-- ficam identicos: o front-end continua lendo id/name/industry/city/state sem
-- nenhuma mudanca. O filtro por user_id e o RLS das tabelas seguem iguais.
--
-- Idempotente: CREATE OR REPLACE.
-- Rollback: restaurar a definicao anterior das tres funcoes (ver
--   supabase/migrations/20260417005153_singu_fix_6c_search_drop_recreate.sql).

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
$function$;

CREATE OR REPLACE FUNCTION public.search_contacts_unaccent(p_user_id uuid, p_query text, p_limit integer DEFAULT 5)
 RETURNS TABLE(id uuid, first_name text, last_name text, email text, phone text)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS norm_q)
  SELECT c.id, c.first_name, c.last_name, c.email, c.phone
  FROM public.contacts c
  CROSS JOIN q
  WHERE c.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(coalesce(c.first_name,''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(c.last_name,''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(c.email,''))) OPERATOR(extensions.%) q.norm_q
    )
  ORDER BY GREATEST(
      extensions.similarity(public.immutable_unaccent(lower(coalesce(c.first_name,''))), q.norm_q),
      extensions.similarity(public.immutable_unaccent(lower(coalesce(c.last_name,''))), q.norm_q)
    ) DESC NULLS LAST
  LIMIT p_limit;
$function$;

CREATE OR REPLACE FUNCTION public.search_interactions_unaccent(p_user_id uuid, p_query text, p_limit integer DEFAULT 5)
 RETURNS TABLE(id uuid, title text, content text, type text, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  WITH q AS (SELECT public.immutable_unaccent(lower(p_query)) AS norm_q)
  SELECT i.id, i.title, i.content, i.type, i.created_at
  FROM public.interactions i
  CROSS JOIN q
  WHERE i.user_id = p_user_id
    AND (
      public.immutable_unaccent(lower(coalesce(i.title,''))) OPERATOR(extensions.%) q.norm_q
      OR public.immutable_unaccent(lower(coalesce(i.content,''))) OPERATOR(extensions.%) q.norm_q
    )
  ORDER BY
    extensions.similarity(public.immutable_unaccent(lower(coalesce(i.title,''))), q.norm_q) DESC NULLS LAST,
    i.created_at DESC
  LIMIT p_limit;
$function$;

-- Verificacao: as tres funcoes tem de executar sem erro. Com um uuid que nao
-- existe o resultado e vazio, o que basta para provar que resolvem funcao,
-- operador e todas as colunas.
DO $migra$
DECLARE
  v_uuid uuid := '00000000-0000-0000-0000-000000000000';
  v_n    integer;
BEGIN
  SELECT count(*) INTO v_n FROM public.search_companies_unaccent(v_uuid, 'teste', 1);
  SELECT count(*) INTO v_n FROM public.search_contacts_unaccent(v_uuid, 'teste', 1);
  SELECT count(*) INTO v_n FROM public.search_interactions_unaccent(v_uuid, 'teste', 1);

  IF (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
      WHERE n.nspname = 'public'
        AND p.proname IN ('search_companies_unaccent','search_contacts_unaccent','search_interactions_unaccent')
        AND p.prosrc ~ 'public\.similarity') > 0 THEN
    RAISE EXCEPTION 'Alguma funcao de busca global ainda chama public.similarity, que nao existe';
  END IF;

  RAISE NOTICE 'Busca global: as tres funcoes executam sem erro';
END
$migra$;
