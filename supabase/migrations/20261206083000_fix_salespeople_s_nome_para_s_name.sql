-- Corrige 51 funcoes de public que leem s.nome em salespeople (erro 42703 em producao)
--
-- CAUSA
--   A coluna `nome` de public.salespeople foi renomeada para `name` (hoje a tabela tem
--   id, name, email, avatar_url, commission_rate, is_active, role, auth_user_id,
--   created_at, updated_at; nao existe mais coluna `nome`). As funcoes que leem essa
--   coluna pelo alias `s` nao foram atualizadas junto com o rename, entao 51 funcoes de
--   ranking, leaderboard, comissao e produtividade por vendedor falham em runtime, em
--   producao, com 42703 "column s.nome does not exist". Confirmado executando
--   SELECT get_team_productivity_report(300) no banco de producao.
--
-- CORRECAO
--   Recriar as 51 funcoes exatamente como estao no banco, com a unica alteracao de trocar
--   o literal s.nome por s.name. Nenhuma outra mudanca: mesmo corpo, mesma assinatura,
--   mesma volatilidade, mesmo SECURITY e mesmo SET search_path. Nas 51 funcoes o alias `s`
--   e sempre salespeople (nenhuma outra tabela usa esse alias), por isso a troca e segura.
--
-- CONSEQUENCIA CONHECIDA
--   Em 18 das 51 funcoes o s.nome e selecionado sem alias dentro de um retorno jsonb, logo
--   a chave do JSON passa de "nome" para "name": compare_salespeople_detailed,
--   generate_daily_report, generate_weekly_report, get_cold_leads_analysis,
--   get_commission_ranking, get_daily_productivity, get_efficiency_metrics,
--   get_full_performance_report, get_gamified_leaderboard, get_monthly_performance_report,
--   get_portfolio_balance_suggestion, get_portfolio_saturation, get_realtime_performance,
--   get_response_rate_by_salesperson, get_sales_leaderboard, get_salespeople_ranking_v2,
--   get_team_efficiency, get_ticket_analysis. Hoje nenhuma dessas 51 funcoes e chamada por
--   src/ nem por supabase/functions/ (conferido com grep), portanto a troca de chave nao
--   quebra nenhum consumidor existente. generate_auto_daily_report usa
--   jsonb_build_object('nome', s.name) e list_salespeople_with_metrics declara a coluna de
--   saida como `nome` em RETURNS TABLE: nesses dois a chave continua "nome".
--
-- IDEMPOTENCIA
--   Todas as instrucoes abaixo sao CREATE OR REPLACE de funcao: a migration pode ser
--   aplicada mais de uma vez sem efeito colateral. Nao ha DDL de tabela, nem DML.
--
-- ROLLBACK (comentado)
--   Esta migration nao altera nenhum dado: so substitui o corpo de funcoes. Para voltar,
--   basta reaplicar a definicao anterior de cada funcao (as definicoes antigas, com a
--   coluna antiga, estao no historico de migrations em supabase/migrations/) usando
--   novamente CREATE OR REPLACE. Nenhum DROP e necessario e nenhum dado precisa ser
--   restaurado. Observacao: ao voltar, as funcoes voltam a falhar com 42703 enquanto a
--   coluna da tabela se chamar `name`.
--
-- FUNCOES RECRIADAS (51)
--   compare_salespeople
--   compare_salespeople_detailed
--   export_companies_csv_v2
--   generate_auto_daily_report
--   generate_daily_report
--   generate_weekly_report
--   get_abc_analysis
--   get_churn_prediction_list
--   get_churn_risk_analysis
--   get_cold_leads_analysis
--   get_commission_ranking
--   get_company_notes
--   get_crosssell_opportunities
--   get_customer_ranking
--   get_customers_report
--   get_daily_productivity
--   get_efficiency_metrics
--   get_efficiency_report
--   get_first_purchase_analysis
--   get_full_performance_report
--   get_gamified_leaderboard
--   get_goals_tracking
--   get_interaction_stats
--   get_interactions_by_salesperson
--   get_ltv_analysis
--   get_monthly_performance_report
--   get_new_customers_report
--   get_pipeline_by_salesperson
--   get_portfolio_balance_suggestion
--   get_portfolio_saturation
--   get_realtime_performance
--   get_recent_activity
--   get_recovery_list
--   get_response_rate_by_salesperson
--   get_response_time_analysis
--   get_sales_analysis
--   get_sales_leaderboard
--   get_salespeople_activity
--   get_salespeople_ranking
--   get_salespeople_ranking_v2
--   get_team_efficiency
--   get_team_productivity_report
--   get_ticket_analysis
--   get_top_customers
--   get_upsell_opportunities
--   get_urgent_actions
--   list_companies_by_region
--   list_companies_by_value_range
--   list_interactions_paginated
--   list_salespeople_with_metrics
--   search_companies_advanced

