-- Seis relatorios de cliente voltam a responder: o nome do vendedor sai da propria tabela.
--
-- Causa: as funcoes faziam LEFT JOIN salespeople s ON s.id = cu.vendedor_id e liam s.nome.
-- Hoje salespeople.id e uuid e a coluna de nome e `name`, enquanto customers.vendedor_id e
-- integer (id legado). O join nao compila e as seis falham com
-- 42883 operator does not exist: uuid = integer -- antes de devolver qualquer linha.
--
-- Correcao: customers ja carrega vendedor_nome preenchido, ao lado de vendedor_id. O join com
-- salespeople sai e o nome passa a vir de cu.vendedor_nome. Assinatura, colunas de retorno,
-- filtros, ordenacao e volatilidade seguem identicos: so muda a origem do nome do vendedor.
--
-- Idempotente: CREATE OR REPLACE com a mesma assinatura; rodar de novo reescreve o mesmo corpo.
-- Rollback: reaplicar a versao anterior destas seis funcoes (migrations anteriores no historico).

CREATE OR REPLACE FUNCTION public.get_top_customers(p_limit integer DEFAULT 10, p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS TABLE(ranking bigint, company_id uuid, nome_crm text, valor_total_compras numeric, total_pedidos integer, ticket_medio numeric, vendedor_nome text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    ROW_NUMBER() OVER (ORDER BY cu.valor_total_compras DESC NULLS LAST) as ranking,
    c.id as company_id,
    c.nome_crm,
    cu.valor_total_compras,
    cu.total_pedidos,
    cu.ticket_medio,
    cu.vendedor_nome
  FROM customers cu
  JOIN companies c ON c.id = cu.company_id
  WHERE cu.ja_comprou = true
  AND cu.deleted_at IS NULL
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  ORDER BY cu.valor_total_compras DESC NULLS LAST
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_customer_ranking(p_limit integer DEFAULT 20, p_order_by text DEFAULT 'valor'::text)
 RETURNS TABLE(ranking integer, company_id uuid, nome_crm text, vendedor_nome text, valor_total_compras numeric, total_pedidos integer, ticket_medio numeric, dias_como_cliente integer)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    ROW_NUMBER() OVER (
      ORDER BY
        CASE WHEN p_order_by = 'valor' THEN cu.valor_total_compras END DESC NULLS LAST,
        CASE WHEN p_order_by = 'pedidos' THEN cu.total_pedidos END DESC NULLS LAST,
        CASE WHEN p_order_by = 'ticket' THEN cu.ticket_medio END DESC NULLS LAST,
        CASE WHEN p_order_by = 'antiguidade' THEN cu.created_at END ASC NULLS LAST
    )::int as ranking,
    c.id as company_id,
    c.nome_crm,
    cu.vendedor_nome,
    cu.valor_total_compras,
    cu.total_pedidos,
    cu.ticket_medio,
    EXTRACT(DAY FROM now() - cu.created_at)::int as dias_como_cliente
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  ORDER BY ranking
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_recovery_list(p_days_inactive integer DEFAULT 60, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, vendedor_nome text, valor_total_compras numeric, ultima_interacao timestamp with time zone, dias_inativo integer, contatos integer, priority text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    c.id as company_id,
    c.nome_crm,
    cu.vendedor_nome,
    cu.valor_total_compras,
    (SELECT MAX(i.created_at) FROM interactions i WHERE i.company_id = c.id) as ultima_interacao,
    EXTRACT(DAY FROM now() - (SELECT MAX(i.created_at) FROM interactions i WHERE i.company_id = c.id))::int as dias_inativo,
    (SELECT COUNT(*)::int FROM contacts ct WHERE ct.company_id = c.id AND ct.deleted_at IS NULL) as contatos,
    CASE
      WHEN cu.valor_total_compras > 10000 THEN 'alta'
      WHEN cu.valor_total_compras > 1000 THEN 'media'
      ELSE 'baixa'
    END as priority
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  WHERE c.deleted_at IS NULL
  AND cu.cliente_ativado = true
  AND NOT EXISTS (
    SELECT 1 FROM interactions i
    WHERE i.company_id = c.id
    AND i.created_at >= now() - (p_days_inactive || ' days')::interval
  )
  ORDER BY cu.valor_total_compras DESC NULLS LAST
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_upsell_opportunities(p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, vendedor_nome text, valor_total_compras numeric, ticket_medio numeric, total_pedidos integer, dias_desde_ultima_compra integer, oportunidade_score integer)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    c.id as company_id,
    c.nome_crm,
    cu.vendedor_nome,
    cu.valor_total_compras,
    cu.ticket_medio,
    cu.total_pedidos,
    EXTRACT(DAY FROM now() - cu.updated_at)::int as dias_desde_ultima_compra,
    -- Score de oportunidade: baseado em historico de compras e tempo
    (
      CASE WHEN cu.valor_total_compras > 10000 THEN 30 ELSE LEAST(cu.valor_total_compras::int / 500, 20) END +
      CASE WHEN cu.total_pedidos > 5 THEN 25 ELSE cu.total_pedidos * 5 END +
      CASE
        WHEN EXTRACT(DAY FROM now() - cu.updated_at) BETWEEN 30 AND 90 THEN 30
        WHEN EXTRACT(DAY FROM now() - cu.updated_at) BETWEEN 91 AND 180 THEN 15
        ELSE 5
      END
    )::int as oportunidade_score
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  AND cu.cliente_ativado = true
  ORDER BY oportunidade_score DESC
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_crosssell_opportunities(p_limit integer DEFAULT 20)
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
    'oportunidades', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT
          c.id, c.nome_crm, cu.valor_total_compras, cu.total_pedidos,
          ROUND(cu.valor_total_compras / NULLIF(cu.total_pedidos, 0), 2) as ticket_atual,
          (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL) as ticket_medio_geral,
          cu.vendedor_nome as vendedor
        FROM companies c
        JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        WHERE cu.ja_comprou = true AND cu.cliente_ativado = true
        AND cu.ticket_medio < (SELECT AVG(ticket_medio) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL)
        AND cu.valor_total_compras > 5000
        ORDER BY cu.valor_total_compras DESC
        LIMIT p_limit
      ) t
    ),
    'potencial_aumento', (
      SELECT ROUND(SUM(
        (SELECT AVG(ticket_medio) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL) - cu.ticket_medio
      ), 2)
      FROM customers cu
      WHERE cu.ja_comprou = true AND cu.cliente_ativado = true AND cu.deleted_at IS NULL
      AND cu.ticket_medio < (SELECT AVG(ticket_medio) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL)
    )
  ) INTO result;

  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_ltv_analysis()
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
    'metricas_globais', jsonb_build_object(
      'ltv_medio', (
        SELECT ROUND(AVG(valor_total_compras * 24 / GREATEST(EXTRACT(EPOCH FROM now() - created_at) / (30 * 24 * 60 * 60), 1)), 2)
        FROM customers WHERE ja_comprou = true AND valor_total_compras > 0 AND deleted_at IS NULL
      ),
      'valor_medio_cliente', (SELECT ROUND(AVG(valor_total_compras), 2) FROM customers WHERE ja_comprou = true AND deleted_at IS NULL),
      'ticket_medio_global', (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL)
    ),
    'distribuicao_ltv', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.ordem)
      FROM (
        SELECT
          categoria,
          ordem,
          COUNT(*) as total,
          ROUND(AVG(valor_total_compras), 2) as valor_medio
        FROM (
          SELECT
            valor_total_compras,
            CASE
              WHEN valor_total_compras >= 50000 THEN 'platinum'
              WHEN valor_total_compras >= 20000 THEN 'gold'
              WHEN valor_total_compras >= 5000 THEN 'silver'
              ELSE 'bronze'
            END as categoria,
            CASE
              WHEN valor_total_compras >= 50000 THEN 1
              WHEN valor_total_compras >= 20000 THEN 2
              WHEN valor_total_compras >= 5000 THEN 3
              ELSE 4
            END as ordem
          FROM customers WHERE ja_comprou = true AND deleted_at IS NULL
        ) sub
        GROUP BY categoria, ordem
      ) t
    ),
    'top_10_ltv', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT
          c.nome_crm,
          cu.valor_total_compras,
          cu.total_pedidos,
          cu.vendedor_nome as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;

  RETURN result;
