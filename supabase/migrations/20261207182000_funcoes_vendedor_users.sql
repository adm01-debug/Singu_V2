-- Funcoes de vendedor voltam a ler public.users em vez de public.salespeople
--
-- CAUSA
--   public.salespeople tem id uuid; o restante do schema identifica vendedor por
--   vendedor_id integer e por interactions.usuario_responsavel_id integer, e as 20 views
--   vw_* do projeto fazem JOIN public.users u ON u.id = <tabela>.vendedor_id. As funcoes
--   deste grupo continuavam apontando para salespeople e por isso falhavam em producao
--   com "operator does not exist: integer = uuid" / "uuid = integer". Confirmado com
--   plpgsql_check e com execucao real em producao em 2026-12-07 (get_team_productivity_report,
--   get_abc_analysis e get_upsell_opportunities retornavam erro e passaram a retornar dados).
--
-- CORRECAO
--   Recriar as funcoes deste grupo exatamente como estao no banco, com as unicas trocas:
--     FROM/JOIN salespeople  ->  FROM/JOIN users   (users e a tabela canonica de vendedor)
--     s.nome                 ->  s.name
--     cu.total_compras       ->  cu.valor_total_compras
--     cu.ultima_compra       ->  cu.data_ultima_compra
--     i.resumo_interacao     ->  i.resumo
--   Nenhuma outra mudanca: mesma assinatura, mesmos RETURNS, mesma volatilidade, mesmo
--   SECURITY e mesmo search_path. Os corpos foram extraidos de producao depois da
--   correcao, com pg_get_functiondef().
--
-- ESCOPO DE PROPOSITO
--   As funcoes deste grupo que continuam reprovadas no plpgsql_check por outro motivo
--   (colunas c.email/c.cidade/c.uf que hoje vivem em company_addresses/company_emails,
--   alerts.resolved_at, interactions.tipo_interacao, referencias ambiguas de company_id e
--   agregado sobre window function) NAO foram tocadas aqui: seguem exatamente como estavam,
--   para nao trocar semantica sem verificacao. Elas estao listadas no relatorio do bloco.
--
-- IDEMPOTENCIA
--   Todas as instrucoes sao CREATE OR REPLACE de funcao: reaplicar nao tem efeito
--   colateral. Nao ha DDL de tabela nem DML.
--
-- ROLLBACK
--   Nao altera dados. Para voltar, reaplicar as definicoes anteriores com CREATE OR REPLACE
--   (estao no historico de migrations e no backup de definicoes de 2026-12-07).