-- compare_salespeople(p_vendedor_ids integer[], p_days integer)
CREATE OR REPLACE FUNCTION public.compare_salespeople(p_vendedor_ids integer[], p_days integer DEFAULT 30)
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
    'vendedores', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND deleted_at IS NULL) as total_clientes,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND deleted_at IS NULL) as clientes_ativos,
          (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND deleted_at IS NULL) as valor_total,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as interacoes_periodo,
          (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as empresas_contatadas,
          ROUND(
            (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date)::numeric / p_days, 2
          ) as media_diaria
        FROM salespeople s
        WHERE s.id = ANY(p_vendedor_ids)
        ORDER BY valor_total DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- compare_salespeople_detailed(p_days integer)
CREATE OR REPLACE FUNCTION public.compare_salespeople_detailed(p_days integer DEFAULT 30)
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
    'vendedores', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.score DESC)
      FROM (
        SELECT 
          s.id,
          s.name,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= now() - (p_days || ' days')::interval) as interacoes,
          (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= now() - (p_days || ' days')::interval) as empresas,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND deleted_at IS NULL) as clientes_ativos,
          (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND deleted_at IS NULL) as valor_vendas,
          -- Score calculado
          (
            (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= now() - (p_days || ' days')::interval) * 1 +
            (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= now() - (p_days || ' days')::interval) * 5 +
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND deleted_at IS NULL) * 10
          ) as score
        FROM salespeople s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- export_companies_csv_v2(p_vendedor_id integer, p_status text, p_limit integer)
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
    c.email,
    c.telefone,
    c.cidade,
    c.uf,
    c.status::text,
    s.name as vendedor,
    COALESCE(cu.valor_total_compras::text, '0') as valor_compras,
    CASE WHEN cu.cliente_ativado THEN 'Sim' ELSE 'Não' END as cliente_ativo
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  AND (p_status IS NULL OR c.status::text = p_status)
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;

-- generate_auto_daily_report()
CREATE OR REPLACE FUNCTION public.generate_auto_daily_report()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'data', CURRENT_DATE,
    'gerado_em', now(),
    'resumo_dia', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date = CURRENT_DATE AND deleted_at IS NULL),
      'contatos_novos', (SELECT COUNT(*) FROM contacts WHERE created_at::date = CURRENT_DATE AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date = CURRENT_DATE),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at::date = CURRENT_DATE),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at::date = CURRENT_DATE)
    ),
    'destaques', jsonb_build_object(
      'vendedor_mais_ativo', (
        SELECT jsonb_build_object('nome', s.name, 'interacoes', COUNT(i.id))
        FROM salespeople s
        JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date = CURRENT_DATE
        GROUP BY s.id, s.name
        ORDER BY COUNT(i.id) DESC
        LIMIT 1
      ),
      'maior_venda', (
        SELECT jsonb_build_object('empresa', c.nome_crm, 'valor', cu.valor_total_compras)
        FROM customers cu
        JOIN companies c ON c.id = cu.company_id
        WHERE cu.ja_comprou = true AND cu.updated_at::date = CURRENT_DATE AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC
        LIMIT 1
      )
    ),
    'pendencias', jsonb_build_object(
      'followups_atrasados', (SELECT COUNT(*) FROM interactions WHERE followup_pendente = true AND data_followup < CURRENT_DATE),
      'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE resolved_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- generate_daily_report(p_date date)
CREATE OR REPLACE FUNCTION public.generate_daily_report(p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'data', p_date,
    'gerado_em', now(),
    'resumo', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date = p_date AND deleted_at IS NULL),
      'contatos_novos', (SELECT COUNT(*) FROM contacts WHERE created_at::date = p_date AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date = p_date),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at::date = p_date AND deleted_at IS NULL),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at::date = p_date),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at::date = p_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date = p_date
        GROUP BY s.id, s.name
        HAVING COUNT(i.id) > 0
      ) t
    ),
    'por_tipo_interacao', (
      SELECT jsonb_object_agg(COALESCE(tipo_interacao, 'outros'), cnt)
      FROM (SELECT tipo_interacao, COUNT(*) as cnt FROM interactions WHERE created_at::date = p_date GROUP BY tipo_interacao) t
    ),
    'empresas_criadas', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (SELECT id, nome_crm, cidade, uf FROM companies WHERE created_at::date = p_date AND deleted_at IS NULL LIMIT 10) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- generate_weekly_report(p_week_start date)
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
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date BETWEEN p_week_start AND week_end
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_abc_analysis()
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
        WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_churn_prediction_list(p_limit integer)
