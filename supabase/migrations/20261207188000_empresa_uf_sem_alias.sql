-- CONTINUACAO DA RECUPERACAO DA PR #533.
--
-- A migration 20261207183000 (conteudo integral da PR #533) trocou `c.uf`/`c.cidade`
-- por public.empresa_uf(c.id)/empresa_cidade(c.id) apenas onde o alias da tabela era
-- literalmente `c` (regexp `\mc\.uf\M`). Seis funcoes escaparam porque usam
-- companies SEM aliasing, entao a coluna aparece solta (`uf = p_uf`, `FROM companies
-- WHERE uf IN (...)`, `COALESCE(uf,'N/I')`). Medido em producao depois da 183000:
--   get_stats_by_uf, get_stats_by_city, get_heatmap_by_uf, get_regional_coverage,
--   get_geographic_analysis (COUNT(DISTINCT uf) em company_addresses, que tem
--   `estado`) e get_expansion_potential. As seis continuavam estourando 42703.
--
-- Correcao: subconsulta canonica `SELECT c.id, public.empresa_uf(c.id) AS uf,
-- public.empresa_cidade(c.id) AS cidade FROM companies c` e troca so da coluna solta.
-- Mesma assinatura, grants e SECURITY INVOKER; nada mais do corpo muda.
--
-- FORA DESTE BLOCO (outra causa, ja tratada por #529/#20261207182000 ou por drift
-- distinto): export_companies_csv_v2, list_companies_by_region,
-- search_companies_advanced (uuid = integer: salespeople.id), find_companies_same_city
-- (id ambiguo), get_unassigned_companies (company_id ambiguo).

CREATE OR REPLACE FUNCTION public.get_stats_by_uf(p_uf text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  IF p_uf IS NOT NULL THEN
    SELECT jsonb_build_object(
      'uf', p_uf,
      'empresas', (SELECT COUNT(*) FROM (SELECT c.id, public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf = p_uf),
      'empresas_ativas', (SELECT COUNT(*) FROM (SELECT c.id, public.empresa_uf(c.id) AS uf, c.status FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf = p_uf AND x.status = 'ativo'),
      'contatos', (SELECT COUNT(*) FROM contacts ct JOIN companies c ON c.id = ct.company_id WHERE public.empresa_uf(c.id) = p_uf AND ct.deleted_at IS NULL),
      'clientes', (SELECT COUNT(*) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) = p_uf AND cu.deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) = p_uf AND cu.deleted_at IS NULL),
      'cidades', (
        SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
        FROM (
          SELECT cidade, COUNT(*) as total FROM (SELECT public.empresa_cidade(c.id) AS cidade FROM companies c WHERE c.deleted_at IS NULL) x
          WHERE x.cidade IS NOT NULL GROUP BY x.cidade LIMIT 10
        ) t
      )
    ) INTO result;
  ELSE
    SELECT jsonb_build_object(
      'resumo_por_uf', (
        SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
        FROM (
          SELECT 
            COALESCE(uf, 'N/I') as uf,
            COUNT(*) as total,
            COUNT(*) FILTER (WHERE status = 'ativo') as ativos
          FROM (SELECT public.empresa_uf(c.id) AS uf, c.status FROM companies c WHERE c.deleted_at IS NULL) x
          GROUP BY x.uf
        ) t
      )
    ) INTO result;
  END IF;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_stats_by_city(p_cidade text, p_uf text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'cidade', p_cidade,
    'uf', p_uf,
    'empresas', (SELECT COUNT(*) FROM (SELECT c.id, c.status, public.empresa_cidade(c.id) AS cidade, public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE LOWER(x.cidade) = LOWER(p_cidade) AND (p_uf IS NULL OR x.uf = p_uf)),
    'empresas_ativas', (SELECT COUNT(*) FROM (SELECT c.id, c.status, public.empresa_cidade(c.id) AS cidade, public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE LOWER(x.cidade) = LOWER(p_cidade) AND (p_uf IS NULL OR x.uf = p_uf) AND x.status = 'ativo'),
    'clientes_ativados', (
      SELECT COUNT(*) FROM customers cu 
      JOIN companies c ON c.id = cu.company_id 
      WHERE LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade) AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf) AND cu.cliente_ativado = true AND cu.deleted_at IS NULL
    ),
    'valor_total', (
      SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu 
      JOIN companies c ON c.id = cu.company_id 
      WHERE LOWER(public.empresa_cidade(c.id)) = LOWER(p_cidade) AND (p_uf IS NULL OR public.empresa_uf(c.id) = p_uf) AND cu.deleted_at IS NULL
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_heatmap_by_uf()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'timestamp', now(),
    'por_uf', (
      SELECT jsonb_object_agg(COALESCE(uf, 'N/I'), total)
      FROM (
        SELECT x.uf, COUNT(*) as total
        FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x
        GROUP BY x.uf
      ) t
    ),
    'valor_por_uf', (
      SELECT jsonb_object_agg(COALESCE(uf, 'N/I'), valor)
      FROM (
        SELECT public.empresa_uf(c.id) AS uf, COALESCE(SUM(cu.valor_total_compras), 0) as valor
        FROM companies c
        LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        WHERE c.deleted_at IS NULL
        GROUP BY public.empresa_uf(c.id)
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_regional_coverage()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'timestamp', now(),
    'por_regiao', jsonb_build_object(
      'sudeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('SP', 'RJ', 'MG', 'ES')),
      'sul', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('PR', 'SC', 'RS')),
      'nordeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('BA', 'PE', 'CE', 'MA', 'PB', 'RN', 'AL', 'SE', 'PI')),
      'centro_oeste', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('GO', 'MT', 'MS', 'DF')),
      'norte', (SELECT COUNT(*) FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf IN ('AM', 'PA', 'AC', 'RO', 'RR', 'AP', 'TO'))
    ),
    'valor_por_regiao', jsonb_build_object(
      'sudeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('SP', 'RJ', 'MG', 'ES') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'sul', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('PR', 'SC', 'RS') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'nordeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('BA', 'PE', 'CE', 'MA', 'PB', 'RN', 'AL', 'SE', 'PI') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'centro_oeste', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('GO', 'MT', 'MS', 'DF') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL),
      'norte', (SELECT COALESCE(SUM(cu.valor_total_compras), 0) FROM customers cu JOIN companies c ON c.id = cu.company_id WHERE public.empresa_uf(c.id) IN ('AM', 'PA', 'AC', 'RO', 'RR', 'AP', 'TO') AND c.deleted_at IS NULL AND cu.deleted_at IS NULL)
    ),
    'top_5_cidades', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT public.empresa_cidade(c.id), public.empresa_uf(c.id), COUNT(*) as total
        FROM companies c
        WHERE public.empresa_cidade(c.id) IS NOT NULL AND public.empresa_cidade(c.id) != '' AND c.deleted_at IS NULL
        GROUP BY public.empresa_cidade(c.id), public.empresa_uf(c.id)
        ORDER BY COUNT(*) DESC
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_geographic_analysis()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_result JSONB;
BEGIN
  SELECT jsonb_build_object(
    'by_state', (
      SELECT jsonb_object_agg(state, cnt)
      FROM (
        SELECT 
          COALESCE(
            (SELECT estado FROM company_addresses ca WHERE ca.company_id = c.id AND ca.id = public.empresa_endereco_id(c.id) LIMIT 1),
            'Não informado'
          ) as state,
          COUNT(*) as cnt
        FROM companies c
        WHERE c.deleted_at IS NULL AND c.status = 'ativo'
        GROUP BY 1
        ORDER BY cnt DESC
      ) sub
    ),
    'top_cities', (
      SELECT jsonb_agg(jsonb_build_object('city', city, 'state', state, 'count', cnt))
      FROM (
        SELECT 
          ca.cidade as city,
          ca.estado as state,
          COUNT(*) as cnt
        FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id
        WHERE c.deleted_at IS NULL AND c.status = 'ativo'
          AND ca.id = public.empresa_endereco_id(c.id)
        GROUP BY ca.cidade, ca.estado
        ORDER BY cnt DESC
        LIMIT 20
      ) sub
    ),
    'coverage_summary', jsonb_build_object(
      'total_states', (
        SELECT COUNT(DISTINCT ca.estado) FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id WHERE c.deleted_at IS NULL
      ),
      'total_cities', (
        SELECT COUNT(DISTINCT cidade) FROM company_addresses ca
        JOIN companies c ON c.id = ca.company_id WHERE c.deleted_at IS NULL
      ),
      'companies_with_address', (
        SELECT COUNT(DISTINCT company_id) FROM company_addresses
      )
    )
  ) INTO v_result;
  
  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_expansion_potential()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'timestamp', now(),
    'ufs_sem_presenca', (
      SELECT jsonb_agg(uf_br)
      FROM (VALUES ('AC'),('AL'),('AP'),('AM'),('BA'),('CE'),('DF'),('ES'),('GO'),('MA'),
                   ('MT'),('MS'),('MG'),('PA'),('PB'),('PR'),('PE'),('PI'),('RJ'),('RN'),
                   ('RS'),('RO'),('RR'),('SC'),('SP'),('SE'),('TO')) as ufs(uf_br)
      WHERE NOT EXISTS (SELECT 1 FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x WHERE x.uf = uf_br)
    ),
    'ufs_pouca_presenca', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT uf, COUNT(*) as total
        FROM (SELECT public.empresa_uf(c.id) AS uf FROM companies c WHERE c.deleted_at IS NULL) x
        WHERE x.uf IS NOT NULL
        GROUP BY x.uf
        HAVING COUNT(*) < 5
        ORDER BY COUNT(*)
      ) t
    ),
    'oportunidades', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT public.empresa_uf(c.id), COUNT(*) as empresas, 
               COUNT(*) FILTER (WHERE cu.ja_comprou = true) as compraram,
               ROUND(COUNT(*) FILTER (WHERE cu.ja_comprou = true)::numeric / NULLIF(COUNT(*), 0) * 100, 2) as taxa_conversao
        FROM companies c
        LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        WHERE c.deleted_at IS NULL AND public.empresa_uf(c.id) IS NOT NULL
        GROUP BY public.empresa_uf(c.id)
        HAVING COUNT(*) >= 10 AND ROUND(COUNT(*) FILTER (WHERE cu.ja_comprou = true)::numeric / NULLIF(COUNT(*), 0) * 100, 2) < 20
        ORDER BY COUNT(*) DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