CREATE OR REPLACE FUNCTION public.generate_weekly_report(p_week_start date DEFAULT (date_trunc('week'::text, now()))::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  week_end date := p_week_start + interval '6 days';
BEGIN
  SELECT jsonb_build_object(
    'semana', jsonb_build_object('inicio', p_week_start, 'fim', week_end),
    'gerado_em', now(),
    'totais', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date BETWEEN p_week_start AND week_end AND deleted_at IS NULL),
      'contatos_novos', (SELECT COUNT(*) FROM contacts WHERE created_at::date BETWEEN p_week_start AND week_end AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date BETWEEN p_week_start AND week_end),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at::date BETWEEN p_week_start AND week_end AND deleted_at IS NULL)
    ),
    'evolucao_diaria', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dia)
      FROM (
        SELECT 
          d::date as dia,
          (SELECT COUNT(*) FROM companies WHERE created_at::date = d::date AND deleted_at IS NULL) as empresas,
          (SELECT COUNT(*) FROM interactions WHERE created_at::date = d::date) as interacoes
        FROM generate_series(p_week_start, week_end, '1 day') d
      ) t
    ),
    'ranking_vendedores', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date BETWEEN p_week_start AND week_end
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_abc_analysis()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  total_value numeric;
BEGIN
  SELECT COALESCE(SUM(valor_total_compras), 0) INTO total_value
  FROM customers WHERE ja_comprou = true AND deleted_at IS NULL;
  
  SELECT jsonb_build_object(
    'timestamp', now(),
    'valor_total', total_value,
    'classificacao', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        WITH ranked AS (
          SELECT 
            cu.company_id,
            c.nome_crm,
            cu.valor_total_compras,
            SUM(cu.valor_total_compras) OVER (ORDER BY cu.valor_total_compras DESC) as cumsum,
            (SUM(cu.valor_total_compras) OVER (ORDER BY cu.valor_total_compras DESC) / NULLIF(total_value, 0) * 100) as cumsum_pct
          FROM customers cu
          JOIN companies c ON c.id = cu.company_id
          WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL AND cu.valor_total_compras > 0
        )
        SELECT 
          CASE 
            WHEN cumsum_pct <= 80 THEN 'A'
            WHEN cumsum_pct <= 95 THEN 'B'
            ELSE 'C'
          END as classe,
          COUNT(*) as clientes,
          ROUND(SUM(valor_total_compras), 2) as valor_total,
          ROUND(SUM(valor_total_compras) / NULLIF(total_value, 0) * 100, 2) as percentual
        FROM ranked
        GROUP BY CASE 
            WHEN cumsum_pct <= 80 THEN 'A'
            WHEN cumsum_pct <= 95 THEN 'B'
            ELSE 'C'
          END
        ORDER BY classe
      ) t
    ),
    'top_classe_a', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT c.nome_crm, cu.valor_total_compras, s.name as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_churn_risk_analysis()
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
    'categorias_risco', jsonb_build_object(
      'alto_risco', (
        SELECT COUNT(*) FROM customers cu
        WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days')
      ),
      'medio_risco', (
        SELECT COUNT(*) FROM customers cu
        WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
        AND EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days' AND i.created_at < now() - interval '30 days')
      ),
      'baixo_risco', (
        SELECT COUNT(*) FROM customers cu
        WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
        AND EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '30 days')
      )
    ),
    'clientes_alto_risco', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dias_sem_interacao DESC)
      FROM (
        SELECT 
          cu.company_id,
          c.nome_crm,
          cu.valor_total_compras,
          EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = cu.company_id))::int as dias_sem_interacao,
          s.name as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days')
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 20
      ) t
    ),
    'valor_em_risco', (
      SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers cu
      WHERE cu.cliente_ativado = true AND cu.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days')
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_cold_leads_analysis(p_days integer DEFAULT 60)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'dias_sem_contato', p_days,
    'total_leads_frios', (
      SELECT COUNT(*) FROM companies c
      WHERE c.deleted_at IS NULL
      AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.leads_frios DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(c.id) as leads_frios
        FROM companies c
        JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        JOIN users s ON s.id = cu.vendedor_id
        WHERE c.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
        GROUP BY s.id, s.name
      ) t
    ),
    'top_leads_frios_valor', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT c.id, c.nome_crm, cu.valor_total_compras,
               (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id) as ultima_interacao
        FROM companies c
        JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        WHERE c.deleted_at IS NULL AND cu.ja_comprou = true
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_commission_ranking(p_start_date date DEFAULT (date_trunc('month'::text, now()))::date, p_end_date date DEFAULT CURRENT_DATE, p_taxa_comissao numeric DEFAULT 5.0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo', jsonb_build_object('inicio', p_start_date, 'fim', p_end_date),
    'taxa_comissao', p_taxa_comissao,
    'ranking', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.comissao DESC)
      FROM (
        SELECT 
          s.id,
          s.name,
          COALESCE(SUM(cu.valor_total_compras), 0) as total_vendas,
          ROUND(COALESCE(SUM(cu.valor_total_compras), 0) * (p_taxa_comissao / 100), 2) as comissao,
          COUNT(cu.id) as clientes
        FROM users s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.ja_comprou = true AND cu.updated_at::date BETWEEN p_start_date AND p_end_date AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    ),
    'total_comissoes', (
      SELECT ROUND(SUM(valor_total_compras) * (p_taxa_comissao / 100), 2)
      FROM customers WHERE ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL
    )
  ) INTO result;
  
  RETURN result;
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
          s.name as vendedor
        FROM companies c
        JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
        LEFT JOIN users s ON s.id = cu.vendedor_id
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
    s.name as vendedor_nome,
    cu.valor_total_compras,
    cu.total_pedidos,
    cu.ticket_medio,
    EXTRACT(DAY FROM now() - cu.created_at)::int as dias_como_cliente
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  ORDER BY ranking
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_customers_report()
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
    'totais', jsonb_build_object(
      'total', (SELECT COUNT(*) FROM customers WHERE deleted_at IS NULL),
      'ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL),
      'compradores', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL)
    ),
    'distribuicao_valor', jsonb_build_object(
      'acima_100k', (SELECT COUNT(*) FROM customers WHERE valor_total_compras >= 100000 AND deleted_at IS NULL),
      'entre_50k_100k', (SELECT COUNT(*) FROM customers WHERE valor_total_compras >= 50000 AND valor_total_compras < 100000 AND deleted_at IS NULL),
      'entre_10k_50k', (SELECT COUNT(*) FROM customers WHERE valor_total_compras >= 10000 AND valor_total_compras < 50000 AND deleted_at IS NULL),
      'abaixo_10k', (SELECT COUNT(*) FROM customers WHERE (valor_total_compras < 10000 OR valor_total_compras IS NULL) AND deleted_at IS NULL)
    ),
    'ticket_medio_global', (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL),
    'top_10', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT c.nome_crm, cu.valor_total_compras, cu.total_pedidos, s.name as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_efficiency_report(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  start_date timestamptz := now() - (p_days || ' days')::interval;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'metricas_globais', jsonb_build_object(
      'empresas_criadas', (SELECT COUNT(*) FROM companies WHERE created_at >= start_date AND deleted_at IS NULL),
      'contatos_criados', (SELECT COUNT(*) FROM contacts WHERE created_at >= start_date AND deleted_at IS NULL),
      'interacoes_realizadas', (SELECT COUNT(*) FROM interactions WHERE created_at >= start_date),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL),
      'clientes_compradores', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND updated_at >= start_date AND deleted_at IS NULL)
    ),
    'taxas_conversao', jsonb_build_object(
      'empresa_para_contato', ROUND(
        (SELECT COUNT(DISTINCT company_id) FROM contacts WHERE created_at >= start_date AND deleted_at IS NULL)::numeric /
        NULLIF((SELECT COUNT(*) FROM companies WHERE created_at >= start_date AND deleted_at IS NULL), 0) * 100, 2
      ),
      'contato_para_interacao', ROUND(
        (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE created_at >= start_date)::numeric /
        NULLIF((SELECT COUNT(DISTINCT company_id) FROM contacts WHERE created_at >= start_date AND deleted_at IS NULL), 0) * 100, 2
      ),
      'interacao_para_cliente', ROUND(
        (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL)::numeric /
        NULLIF((SELECT COUNT(DISTINCT company_id) FROM interactions WHERE created_at >= start_date), 0) * 100, 2
      ),
      'cliente_para_compra', ROUND(
        (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND updated_at >= start_date AND deleted_at IS NULL)::numeric /
        NULLIF((SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL), 0) * 100, 2
      )
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.taxa_conversao DESC NULLS LAST)
      FROM (
        SELECT 
          s.name as vendedor,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as interacoes,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL) as ativados,
          ROUND(
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL)::numeric /
            NULLIF((SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date), 0) * 100, 2
          ) as taxa_conversao
        FROM users s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_first_purchase_analysis(p_days integer DEFAULT 90)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'primeiras_compras', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.data_compra DESC)
      FROM (
        SELECT c.id, c.nome_crm, cu.valor_total_compras, cu.updated_at as data_compra, s.name as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.ja_comprou = true
        AND cu.total_pedidos = 1
        AND cu.updated_at >= now() - (p_days || ' days')::interval
        AND cu.deleted_at IS NULL
        ORDER BY cu.updated_at DESC
        LIMIT 20
      ) t
    ),
    'total_novas_conversoes', (
      SELECT COUNT(*) FROM customers
      WHERE ja_comprou = true AND total_pedidos = 1 AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL
    ),
    'valor_primeiras_compras', (
      SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers
      WHERE ja_comprou = true AND total_pedidos = 1 AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_goals_tracking(p_meta_interacoes_dia integer DEFAULT 5, p_meta_clientes_mes integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  today_start timestamptz := date_trunc('day', now());
  month_start timestamptz := date_trunc('month', now());
BEGIN
  SELECT jsonb_build_object(
    'metas', jsonb_build_object(
      'interacoes_dia', p_meta_interacoes_dia,
      'clientes_mes', p_meta_clientes_mes
    ),
    'equipe', jsonb_build_object(
      'interacoes_hoje', (SELECT COUNT(*) FROM interactions WHERE created_at >= today_start),
      'meta_diaria_pct', ROUND((SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= today_start) / (p_meta_interacoes_dia * (SELECT COUNT(*) FROM users)) * 100, 2),
      'clientes_ativados_mes', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL),
      'meta_mensal_pct', ROUND((SELECT COUNT(*)::numeric FROM customers WHERE cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL) / (p_meta_clientes_mes * (SELECT COUNT(*) FROM users)) * 100, 2)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.meta_diaria_pct DESC)
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= today_start) as interacoes_hoje,
          ROUND((SELECT COUNT(*)::numeric FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= today_start) / p_meta_interacoes_dia * 100, 2) as meta_diaria_pct,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL) as clientes_mes,
          ROUND((SELECT COUNT(*)::numeric FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL) / p_meta_clientes_mes * 100, 2) as meta_mensal_pct
        FROM users s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_interactions_by_salesperson(p_days integer DEFAULT 30)
 RETURNS TABLE(vendedor_id integer, vendedor_nome text, total_interacoes bigint, empresas_atendidas bigint, media_por_dia numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    s.id as vendedor_id,
    s.name as vendedor_nome,
    COUNT(i.id) as total_interacoes,
    COUNT(DISTINCT i.company_id) as empresas_atendidas,
    ROUND(COUNT(i.id)::numeric / p_days, 2) as media_por_dia
  FROM users s
  LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
  GROUP BY s.id, s.name
  ORDER BY total_interacoes DESC;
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
          s.name as vendedor
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_new_customers_report(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  start_date timestamptz := now() - (p_days || ' days')::interval;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'resumo', jsonb_build_object(
      'total_novos', (SELECT COUNT(*) FROM customers WHERE created_at >= start_date AND deleted_at IS NULL),
      'ativados', (SELECT COUNT(*) FROM customers WHERE created_at >= start_date AND cliente_ativado = true AND deleted_at IS NULL),
      'compradores', (SELECT COUNT(*) FROM customers WHERE created_at >= start_date AND ja_comprou = true AND deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE created_at >= start_date AND ja_comprou = true AND deleted_at IS NULL)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
      FROM (
        SELECT 
          s.name as vendedor,
          COUNT(cu.id) as total,
          COUNT(cu.id) FILTER (WHERE cu.cliente_ativado = true) as ativados,
          COUNT(cu.id) FILTER (WHERE cu.ja_comprou = true) as compradores,
          COALESCE(SUM(cu.valor_total_compras), 0) as valor
        FROM users s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.created_at >= start_date AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    ),
    'lista_novos', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT 
          cu.id,
          c.nome_crm,
          s.name as vendedor,
          cu.cliente_ativado,
          cu.ja_comprou,
          cu.valor_total_compras,
          cu.created_at
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        LEFT JOIN users s ON s.id = cu.vendedor_id
        WHERE cu.created_at >= start_date AND cu.deleted_at IS NULL
        LIMIT 50
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_pipeline_by_salesperson(p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_agg(row_to_json(t))
  INTO result
  FROM (
    SELECT 
      s.id as vendedor_id,
      s.name as vendedor,
      (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = false AND ja_comprou = false AND deleted_at IS NULL) as leads,
      (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND ja_comprou = false AND deleted_at IS NULL) as ativados,
      (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND deleted_at IS NULL) as compradores,
      (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND deleted_at IS NULL) as valor_carteira
    FROM users s
    WHERE (p_vendedor_id IS NULL OR s.id = p_vendedor_id)
  ) t;
  
  RETURN COALESCE(result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_portfolio_balance_suggestion()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  avg_per_seller numeric;
BEGIN
  SELECT ROUND(AVG(cnt), 0) INTO avg_per_seller
  FROM (SELECT COUNT(*) as cnt FROM customers WHERE vendedor_id IS NOT NULL AND deleted_at IS NULL GROUP BY vendedor_id) t;
  
  SELECT jsonb_build_object(
    'media_ideal', avg_per_seller,
    'vendedores_sobrecarregados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.id, s.name, COUNT(cu.id) as total, COUNT(cu.id) - avg_per_seller as excesso
        FROM users s
        JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        HAVING COUNT(cu.id) > avg_per_seller * 1.5
      ) t
    ),
    'vendedores_subutilizados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.id, s.name, COUNT(cu.id) as total, avg_per_seller - COUNT(cu.id) as capacidade
        FROM users s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        HAVING COUNT(cu.id) < avg_per_seller * 0.5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_portfolio_saturation()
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
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.total_clientes DESC)
      FROM (
        SELECT 
          s.id,
          s.name,
          COUNT(cu.id) as total_clientes,
          COUNT(cu.id) FILTER (WHERE cu.cliente_ativado = true) as ativos,
          ROUND(COALESCE(SUM(cu.valor_total_compras), 0), 2) as valor_carteira,
          CASE 
            WHEN COUNT(cu.id) >= 100 THEN 'saturado'
            WHEN COUNT(cu.id) >= 50 THEN 'alto'
            WHEN COUNT(cu.id) >= 20 THEN 'medio'
            ELSE 'baixo'
          END as nivel_saturacao
        FROM users s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    ),
    'sem_vendedor', (SELECT COUNT(*) FROM customers WHERE vendedor_id IS NULL AND deleted_at IS NULL),
    'media_por_vendedor', (
      SELECT ROUND(AVG(cnt), 2)
      FROM (SELECT COUNT(*) as cnt FROM customers WHERE deleted_at IS NULL GROUP BY vendedor_id) t
    )
  ) INTO result;
  
  RETURN result;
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
    s.name as vendedor_nome,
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
  LEFT JOIN users s ON s.id = cu.vendedor_id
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

CREATE OR REPLACE FUNCTION public.get_response_rate_by_salesperson(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.taxa_resposta DESC NULLS LAST)
      FROM (
        SELECT 
          s.id,
          s.name,
          COUNT(DISTINCT i.company_id) as empresas_contatadas,
          COUNT(DISTINCT cu.company_id) FILTER (WHERE cu.cliente_ativado = true) as convertidas,
          ROUND(
            COUNT(DISTINCT cu.company_id) FILTER (WHERE cu.cliente_ativado = true)::numeric / 
            NULLIF(COUNT(DISTINCT i.company_id), 0) * 100, 2
          ) as taxa_resposta,
          COUNT(i.id) as total_interacoes
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    ),
    'media_geral', (
      SELECT ROUND(AVG(taxa), 2)
      FROM (
        SELECT 
          COUNT(DISTINCT cu.company_id) FILTER (WHERE cu.cliente_ativado = true)::numeric / 
          NULLIF(COUNT(DISTINCT i.company_id), 0) * 100 as taxa
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_sales_analysis(p_start_date date DEFAULT ((now() - '30 days'::interval))::date, p_end_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo', jsonb_build_object('inicio', p_start_date, 'fim', p_end_date),
    'resumo', jsonb_build_object(
      'total_clientes_novos', (SELECT COUNT(*) FROM customers WHERE created_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'total_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE updated_at::date BETWEEN p_start_date AND p_end_date AND ja_comprou = true AND deleted_at IS NULL),
      'ticket_medio', (SELECT COALESCE(AVG(ticket_medio), 0) FROM customers WHERE updated_at::date BETWEEN p_start_date AND p_end_date AND ticket_medio > 0 AND deleted_at IS NULL)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.valor DESC)
      FROM (
        SELECT 
          s.name as vendedor,
          COUNT(cu.id) as clientes,
          COALESCE(SUM(cu.valor_total_compras), 0) as valor,
          COALESCE(AVG(cu.ticket_medio), 0) as ticket_medio
        FROM users s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.updated_at::date BETWEEN p_start_date AND p_end_date AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    ),
    'evolucao_diaria', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dia)
      FROM (
        SELECT 
          updated_at::date as dia,
          COUNT(*) as novos_clientes,
          COALESCE(SUM(valor_total_compras), 0) as valor
        FROM customers
        WHERE updated_at::date BETWEEN p_start_date AND p_end_date
        AND deleted_at IS NULL
        GROUP BY updated_at::date
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_sales_leaderboard(p_period text DEFAULT 'month'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  date_filter timestamptz;
BEGIN
  date_filter := CASE p_period
    WHEN 'day' THEN date_trunc('day', now())
    WHEN 'week' THEN date_trunc('week', now())
    WHEN 'month' THEN date_trunc('month', now())
    WHEN 'quarter' THEN date_trunc('quarter', now())
    WHEN 'year' THEN date_trunc('year', now())
    ELSE date_trunc('month', now())
  END;
  
  SELECT jsonb_build_object(
    'periodo', p_period,
    'desde', date_filter,
    'leaderboard', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          ROW_NUMBER() OVER (ORDER BY COALESCE(SUM(cu.valor_total_compras), 0) DESC) as posicao,
          s.id,
          s.name,
          COUNT(i.id) as interacoes,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND updated_at >= date_filter AND deleted_at IS NULL) as vendas,
          COALESCE(SUM(cu.valor_total_compras), 0) as valor_total
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= date_filter
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.ja_comprou = true AND cu.updated_at >= date_filter AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        ORDER BY COALESCE(SUM(cu.valor_total_compras), 0) DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_team_efficiency()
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
    'equipe', jsonb_build_object(
      'total_vendedores', (SELECT COUNT(*) FROM users),
      'vendedores_ativos_mes', (SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= date_trunc('month', now()))
    ),
    'metricas', jsonb_build_object(
      'interacoes_por_vendedor', ROUND(
        (SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= date_trunc('month', now())) /
        NULLIF((SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= date_trunc('month', now())), 0), 2
      ),
      'clientes_por_vendedor', ROUND(
        (SELECT COUNT(*)::numeric FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL) /
        NULLIF((SELECT COUNT(*) FROM users), 0), 2
      ),
      'valor_por_vendedor', ROUND(
        (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL) /
        NULLIF((SELECT COUNT(*) FROM users), 0), 2
      )
    ),
    'top_3_vendedores', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.name, COUNT(i.id) as interacoes
        FROM users s
        JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= date_trunc('month', now())
        GROUP BY s.id, s.name
        ORDER BY COUNT(i.id) DESC
        LIMIT 3
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_team_productivity_report(p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  start_date timestamptz := now() - (p_days || ' days')::interval;
BEGIN
  SELECT jsonb_build_object(
    'periodo_dias', p_days,
    'data_inicio', start_date,
    'resumo_equipe', jsonb_build_object(
      'total_vendedores', (SELECT COUNT(*) FROM users),
      'total_interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= start_date),
      'media_interacoes_vendedor', (
        SELECT ROUND(AVG(cnt), 2) FROM (
          SELECT COUNT(*) as cnt FROM interactions WHERE created_at >= start_date GROUP BY usuario_responsavel_id
        ) t
      ),
      'total_clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as interacoes,
          (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as empresas_contatadas,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= start_date AND deleted_at IS NULL) as clientes_ativados,
          CASE 
            WHEN (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) > p_days * 3 THEN 'acima_meta'
            WHEN (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) > p_days THEN 'na_meta'
            ELSE 'abaixo_meta'
          END as status_meta
        FROM users s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_ticket_analysis()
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
    'ticket_medio_global', (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL),
    'ticket_mediano', (SELECT PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY ticket_medio) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL),
    'distribuicao', jsonb_build_object(
      'ate_1000', (SELECT COUNT(*) FROM customers WHERE ticket_medio <= 1000 AND ticket_medio > 0 AND deleted_at IS NULL),
      'entre_1000_5000', (SELECT COUNT(*) FROM customers WHERE ticket_medio > 1000 AND ticket_medio <= 5000 AND deleted_at IS NULL),
      'entre_5000_10000', (SELECT COUNT(*) FROM customers WHERE ticket_medio > 5000 AND ticket_medio <= 10000 AND deleted_at IS NULL),
      'acima_10000', (SELECT COUNT(*) FROM customers WHERE ticket_medio > 10000 AND deleted_at IS NULL)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.ticket_medio DESC NULLS LAST)
      FROM (
        SELECT s.name, ROUND(AVG(cu.ticket_medio), 2) as ticket_medio, COUNT(cu.id) as clientes
        FROM users s
        JOIN customers cu ON cu.vendedor_id = s.id AND cu.ticket_medio > 0 AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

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
    s.name as vendedor_nome
  FROM customers cu
  JOIN companies c ON c.id = cu.company_id
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE cu.ja_comprou = true
  AND cu.deleted_at IS NULL
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  ORDER BY cu.valor_total_compras DESC NULLS LAST
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_top_customers(p_limit integer DEFAULT 10)
 RETURNS TABLE(company_id uuid, company_name text, total_revenue numeric, deals_count bigint, last_deal timestamp with time zone)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT 
    c.id, COALESCE(c.nome_fantasia, c.nome_crm),
    COALESCE(SUM(d.valor), 0), COUNT(d.id), MAX(d.closed_at)
  FROM companies c
  LEFT JOIN deals d ON d.company_id = c.id AND d.status = 'ganho'
  WHERE c.is_customer = true AND c.deleted_at IS NULL
  GROUP BY c.id, c.nome_fantasia, c.nome_crm
  ORDER BY 3 DESC
  LIMIT p_limit;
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
    s.name as vendedor_nome,
    cu.valor_total_compras,
    cu.ticket_medio,
    cu.total_pedidos,
    EXTRACT(DAY FROM now() - cu.updated_at)::int as dias_desde_ultima_compra,
    -- Score de oportunidade: baseado em histórico de compras e tempo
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
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  AND cu.cliente_ativado = true
  ORDER BY oportunidade_score DESC
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_upsell_opportunities(p_min_purchases numeric DEFAULT 5000, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, company_name text, current_value numeric, avg_ticket numeric, purchase_frequency integer, upsell_score numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text as company_name,
    cu.valor_total_compras::numeric as current_value,
    cu.ticket_medio::numeric as avg_ticket,
    cu.valor_total_compras::int as purchase_frequency,
    (
      (cu.valor_total_compras / 1000) +
      (cu.valor_total_compras * 10) +
      CASE WHEN cu.data_ultima_compra >= CURRENT_DATE - 60 THEN 30 ELSE 0 END
    )::numeric as upsell_score
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id
  WHERE c.deleted_at IS NULL
    AND cu.valor_total_compras >= p_min_purchases
    AND cu.cliente_ativado = true
  ORDER BY upsell_score DESC
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.list_companies_by_value_range(p_min numeric DEFAULT 0, p_max numeric DEFAULT NULL::numeric, p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, valor_compras numeric, total_pedidos integer, vendedor text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    c.nome_crm,
    cu.valor_total_compras as valor_compras,
    cu.total_pedidos,
    s.name as vendedor
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.valor_total_compras >= p_min
  AND (p_max IS NULL OR cu.valor_total_compras <= p_max)
  ORDER BY cu.valor_total_compras DESC
  LIMIT p_limit;
END;
$function$;
