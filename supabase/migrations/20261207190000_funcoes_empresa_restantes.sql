-- RECUPERACAO PR #533 / #529 — ultimas 5 funcoes de empresa.
--
-- Depois de 20261207180000 (s.nome), 20261207181000 (carteira), 20261207182000
-- (vendedor -> users), 20261207183000 (recuperacao integral da PR #533) e
-- 20261207188000 (uf/cidade sem alias), sobraram 5 funcoes quebradas no grupo
-- de cadastro de empresas. Cada uma por um motivo diferente, medido com
-- plpgsql_check em producao:
--
--   export_companies_csv_v2, list_companies_by_region, search_companies_advanced
--     JOIN salespeople s ON s.id = cu.vendedor_id -> operator does not exist: uuid = integer.
--     `salespeople.id` e uuid e `customers.vendedor_id` e integer: o vendedor
--     canonico e public.users (mesmo vinculo usado por ~20 views). Troca so do JOIN.
--
--   find_companies_same_city
--     SELECT cidade, uf INTO ... FROM companies: companies nao tem essas colunas
--     (vivem em company_addresses). Passa a usar as auxiliares canonicas pela
--     propria chave da empresa, o que tambem elimina o "id is ambiguous" que
--     aparecia no filtro seguinte.
--
--   get_unassigned_companies
--     subconsulta (SELECT COUNT(*) FROM interactions WHERE company_id = c.id):
--     `company_id` colide com a coluna de saida declarada em RETURNS TABLE.
--     Qualificado com alias `i`.
--
-- Assinaturas, grants e SECURITY INVOKER preservados; nada mais do corpo muda.

CREATE OR REPLACE FUNCTION public.export_companies_csv_v2(p_vendedor_id integer DEFAULT NULL::integer, p_status text DEFAULT NULL::text, p_limit integer DEFAULT 1000)
 RETURNS TABLE(nome_crm text, cnpj text, email text, telefone text, cidade text, uf text, status text, vendedor text, valor_compras text, cliente_ativo text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.nome_crm,
    c.cnpj,
    public.empresa_email(c.id),
    public.empresa_telefone(c.id),
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id),
    c.status::text,
    s.name as vendedor,
    COALESCE(cu.valor_total_compras::text, '0') as valor_compras,
    CASE WHEN cu.cliente_ativado THEN 'Sim' ELSE 'Não' END as cliente_ativo
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  AND (p_status IS NULL OR c.status::text = p_status)
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.find_companies_same_city(p_company_id uuid, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, nome_crm text, endereco text, cidade text, uf text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  ref_cidade text;
  ref_uf text;
BEGIN
  SELECT public.empresa_cidade(p_company_id), public.empresa_uf(p_company_id) INTO ref_cidade, ref_uf;
  
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    public.empresa_logradouro(c.id),
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
  AND c.id != p_company_id
  AND LOWER(public.empresa_cidade(c.id)) = LOWER(ref_cidade)
  AND public.empresa_uf(c.id) = ref_uf
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_unassigned_companies(p_limit integer DEFAULT 100)
 RETURNS TABLE(company_id uuid, company_name text, state text, city text, created_at timestamp with time zone, total_interactions bigint)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_fantasia::TEXT,
    ca.estado::TEXT,
    ca.cidade::TEXT,
    c.created_at,
    (SELECT COUNT(*) FROM interactions i WHERE i.company_id = c.id)
  FROM companies c
  LEFT JOIN company_addresses ca ON ca.company_id = c.id AND ca.id = public.empresa_endereco_id(c.id)
  WHERE c.user_id IS NULL
    AND c.deleted_at IS NULL
    AND c.status = 'ativo'
  ORDER BY (SELECT COUNT(*) FROM interactions i WHERE i.company_id = c.id) DESC, c.created_at
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_companies_by_region(p_uf text DEFAULT NULL::text, p_cidade text DEFAULT NULL::text, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, cidade text, uf text, status text, vendedor text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    c.nome_crm,
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id),
    c.status::text,
    s.name as vendedor
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf)
  AND (p_cidade IS NULL OR LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade))
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.search_companies_advanced(p_query text DEFAULT NULL::text, p_uf text DEFAULT NULL::text, p_cidade text DEFAULT NULL::text, p_status text DEFAULT NULL::text, p_vendedor_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, cnpj text, cidade text, uf text, status text, vendedor_nome text, valor_compras numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    c.nome_crm,
    c.cnpj,
    public.empresa_cidade(c.id),
    public.empresa_uf(c.id),
    c.status::text,
    s.name as vendedor_nome,
    cu.valor_total_compras as valor_compras
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_query IS NULL OR c.nome_crm ILIKE '%' || p_query || '%' OR c.cnpj LIKE '%' || p_query || '%')
  AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf)
  AND (p_cidade IS NULL OR LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade))
  AND (p_status IS NULL OR c.status::text = p_status)
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;