CREATE OR REPLACE FUNCTION public.get_churn_prediction_list(p_limit integer DEFAULT 50)
 RETURNS TABLE(company_id uuid, nome_crm text, dias_sem_contato integer, valor_historico numeric, risco text, vendedor text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    c.nome_crm,
    COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id))::int, 999) as dias_sem_contato,
    cu.valor_total_compras as valor_historico,
    CASE 
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 90 THEN 'crítico'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 60 THEN 'alto'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 30 THEN 'médio'
      ELSE 'baixo'
    END as risco,
    s.name as vendedor
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL AND cu.ja_comprou = true
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  ORDER BY dias_sem_contato DESC
  LIMIT p_limit;
END;
$function$;

-- get_churn_risk_analysis()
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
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

-- get_cold_leads_analysis(p_days integer)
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
        JOIN salespeople s ON s.id = cu.vendedor_id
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

-- get_commission_ranking(p_start_date date, p_end_date date, p_taxa_comissao numeric)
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
        FROM salespeople s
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

-- get_company_notes(p_company_id uuid, p_limit integer)
CREATE OR REPLACE FUNCTION public.get_company_notes(p_company_id uuid, p_limit integer DEFAULT 20)
 RETURNS TABLE(id uuid, nota text, vendedor_nome text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    i.id,
    i.resumo_interacao as nota,
    s.name as vendedor_nome,
    i.created_at
  FROM interactions i
  LEFT JOIN salespeople s ON s.id = i.usuario_responsavel_id
  WHERE i.company_id = p_company_id
  AND i.tipo_interacao = 'nota'
  ORDER BY i.created_at DESC
  LIMIT p_limit;
END;
$function$;

-- get_crosssell_opportunities(p_limit integer)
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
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

-- get_customer_ranking(p_limit integer, p_order_by text)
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
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  ORDER BY ranking
  LIMIT p_limit;
END;
$function$;

-- get_customers_report()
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
        WHERE cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_daily_productivity(p_date date)
CREATE OR REPLACE FUNCTION public.get_daily_productivity(p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'data', p_date,
    'metricas', jsonb_build_object(
      'empresas_criadas', (SELECT COUNT(*) FROM companies WHERE created_at::date = p_date AND deleted_at IS NULL),
      'contatos_criados', (SELECT COUNT(*) FROM contacts WHERE created_at::date = p_date AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date = p_date),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at::date = p_date),
      'followups_completados', (SELECT COUNT(*) FROM interactions WHERE followup_pendente = false AND updated_at::date = p_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT s.name, COUNT(i.id) as interacoes
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date = p_date
        GROUP BY s.id, s.name
        HAVING COUNT(i.id) > 0
      ) t
    ),
    'horarios_ativos', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.hora)
      FROM (
        SELECT EXTRACT(HOUR FROM created_at)::int as hora, COUNT(*) as total
        FROM interactions
        WHERE created_at::date = p_date
        GROUP BY EXTRACT(HOUR FROM created_at)::int
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_efficiency_metrics(p_days integer)
CREATE OR REPLACE FUNCTION public.get_efficiency_metrics(p_days integer DEFAULT 30)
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
    'metricas', jsonb_build_object(
      'interacoes_por_dia', ROUND((SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval) / p_days, 2),
      'empresas_por_interacao', ROUND((SELECT COUNT(DISTINCT company_id)::numeric FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval) / NULLIF((SELECT COUNT(*) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval), 0), 2),
      'taxa_resolucao_alertas', ROUND(
        (SELECT COUNT(*) FROM alerts WHERE resolved_at >= now() - (p_days || ' days')::interval)::numeric /
        NULLIF((SELECT COUNT(*) FROM alerts WHERE created_at >= now() - (p_days || ' days')::interval), 0) * 100, 2
      ),
      'taxa_followup_cumprido', ROUND(
        (SELECT COUNT(*) FROM interactions WHERE followup_pendente = false AND created_at >= now() - (p_days || ' days')::interval)::numeric /
        NULLIF((SELECT COUNT(*) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval), 0) * 100, 2
      )
    ),
    'vendedores_mais_eficientes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.name, COUNT(DISTINCT i.company_id) as empresas, COUNT(i.id) as interacoes,
               ROUND(COUNT(DISTINCT i.company_id)::numeric / NULLIF(COUNT(i.id), 0), 2) as eficiencia
        FROM salespeople s
        JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        GROUP BY s.id, s.name
        ORDER BY eficiencia DESC
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_efficiency_report(p_days integer)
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
        FROM salespeople s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_first_purchase_analysis(p_days integer)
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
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

-- get_full_performance_report(p_start_date date, p_end_date date)
CREATE OR REPLACE FUNCTION public.get_full_performance_report(p_start_date date DEFAULT (date_trunc('month'::text, now()))::date, p_end_date date DEFAULT CURRENT_DATE)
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
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'contatos_novos', (SELECT COUNT(*) FROM contacts WHERE created_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date BETWEEN p_start_date AND p_end_date),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'conversoes', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL),
      'valor_vendas', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.valor_vendas DESC NULLS LAST)
      FROM (
        SELECT 
          s.name,
          COUNT(DISTINCT i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL) as conversoes,
          (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL) as valor_vendas
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date BETWEEN p_start_date AND p_end_date
        GROUP BY s.id, s.name
      ) t
    ),
    'alertas', jsonb_build_object(
      'criados', (SELECT COUNT(*) FROM alerts WHERE created_at::date BETWEEN p_start_date AND p_end_date),
      'resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at::date BETWEEN p_start_date AND p_end_date)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_gamified_leaderboard(p_days integer)
CREATE OR REPLACE FUNCTION public.get_gamified_leaderboard(p_days integer DEFAULT 30)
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
    'leaderboard', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          ROW_NUMBER() OVER (ORDER BY score DESC) as posicao,
          s.id,
          s.name,
          COUNT(i.id) as interacoes,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL) as novos_clientes,
          ROUND(
            COUNT(i.id)::numeric +
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10, 0
          ) as score,
          CASE 
            WHEN ROW_NUMBER() OVER (ORDER BY 
              COUNT(i.id)::numeric +
              (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10 DESC
            ) = 1 THEN '🥇'
            WHEN ROW_NUMBER() OVER (ORDER BY 
              COUNT(i.id)::numeric +
              (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10 DESC
            ) = 2 THEN '🥈'
            WHEN ROW_NUMBER() OVER (ORDER BY 
              COUNT(i.id)::numeric +
              (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10 DESC
            ) = 3 THEN '🥉'
            ELSE ''
          END as medalha
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        GROUP BY s.id, s.name
        ORDER BY score DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_goals_tracking(p_meta_interacoes_dia integer, p_meta_clientes_mes integer)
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
      'meta_diaria_pct', ROUND((SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= today_start) / (p_meta_interacoes_dia * (SELECT COUNT(*) FROM salespeople)) * 100, 2),
      'clientes_ativados_mes', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL),
      'meta_mensal_pct', ROUND((SELECT COUNT(*)::numeric FROM customers WHERE cliente_ativado = true AND updated_at >= month_start AND deleted_at IS NULL) / (p_meta_clientes_mes * (SELECT COUNT(*) FROM salespeople)) * 100, 2)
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
        FROM salespeople s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_interaction_stats(p_days integer)
CREATE OR REPLACE FUNCTION public.get_interaction_stats(p_days integer DEFAULT 30)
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
    'totais', jsonb_build_object(
      'total', (SELECT COUNT(*) FROM interactions WHERE created_at >= start_date),
      'empresas_unicas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE created_at >= start_date),
      'media_diaria', ROUND((SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= start_date) / p_days, 2),
      'com_followup', (SELECT COUNT(*) FROM interactions WHERE created_at >= start_date AND followup_pendente = true)
    ),
    'por_tipo', (
      SELECT jsonb_object_agg(COALESCE(tipo_interacao, 'outros'), total)
      FROM (
        SELECT tipo_interacao, COUNT(*) as total
        FROM interactions WHERE created_at >= start_date
        GROUP BY tipo_interacao
      ) t
    ),
    'por_canal', (
      SELECT jsonb_object_agg(COALESCE(canal, 'outros'), total)
      FROM (
        SELECT canal, COUNT(*) as total
        FROM interactions WHERE created_at >= start_date
        GROUP BY canal
      ) t
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
      FROM (
        SELECT 
          s.name as vendedor,
          COUNT(*) as total,
          COUNT(DISTINCT i.company_id) as empresas,
          ROUND(COUNT(*)::numeric / p_days, 2) as media_diaria
        FROM interactions i
        JOIN salespeople s ON s.id = i.usuario_responsavel_id
        WHERE i.created_at >= start_date
        GROUP BY s.id, s.name
      ) t
    ),
    'tendencia_semanal', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.semana)
      FROM (
        SELECT 
          date_trunc('week', created_at)::date as semana,
          COUNT(*) as total
        FROM interactions
        WHERE created_at >= start_date
        GROUP BY date_trunc('week', created_at)::date
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_interactions_by_salesperson(p_days integer)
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
  FROM salespeople s
  LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
  GROUP BY s.id, s.name
  ORDER BY total_interacoes DESC;
END;
$function$;

-- get_ltv_analysis()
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
        WHERE cu.ja_comprou = true AND cu.deleted_at IS NULL
        ORDER BY cu.valor_total_compras DESC NULLS LAST
        LIMIT 10
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_monthly_performance_report(p_month date)
CREATE OR REPLACE FUNCTION public.get_monthly_performance_report(p_month date DEFAULT (date_trunc('month'::text, now()))::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  v_start_date date;
  v_end_date date;
BEGIN
  v_start_date := p_month;
  v_end_date := (p_month + interval '1 month')::date;
  
  SELECT jsonb_build_object(
    'mes', to_char(p_month, 'YYYY-MM'),
    'kpis', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at >= v_start_date AND created_at < v_end_date AND deleted_at IS NULL),
      'contatos_novos', (SELECT COUNT(*) FROM contacts WHERE created_at >= v_start_date AND created_at < v_end_date AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= v_start_date AND created_at < v_end_date),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at >= v_start_date AND created_at < v_end_date),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at >= v_start_date AND resolved_at < v_end_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= v_start_date AND i.created_at < v_end_date
        GROUP BY s.id, s.name
      ) t
    ),
    'por_canal', (
      SELECT jsonb_object_agg(COALESCE(canal, 'Não informado'), cnt)
      FROM (
        SELECT canal, COUNT(*) as cnt FROM interactions 
        WHERE created_at >= v_start_date AND created_at < v_end_date
        GROUP BY canal
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_new_customers_report(p_days integer)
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
        FROM salespeople s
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
        LEFT JOIN salespeople s ON s.id = cu.vendedor_id
        WHERE cu.created_at >= start_date AND cu.deleted_at IS NULL
        LIMIT 50
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_pipeline_by_salesperson(p_vendedor_id integer)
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
    FROM salespeople s
    WHERE (p_vendedor_id IS NULL OR s.id = p_vendedor_id)
  ) t;
  
  RETURN COALESCE(result, '[]'::jsonb);
END;
$function$;

-- get_portfolio_balance_suggestion()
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
        FROM salespeople s
        JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        HAVING COUNT(cu.id) > avg_per_seller * 1.5
      ) t
    ),
    'vendedores_subutilizados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.id, s.name, COUNT(cu.id) as total, avg_per_seller - COUNT(cu.id) as capacidade
        FROM salespeople s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        HAVING COUNT(cu.id) < avg_per_seller * 0.5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_portfolio_saturation()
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
        FROM salespeople s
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