END;
$function$;

-- Verificacao: as seis tem de compilar. Se qualquer uma continuar reprovada, a migration falha.
DO $$
DECLARE
  v_quebradas text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'plpgsql_check') THEN
    RAISE NOTICE 'plpgsql_check ausente: verificacao estatica nao executada';
    RETURN;
  END IF;

  SELECT string_agg(DISTINCT f.assinatura, ', ')
    INTO v_quebradas
  FROM (
    SELECT p.oid, p.oid::regprocedure::text AS assinatura
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.oid IN (
        'public.get_top_customers(integer,integer)'::regprocedure,
        'public.get_customer_ranking(integer,text)'::regprocedure,
        'public.get_recovery_list(integer,integer)'::regprocedure,
        'public.get_upsell_opportunities(integer)'::regprocedure,
        'public.get_crosssell_opportunities(integer)'::regprocedure,
        'public.get_ltv_analysis()'::regprocedure
      )
  ) f
  WHERE EXISTS (
    SELECT 1 FROM plpgsql_check_function_tb(f.oid, fatal_errors => true) c
    WHERE (c).level = 'error'
  );

  IF v_quebradas IS NOT NULL THEN
    RAISE EXCEPTION 'Funcoes ainda reprovadas no plpgsql_check: %', v_quebradas;
  END IF;
END
$$;
