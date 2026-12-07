-- RECUPERADO DE TRABALHO PARCIAL: esta migration e o conteudo integral da PR #533
-- (claude/fix-amb... / claude/fix-endereco-cidade-uf-261206-1245), que foi fechada sem
-- merge deixando 20 funcoes quebradas em producao. O texto abaixo e o original do autor,
-- com dois acrescimos deste bloco de recuperacao:
--   1. REVOKE EXECUTE das 7 funcoes auxiliares para anon (o grant padrao de public deixa
--      toda funcao nova executavel por anon, e empresa_email/empresa_telefone devolvem
--      dado de contato de qualquer empresa por id).
--   2. nota de proveniencia neste cabecalho.
--
-- Dados de contato e endereço da empresa: 20 funções deixam de falhar com 42703.
--
-- CAUSA
--   `public.companies` NÃO tem as colunas `uf`, `cidade`, `cep`, `endereco`,
--   `email`, `telefone` nem `cnae` (verificado em information_schema.columns no
--   projeto canônico pgxfvjmuubtbowutlide). Esses dados moram em tabelas-filhas:
--
--     companies.uf        -> company_addresses.estado
--     companies.cidade    -> company_addresses.cidade
--     companies.cep       -> company_addresses.cep
--     companies.endereco  -> company_addresses.logradouro
--     companies.email     -> company_emails.email
--     companies.telefone  -> company_phones.numero
--     companies.cnae      -> company_cnaes.cnae_codigo
--     company_addresses.uf   -> company_addresses.estado
--     company_addresses.type -> nao existe (a coluna e `tipo`), e nenhum endereco
--       tem tipo = 'principal': o equivalente real e o endereco canonico
--
--   As quatro primeiras linhas já constavam do cabeçalho da migration
--   20261008120000_fix_frontend_rpcs_canonical.sql. Mesmo assim 20 funções leem
--   essas colunas como se estivessem em `companies` (alias `c`), e 2 leem
--   `ca.uf` com `ca` ligado a company_addresses (lá a coluna é `estado`).
--   Toda chamada estoura `42703 column c.<coluna> does not exist`, o que hoje
--   derruba em produção: mapa de oportunidades, cobertura regional, heatmap por
--   UF, potencial de expansão, NPS por segmento, busca por cidade/UF, busca por
--   CNAE, ficha 360 da empresa, empresas sem contato, empresas a enriquecer,
--   empresas criadas hoje, análise geográfica, empresas sem carteira e os
--   exports de empresa.
--
--   Os dados existem: 56.431 das 56.979 empresas ativas têm endereço, 90.999
--   linhas com estado, 88.003 com logradouro, 79.776 com CEP, 56.923 e-mails,
--   87.977 telefones e 289.843 CNAEs.
--
-- CORREÇÃO
--   Sete funções auxiliares devolvem UM valor canônico por empresa, e as funções
--   passam a usá-las no lugar da coluna inexistente. A escolha é determinística
--   (is_primary / is_principal, depois o registro mais recente, desempate por id),
--   o que também evita duplicar linhas: 33.187 empresas têm mais de um endereço
--   marcado como `is_primary` (até 3), e um JOIN direto inflaria contagens.
--   Índices de cobertura tornam cada busca um index-only scan.
--
--   A substituição é feita sobre a definição viva de cada função
--   (`pg_get_functiondef`), trocando só o trecho da coluna. Nada mais do corpo é
--   reescrito: mesma assinatura, grants e SECURITY INVOKER preservados, zero
--   risco de erro de transcrição.
--
-- IDEMPOTÊNCIA
--   Reaplicar não muda nada: o laço só toca funções cujo corpo ainda referencia
--   a coluna inexistente. Em banco novo (preview/CI) onde as funções ainda não
--   existem, o laço não encontra nada e a migration é no-op.
--
-- CUSTO CONHECIDO
--   Em `find_companies_near_cep` e `find_nearby_companies` o CEP passa a ser
--   filtrado por função (uma busca indexada por empresa), não por coluna da
--   própria tabela: fica correto, mas mais lento que um JOIN. Como hoje essas
--   funções só devolvem erro, qualquer resultado correto é melhor; se virar
--   gargalo, o caminho é reescrevê-las com JOIN LATERAL.
--
-- FORA DESTE ESCOPO (continuam quebradas, cada uma por outro motivo)
--   - `apply_cnpj_enrichment`: faz `UPDATE companies SET uf = ...`; precisa
--     gravar em company_addresses, não é troca de leitura.
--   - `buscar_hierarquia_completa`: lê `uf` da tabela `entidades`, que não
--     existe no banco canônico.
--   - `calculate_lead_score_full`: já tratada na PR #523.
--   - `export_companies_csv_v2`, `list_companies_by_region` e
--     `search_companies_advanced` também leem `s.nome` (salespeople.name): só
--     funcionam de fato com a PR #529 aplicada. As duas migrations são
--     independentes e podem ser aplicadas em qualquer ordem.
--   - Funções que já leem `ca.cidade` com JOIN em `is_primary` continuam podendo
--     duplicar linhas (mesmo motivo dos 33.187 is_primary repetidos).
--
-- ROLLBACK (comentado)
--   DO $rb$
--   DECLARE r record; novo text;
--   BEGIN
--     FOR r IN SELECT p.oid FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--              WHERE n.nspname = 'public' AND p.prosrc ~ 'public\.empresa_[a-z]+\(c\.id\)'
--     LOOP
--       novo := pg_get_functiondef(r.oid);
--       novo := replace(novo, 'public.empresa_uf(c.id)', 'c.uf');
--       novo := replace(novo, 'public.empresa_cidade(c.id)', 'c.cidade');
--       novo := replace(novo, 'public.empresa_cep(c.id)', 'c.cep');
--       novo := replace(novo, 'public.empresa_logradouro(c.id)', 'c.endereco');
--       novo := replace(novo, 'public.empresa_email(c.id)', 'c.email');
--       novo := replace(novo, 'public.empresa_telefone(c.id)', 'c.telefone');
--       novo := replace(novo, 'public.empresa_cnae(c.id)', 'c.cnae');
--       EXECUTE novo;
--     END LOOP;
--   END $rb$;
--   DROP FUNCTION IF EXISTS public.empresa_uf(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_cidade(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_cep(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_logradouro(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_email(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_telefone(uuid);
--   DROP FUNCTION IF EXISTS public.empresa_cnae(uuid);
--   DROP INDEX IF EXISTS public.idx_company_addresses_canonico;
--   DROP INDEX IF EXISTS public.idx_company_emails_canonico;
--   DROP INDEX IF EXISTS public.idx_company_phones_canonico;
--   DROP INDEX IF EXISTS public.idx_company_cnaes_canonico;

-- ── Índices de cobertura ────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_company_addresses_canonico
  ON public.company_addresses (company_id, is_primary DESC, updated_at DESC)
  INCLUDE (estado, cidade, cep, logradouro);

CREATE INDEX IF NOT EXISTS idx_company_emails_canonico
  ON public.company_emails (company_id, is_primary DESC, updated_at DESC)
  INCLUDE (email);

CREATE INDEX IF NOT EXISTS idx_company_phones_canonico
  ON public.company_phones (company_id, is_primary DESC, updated_at DESC)
  INCLUDE (numero);

CREATE INDEX IF NOT EXISTS idx_company_cnaes_canonico
  ON public.company_cnaes (company_id, is_principal DESC, updated_at DESC)
  INCLUDE (cnae_codigo);

-- ── Valor canônico por empresa ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.empresa_endereco_id(p_company_id uuid)
 RETURNS uuid LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ca.id FROM company_addresses ca
  WHERE ca.company_id = p_company_id
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_uf(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ca.estado::text FROM company_addresses ca
  WHERE ca.company_id = p_company_id
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_cidade(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ca.cidade::text FROM company_addresses ca
  WHERE ca.company_id = p_company_id
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_cep(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ca.cep::text FROM company_addresses ca
  WHERE ca.company_id = p_company_id AND ca.cep IS NOT NULL
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_logradouro(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ca.logradouro::text FROM company_addresses ca
  WHERE ca.company_id = p_company_id AND ca.logradouro IS NOT NULL
  ORDER BY ca.is_primary DESC NULLS LAST, ca.updated_at DESC NULLS LAST,
           ca.created_at DESC NULLS LAST, ca.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_email(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT ce.email::text FROM company_emails ce
  WHERE ce.company_id = p_company_id AND ce.email IS NOT NULL
  ORDER BY ce.is_primary DESC NULLS LAST, ce.is_verified DESC NULLS LAST,
           ce.updated_at DESC NULLS LAST, ce.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_telefone(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT cp.numero::text FROM company_phones cp
  WHERE cp.company_id = p_company_id AND cp.numero IS NOT NULL
  ORDER BY cp.is_primary DESC NULLS LAST, cp.is_whatsapp DESC NULLS LAST,
           cp.updated_at DESC NULLS LAST, cp.id
  LIMIT 1
$function$;

CREATE OR REPLACE FUNCTION public.empresa_cnae(p_company_id uuid)
 RETURNS text LANGUAGE sql STABLE SET search_path TO 'public'
AS $function$
  SELECT cn.cnae_codigo::text FROM company_cnaes cn
  WHERE cn.company_id = p_company_id
  ORDER BY cn.is_principal DESC NULLS LAST, cn.updated_at DESC NULLS LAST,
           cn.created_at DESC NULLS LAST, cn.id
  LIMIT 1
$function$;

COMMENT ON FUNCTION public.empresa_endereco_id(uuid) IS 'Id do endereco canonico da empresa (is_primary, depois o mais recente).';
COMMENT ON FUNCTION public.empresa_uf(uuid) IS 'UF canonica da empresa (company_addresses.estado); companies nao tem coluna uf.';
COMMENT ON FUNCTION public.empresa_cidade(uuid) IS 'Cidade canonica da empresa (company_addresses.cidade).';
COMMENT ON FUNCTION public.empresa_cep(uuid) IS 'CEP canonico da empresa (company_addresses.cep).';
COMMENT ON FUNCTION public.empresa_logradouro(uuid) IS 'Logradouro canonico da empresa (company_addresses.logradouro).';
COMMENT ON FUNCTION public.empresa_email(uuid) IS 'E-mail canonico da empresa (company_emails.email).';
COMMENT ON FUNCTION public.empresa_telefone(uuid) IS 'Telefone canonico da empresa (company_phones.numero).';
COMMENT ON FUNCTION public.empresa_cnae(uuid) IS 'CNAE principal da empresa (company_cnaes.cnae_codigo).';

GRANT EXECUTE ON FUNCTION public.empresa_endereco_id(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_uf(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_cidade(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_cep(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_logradouro(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_email(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_telefone(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.empresa_cnae(uuid) TO authenticated, service_role;

-- ── 20 funções que leem colunas inexistentes com c = companies ──────────────

DO $$
DECLARE
  r record;
  novo text;
  n integer := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname
    FROM pg_proc p
    JOIN pg_namespace ns ON ns.oid = p.pronamespace
    WHERE ns.nspname = 'public'
      AND p.proname IN (
        'export_companies_batch',
        'export_companies_csv_v2',
        'find_companies_near_cep',
        'find_companies_same_city',
        'find_nearby_companies',
        'get_companies_created_today',
        'get_companies_to_enrich',
        'get_companies_without_contacts',
        'get_company_360',
        'get_enrichment_stats',
        'get_expansion_potential',
        'get_heatmap_by_uf',
        'get_nps_by_segment',
        'get_opportunities_map',
        'get_regional_coverage',
        'get_stats_by_city',
        'get_stats_by_uf',
        'list_companies_by_region',
        'search_by_cnae',
        'search_companies_advanced'
      )
      AND p.prosrc ~ '\mc\.(uf|cidade|cep|endereco|email|telefone|cnae)\M'
  LOOP
    novo := pg_get_functiondef(r.oid);
    novo := regexp_replace(novo, '\mc\.uf\M',        'public.empresa_uf(c.id)',         'g');
    novo := regexp_replace(novo, '\mc\.cidade\M',    'public.empresa_cidade(c.id)',     'g');
    novo := regexp_replace(novo, '\mc\.cep\M',       'public.empresa_cep(c.id)',        'g');
    novo := regexp_replace(novo, '\mc\.endereco\M',  'public.empresa_logradouro(c.id)', 'g');
    novo := regexp_replace(novo, '\mc\.email\M',     'public.empresa_email(c.id)',      'g');
    novo := regexp_replace(novo, '\mc\.telefone\M',  'public.empresa_telefone(c.id)',   'g');
    novo := regexp_replace(novo, '\mc\.cnae\M',      'public.empresa_cnae(c.id)',       'g');
    EXECUTE novo;
    n := n + 1;
  END LOOP;
  RAISE NOTICE 'empresa: % funcoes corrigidas (c = companies)', n;
END $$;

-- ── 2 funções que leem ca.uf com ca = company_addresses ─────────────────────

DO $$
DECLARE
  r record;
  novo text;
  n integer := 0;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname
    FROM pg_proc p
    JOIN pg_namespace ns ON ns.oid = p.pronamespace
    WHERE ns.nspname = 'public'
      AND p.proname IN ('get_geographic_analysis', 'get_unassigned_companies')
      AND (p.prosrc ~ '\mca\.uf\M' OR p.prosrc ~ '\mca\.type\M')
  LOOP
    novo := pg_get_functiondef(r.oid);
    -- `uf` sem qualificação dentro de um SELECT em company_addresses
    novo := replace(novo, 'SELECT uf FROM company_addresses', 'SELECT estado FROM company_addresses');
    novo := regexp_replace(novo, '\mca\.uf\M', 'ca.estado', 'g');
    -- company_addresses nao tem `type`, e nenhum endereco tem tipo = 'principal'
    -- (valores reais: comercial, faturamento, posto, sede...). Trocar por `tipo`
    -- devolveria zero linha; o equivalente correto e o endereco canonico.
    novo := regexp_replace(novo, '\mca\.type\s*=\s*''principal''', 'ca.id = public.empresa_endereco_id(c.id)', 'g');
    EXECUTE novo;
    n := n + 1;
  END LOOP;
  RAISE NOTICE 'empresa: % funcoes corrigidas (ca = company_addresses)', n;
END $$;

-- ── Verificação: nenhuma das 22 pode continuar lendo coluna inexistente ─────

DO $$
DECLARE
  faltando text;
BEGIN
  SELECT string_agg(p.proname, ', ')
  INTO faltando
  FROM pg_proc p
  JOIN pg_namespace ns ON ns.oid = p.pronamespace
  WHERE ns.nspname = 'public'
    AND p.proname IN (
      'export_companies_batch','export_companies_csv_v2','find_companies_near_cep',
      'find_companies_same_city','find_nearby_companies','get_companies_created_today',
      'get_companies_to_enrich','get_companies_without_contacts','get_company_360',
      'get_enrichment_stats','get_expansion_potential','get_heatmap_by_uf',
      'get_nps_by_segment','get_opportunities_map','get_regional_coverage',
      'get_stats_by_city','get_stats_by_uf','list_companies_by_region',
      'search_by_cnae','search_companies_advanced','get_geographic_analysis',
      'get_unassigned_companies'
    )
    AND (p.prosrc ~ '\mc\.(uf|cidade|cep|endereco|email|telefone|cnae)\M'
         OR p.prosrc ~ '\mca\.uf\M'
         OR p.prosrc ~ '\mca\.type\M'
         OR p.prosrc ~ 'SELECT uf FROM company_addresses');

  IF faltando IS NOT NULL THEN
    RAISE EXCEPTION 'funcoes ainda leem coluna inexistente de companies: %', faltando;
  END IF;
END $$;

-- ── Exposicao: as 7 auxiliares sao de leitura interna, nao de anon ──────────
REVOKE EXECUTE ON FUNCTION public.empresa_endereco_id(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_uf(uuid)          FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_cidade(uuid)      FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_cep(uuid)         FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_logradouro(uuid)  FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_email(uuid)       FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_telefone(uuid)    FROM anon;
REVOKE EXECUTE ON FUNCTION public.empresa_cnae(uuid)        FROM anon;