-- get_realtime_performance()
CREATE OR REPLACE FUNCTION public.get_realtime_performance()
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
    'ultima_hora', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - interval '1 hour'),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at >= now() - interval '1 hour'),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at >= now() - interval '1 hour')
    ),
    'hoje', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date = CURRENT_DATE),
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date = CURRENT_DATE AND deleted_at IS NULL),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at::date = CURRENT_DATE AND deleted_at IS NULL)
    ),
    'vendedores_ativos_hoje', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.name, COUNT(i.id) as interacoes_hoje
        FROM salespeople s
        JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date = CURRENT_DATE
        GROUP BY s.id, s.name
        ORDER BY COUNT(i.id) DESC
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_recent_activity(p_hours integer)
CREATE OR REPLACE FUNCTION public.get_recent_activity(p_hours integer DEFAULT 24)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'periodo_horas', p_hours,
    'interacoes', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT i.id, i.tipo_interacao, i.canal, c.nome_crm, s.name as vendedor, i.created_at
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        LEFT JOIN salespeople s ON s.id = i.usuario_responsavel_id
        WHERE i.created_at >= now() - (p_hours || ' hours')::interval
        ORDER BY i.created_at DESC
        LIMIT 20
      ) t
    ),
    'empresas_novas', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT id, nome_crm, cidade, uf, created_at
        FROM companies
        WHERE created_at >= now() - (p_hours || ' hours')::interval AND deleted_at IS NULL
        ORDER BY created_at DESC
        LIMIT 10
      ) t
    ),
    'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE resolved_at >= now() - (p_hours || ' hours')::interval)
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_recovery_list(p_days_inactive integer, p_limit integer)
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
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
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

-- get_response_rate_by_salesperson(p_days integer)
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
        FROM salespeople s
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
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_response_time_analysis(p_days integer)
CREATE OR REPLACE FUNCTION public.get_response_time_analysis(p_days integer DEFAULT 30)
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
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.media_horas ASC)
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          COUNT(*) as total_interacoes,
          -- Tempo médio entre interações por empresa
          ROUND(AVG(EXTRACT(EPOCH FROM (i.created_at - LAG(i.created_at) OVER (PARTITION BY i.company_id ORDER BY i.created_at))) / 3600), 2) as media_horas
        FROM interactions i
        JOIN salespeople s ON s.id = i.usuario_responsavel_id
        WHERE i.created_at >= start_date
        GROUP BY s.id, s.name
        HAVING COUNT(*) >= 5
      ) t
    ),
    'distribuicao_horaria', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.hora)
      FROM (
        SELECT 
          EXTRACT(HOUR FROM created_at)::int as hora,
          COUNT(*) as total
        FROM interactions
        WHERE created_at >= start_date
        GROUP BY EXTRACT(HOUR FROM created_at)::int
      ) t
    ),
    'distribuicao_diaria', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dia_semana)
      FROM (
        SELECT 
          EXTRACT(DOW FROM created_at)::int as dia_semana,
          CASE EXTRACT(DOW FROM created_at)::int
            WHEN 0 THEN 'Dom' WHEN 1 THEN 'Seg' WHEN 2 THEN 'Ter'
            WHEN 3 THEN 'Qua' WHEN 4 THEN 'Qui' WHEN 5 THEN 'Sex' WHEN 6 THEN 'Sab'
          END as nome_dia,
          COUNT(*) as total
        FROM interactions
        WHERE created_at >= start_date
        GROUP BY EXTRACT(DOW FROM created_at)::int
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_sales_analysis(p_start_date date, p_end_date date)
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
        FROM salespeople s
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

-- get_sales_leaderboard(p_period text)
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
        FROM salespeople s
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

-- get_salespeople_activity(p_days integer)
CREATE OR REPLACE FUNCTION public.get_salespeople_activity(p_days integer DEFAULT 7)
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
    'vendedores', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as interacoes,
          (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) as empresas_contatadas,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= start_date) as clientes_ativados,
          CASE 
            WHEN (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) > p_days * 5 THEN 'alta'
            WHEN (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= start_date) > p_days * 2 THEN 'media'
            ELSE 'baixa'
          END as nivel_atividade
        FROM salespeople s
        ORDER BY interacoes DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_salespeople_ranking(p_limit integer)
CREATE OR REPLACE FUNCTION public.get_salespeople_ranking(p_limit integer DEFAULT 10)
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
    'total_vendedores', (SELECT COUNT(*) FROM salespeople),
    'ranking', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT 
          s.id as vendedor_id,
          s.name as vendedor_nome,
          COUNT(cu.id) as total_clientes,
          COUNT(cu.id) FILTER (WHERE cu.cliente_ativado = true) as clientes_ativos,
          COALESCE(SUM(cu.valor_total_compras), 0) as total_vendas,
          COALESCE(AVG(cu.ticket_medio), 0) as ticket_medio,
          ROUND(
            (COUNT(*) FILTER (WHERE cu.cliente_ativado = true)::numeric / NULLIF(COUNT(*), 0)) * 100, 2
          ) as taxa_ativacao,
          (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = s.id AND created_at >= now() - interval '30 days') as interacoes_30d
        FROM salespeople s
        LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
        ORDER BY total_vendas DESC NULLS LAST
        LIMIT p_limit
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_salespeople_ranking_v2(p_days integer)
CREATE OR REPLACE FUNCTION public.get_salespeople_ranking_v2(p_days integer DEFAULT 30)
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
    'ranking', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.score DESC)
      FROM (
        SELECT 
          s.id,
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas,
          (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL) as clientes_ativados,
          (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL) as valor_vendas,
          ROUND(
            COUNT(i.id)::numeric * 1 +
            COUNT(DISTINCT i.company_id)::numeric * 2 +
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10 +
            (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = s.id AND ja_comprou = true AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric / 1000, 2
          ) as score
        FROM salespeople s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_team_efficiency()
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
      'total_vendedores', (SELECT COUNT(*) FROM salespeople),
      'vendedores_ativos_mes', (SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= date_trunc('month', now()))
    ),
    'metricas', jsonb_build_object(
      'interacoes_por_vendedor', ROUND(
        (SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= date_trunc('month', now())) /
        NULLIF((SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= date_trunc('month', now())), 0), 2
      ),
      'clientes_por_vendedor', ROUND(
        (SELECT COUNT(*)::numeric FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL) /
        NULLIF((SELECT COUNT(*) FROM salespeople), 0), 2
      ),
      'valor_por_vendedor', ROUND(
        (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL) /
        NULLIF((SELECT COUNT(*) FROM salespeople), 0), 2
      )
    ),
    'top_3_vendedores', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.name, COUNT(i.id) as interacoes
        FROM salespeople s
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

-- get_team_productivity_report(p_days integer)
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
      'total_vendedores', (SELECT COUNT(*) FROM salespeople),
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
        FROM salespeople s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_ticket_analysis()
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
        FROM salespeople s
        JOIN customers cu ON cu.vendedor_id = s.id AND cu.ticket_medio > 0 AND cu.deleted_at IS NULL
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- get_top_customers(p_limit integer, p_vendedor_id integer)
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
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE cu.ja_comprou = true
  AND cu.deleted_at IS NULL
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  ORDER BY cu.valor_total_compras DESC NULLS LAST
  LIMIT p_limit;
END;
$function$;

-- get_upsell_opportunities(p_limit integer)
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
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.ja_comprou = true
  AND cu.cliente_ativado = true
  ORDER BY oportunidade_score DESC
  LIMIT p_limit;
END;
$function$;

-- get_urgent_actions(p_vendedor_id integer, p_limit integer)
CREATE OR REPLACE FUNCTION public.get_urgent_actions(p_vendedor_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 30)
 RETURNS TABLE(company_id uuid, nome_crm text, acao text, prioridade text, dias_sem_interacao integer, vendedor_nome text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id as company_id,
    c.nome_crm,
    CASE
      WHEN (SELECT COUNT(*) FROM contacts WHERE company_id = c.id AND deleted_at IS NULL) = 0 THEN 'Cadastrar contato'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 90 THEN 'Reativar cliente (90+ dias)'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 60 THEN 'Follow-up urgente (60+ dias)'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 30 THEN 'Follow-up (30+ dias)'
      ELSE 'Manter contato'
    END as acao,
    CASE
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 90 THEN 'alta'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 60 THEN 'alta'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)) > 30 THEN 'media'
      ELSE 'baixa'
    END as prioridade,
    COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id))::int, 999) as dias_sem_interacao,
    s.name as vendedor_nome
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.cliente_ativado = true
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  AND COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id)), 999) > 30
  ORDER BY dias_sem_interacao DESC
  LIMIT p_limit;
END;
$function$;

-- list_companies_by_region(p_uf text, p_cidade text, p_limit integer)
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
    c.cidade,
    c.uf,
    c.status::text,
    s.name as vendedor
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_uf IS NULL OR c.uf = p_uf)
  AND (p_cidade IS NULL OR LOWER(c.cidade) = LOWER(p_cidade))
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;

-- list_companies_by_value_range(p_min numeric, p_max numeric, p_limit integer)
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
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.valor_total_compras >= p_min
  AND (p_max IS NULL OR cu.valor_total_compras <= p_max)
  ORDER BY cu.valor_total_compras DESC
  LIMIT p_limit;
END;
$function$;

-- list_interactions_paginated(p_page integer, p_page_size integer, p_company_id uuid, p_vendedor_id integer)
CREATE OR REPLACE FUNCTION public.list_interactions_paginated(p_page integer DEFAULT 1, p_page_size integer DEFAULT 20, p_company_id uuid DEFAULT NULL::uuid, p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  total_count int;
  offset_val int := (p_page - 1) * p_page_size;
BEGIN
  SELECT COUNT(*) INTO total_count
  FROM interactions
  WHERE (p_company_id IS NULL OR company_id = p_company_id)
  AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id);
  
  SELECT jsonb_build_object(
    'data', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, i.tipo_interacao, i.canal, i.resumo_interacao, i.data_followup, i.followup_pendente,
               c.nome_crm as empresa, s.name as vendedor, i.created_at
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        LEFT JOIN salespeople s ON s.id = i.usuario_responsavel_id
        WHERE (p_company_id IS NULL OR i.company_id = p_company_id)
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        ORDER BY i.created_at DESC
        LIMIT p_page_size OFFSET offset_val
      ) t
    ),
    'pagination', jsonb_build_object(
      'page', p_page,
      'page_size', p_page_size,
      'total', total_count,
      'total_pages', CEIL(total_count::numeric / p_page_size)::int
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

-- list_salespeople_with_metrics()
CREATE OR REPLACE FUNCTION public.list_salespeople_with_metrics()
 RETURNS TABLE(id integer, nome text, email text, total_clientes bigint, clientes_ativos bigint, valor_carteira numeric, interacoes_mes bigint)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    s.id,
    s.name,
    s.email,
    COUNT(DISTINCT cu.id) as total_clientes,
    COUNT(DISTINCT cu.id) FILTER (WHERE cu.cliente_ativado = true) as clientes_ativos,
    COALESCE(SUM(cu.valor_total_compras), 0) as valor_carteira,
    (SELECT COUNT(*) FROM interactions i WHERE i.usuario_responsavel_id = s.id AND i.created_at >= date_trunc('month', now())) as interacoes_mes
  FROM salespeople s
  LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
  GROUP BY s.id, s.name, s.email
  ORDER BY valor_carteira DESC NULLS LAST;
END;
$function$;

-- search_companies_advanced(p_query text, p_uf text, p_cidade text, p_status text, p_vendedor_id integer, p_limit integer)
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
    c.cidade,
    c.uf,
    c.status::text,
    s.name as vendedor_nome,
    cu.valor_total_compras as valor_compras
  FROM companies c
  LEFT JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN salespeople s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND (p_query IS NULL OR c.nome_crm ILIKE '%' || p_query || '%' OR c.cnpj LIKE '%' || p_query || '%')
  AND (p_uf IS NULL OR c.uf = p_uf)
  AND (p_cidade IS NULL OR LOWER(c.cidade) = LOWER(p_cidade))
  AND (p_status IS NULL OR c.status::text = p_status)
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  ORDER BY c.nome_crm
  LIMIT p_limit;
END;
$function$;
