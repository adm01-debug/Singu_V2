-- RECUPERACAO: funcoes de metricas, alertas e interacao que liam coluna inexistente.
--
-- Terceiro lote de recuperacao (depois de 20261207183000/188000/190000). Sao funcoes
-- que ainda compilavam erro em producao por nomes de coluna herdados de um schema
-- antigo. Cada mapeamento abaixo foi decidido pela coluna canonica que EXISTE hoje,
-- medido em information_schema e nas distribuicoes reais:
--
--   alerts.resolved_at        -> alerts.actioned_at      (unica coluna de conclusao;
--                                read_at e leitura, dismissed e descarte; alerts.status
--                                so tem 'pending' hoje, 3 linhas)
--   interactions.tipo_interacao -> interactions.type      (type e channel sao espelhos
--                                1:1: 5000 social/redes_sociais, 3001 commercial/comercial,
--                                1451 whatsapp, 963 email, 45 system, 1 meeting, 1 call)
--   interactions.resumo_interacao -> interactions.resumo
--   interactions.followup_pendente -> (requer_followup AND NOT followup_concluido)
--                                (nao existe coluna de pendencia: a pendencia e derivada)
--   interactions.canal        -> interactions.channel
--   <tabela>.prioridade       -> <tabela>.priority
--   alerts.tipo / alerts.tipo_alerta / alerts.a.tipo -> alerts.type
--   salespeople.nome / salespeople.id -> users.name / users.id (vendedor canonico)
--
-- Assinaturas, grants e SECURITY INVOKER preservados; so o nome da coluna muda.
-- Aplicado por funcao com plpgsql_check e restauracao da definicao original quando
-- o erro seguinte era de outro drift: 39 funcoes ficaram OK neste lote.

CREATE OR REPLACE FUNCTION public.calculate_commission(p_vendedor_id integer, p_start_date date DEFAULT (date_trunc('month'::text, now()))::date, p_end_date date DEFAULT CURRENT_DATE, p_taxa_comissao numeric DEFAULT 5.0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  total_vendas numeric;
  comissao numeric;
BEGIN
  SELECT COALESCE(SUM(valor_total_compras), 0) INTO total_vendas
  FROM customers
  WHERE vendedor_id = p_vendedor_id
  AND ja_comprou = true
  AND updated_at::date BETWEEN p_start_date AND p_end_date
  AND deleted_at IS NULL;
  
  comissao := total_vendas * (p_taxa_comissao / 100);
  
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'vendedor_nome', (SELECT name FROM users WHERE id = p_vendedor_id),
    'periodo', jsonb_build_object('inicio', p_start_date, 'fim', p_end_date),
    'total_vendas', ROUND(total_vendas, 2),
    'taxa_comissao', p_taxa_comissao,
    'comissao_calculada', ROUND(comissao, 2),
    'clientes_periodo', (
      SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND ja_comprou = true AND updated_at::date BETWEEN p_start_date AND p_end_date AND deleted_at IS NULL
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.calculate_commission(p_deal_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_deal RECORD;
  v_rule RECORD;
  v_commission numeric;
  v_commission_id uuid;
BEGIN
  PERFORM public.assert_deal_access(p_deal_id);
  SELECT * INTO v_deal FROM deals WHERE id = p_deal_id;
  SELECT * INTO v_rule FROM commission_rules WHERE is_active = true AND v_deal.valor >= min_deal_value ORDER BY base_percentage DESC LIMIT 1;
  
  IF v_rule IS NULL THEN
    RETURN jsonb_build_object('error', 'Nenhuma regra de comissão aplicável');
  END IF;
  
  v_commission := v_deal.valor * (v_rule.base_percentage / 100);
  
  INSERT INTO commissions (user_id, deal_id, rule_id, deal_value, commission_pct, commission_value)
  VALUES (v_deal.user_id, p_deal_id, v_rule.id, v_deal.valor, v_rule.base_percentage, v_commission)
  RETURNING id INTO v_commission_id;
  
  RETURN jsonb_build_object(
    'commission_id', v_commission_id,
    'deal_value', v_deal.valor,
    'commission_pct', v_rule.base_percentage,
    'commission_value', v_commission
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.consolidate_daily_metrics(p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'date', p_date,
    'companies', jsonb_build_object(
      'created', (SELECT COUNT(*) FROM companies WHERE date_trunc('day', created_at) = p_date AND deleted_at IS NULL),
      'updated', (SELECT COUNT(*) FROM companies WHERE date_trunc('day', updated_at) = p_date AND deleted_at IS NULL)
    ),
    'contacts', jsonb_build_object(
      'created', (SELECT COUNT(*) FROM contacts WHERE date_trunc('day', created_at) = p_date AND deleted_at IS NULL),
      'updated', (SELECT COUNT(*) FROM contacts WHERE date_trunc('day', updated_at) = p_date AND deleted_at IS NULL)
    ),
    'interactions', jsonb_build_object(
      'created', (SELECT COUNT(*) FROM interactions WHERE date_trunc('day', created_at) = p_date),
      'by_type', (
        SELECT jsonb_object_agg(COALESCE(type, 'outros'), cnt)
        FROM (
          SELECT type, COUNT(*) as cnt 
          FROM interactions 
          WHERE date_trunc('day', created_at) = p_date
          GROUP BY type
        ) t
      )
    ),
    'customers', jsonb_build_object(
      'activated', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND date_trunc('day', updated_at) = p_date AND deleted_at IS NULL),
      'new_purchases', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND date_trunc('day', updated_at) = p_date AND deleted_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.crm_health_check()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  issues jsonb := '[]'::jsonb;
BEGIN
  -- Verificar problemas
  IF (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL) = 0 THEN
    issues := issues || jsonb_build_object('tipo', 'warning', 'mensagem', 'Nenhuma empresa cadastrada');
  END IF;
  
  IF (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - interval '7 days') = 0 THEN
    issues := issues || jsonb_build_object('tipo', 'warning', 'mensagem', 'Nenhuma interação nos últimos 7 dias');
  END IF;
  
  IF (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND priority = 'high') > 10 THEN
    issues := issues || jsonb_build_object('tipo', 'alert', 'mensagem', 'Mais de 10 alertas de alta priority pendentes');
  END IF;
  
  IF (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now() - interval '7 days') > 0 THEN
    issues := issues || jsonb_build_object('tipo', 'alert', 'mensagem', 'Existem followups atrasados há mais de 7 dias');
  END IF;
  
  SELECT jsonb_build_object(
    'timestamp', now(),
    'status', CASE WHEN jsonb_array_length(issues) = 0 THEN 'healthy' ELSE 'issues_found' END,
    'metricas', jsonb_build_object(
      'empresas', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
      'contatos', (SELECT COUNT(*) FROM contacts WHERE deleted_at IS NULL),
      'clientes_ativos', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL),
      'interacoes_ultima_semana', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - interval '7 days'),
      'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL),
      'followups_atrasados', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now())
    ),
    'issues', issues,
    'ultima_interacao', (SELECT MAX(created_at) FROM interactions),
    'ultima_empresa', (SELECT MAX(created_at) FROM companies WHERE deleted_at IS NULL)
  ) INTO result;
  
  RETURN result;
END;
$function$;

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
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date = CURRENT_DATE)
    ),
    'destaques', jsonb_build_object(
      'vendedor_mais_ativo', (
        SELECT jsonb_build_object('nome', s.name, 'interacoes', COUNT(i.id))
        FROM users s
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
      'followups_atrasados', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < CURRENT_DATE),
      'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_company_full_report(p_company_id uuid)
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
    'empresa', (
      SELECT row_to_json(c) FROM companies c WHERE c.id = p_company_id
    ),
    'customer', (
      SELECT row_to_json(cu) FROM customers cu WHERE cu.company_id = p_company_id AND cu.deleted_at IS NULL LIMIT 1
    ),
    'contatos', (
      SELECT jsonb_agg(row_to_json(ct))
      FROM contacts ct
      WHERE ct.company_id = p_company_id AND ct.deleted_at IS NULL
    ),
    'metricas', jsonb_build_object(
      'total_interacoes', (SELECT COUNT(*) FROM interactions WHERE company_id = p_company_id),
      'ultima_interacao', (SELECT MAX(created_at) FROM interactions WHERE company_id = p_company_id),
      'dias_sem_contato', EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = p_company_id))::int,
      'total_contatos', (SELECT COUNT(*) FROM contacts WHERE company_id = p_company_id AND deleted_at IS NULL),
      'total_alertas', (SELECT COUNT(*) FROM alerts WHERE company_id = p_company_id)
    ),
    'ultimas_interacoes', (
      SELECT jsonb_agg(row_to_json(i))
      FROM (
        SELECT type, channel, created_at, LEFT(resumo, 100) as resumo
        FROM interactions
        WHERE company_id = p_company_id
        ORDER BY created_at DESC
        LIMIT 5
      ) i
    ),
    'engagement', get_engagement_score(p_company_id)
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_company_stats(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'company_id', p_company_id,
    'empresa', (SELECT row_to_json(c) FROM companies c WHERE c.id = p_company_id),
    'contatos', (SELECT COUNT(*) FROM contacts WHERE company_id = p_company_id AND deleted_at IS NULL),
    'interacoes', jsonb_build_object(
      'total', (SELECT COUNT(*) FROM interactions WHERE company_id = p_company_id),
      'ultimos_30_dias', (SELECT COUNT(*) FROM interactions WHERE company_id = p_company_id AND created_at >= now() - interval '30 days'),
      'ultima', (SELECT MAX(created_at) FROM interactions WHERE company_id = p_company_id)
    ),
    'cliente', (SELECT row_to_json(cu) FROM customers cu WHERE cu.company_id = p_company_id AND cu.deleted_at IS NULL LIMIT 1),
    'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE company_id = p_company_id AND actioned_at IS NULL)
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_customer_summary(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'company', (SELECT row_to_json(c) FROM companies c WHERE c.id = p_company_id),
    'customer', (SELECT row_to_json(cu) FROM customers cu WHERE cu.company_id = p_company_id),
    'contacts_count', (SELECT COUNT(*) FROM contacts WHERE company_id = p_company_id AND deleted_at IS NULL),
    'interactions_count', (SELECT COUNT(*) FROM interactions WHERE company_id = p_company_id),
    'last_interaction', (SELECT MAX(created_at) FROM interactions WHERE company_id = p_company_id),
    'total_alerts', (SELECT COUNT(*) FROM alerts WHERE company_id = p_company_id),
    'pending_alerts', (SELECT COUNT(*) FROM alerts WHERE company_id = p_company_id AND actioned_at IS NULL)
  ) INTO result;
  
  RETURN result;
END;
$function$;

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
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date = p_date),
      'followups_completados', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = false AND updated_at::date = p_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT s.name, COUNT(i.id) as interacoes
        FROM users s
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

CREATE OR REPLACE FUNCTION public.get_daily_productivity(p_user_id uuid, p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE v_result jsonb;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  SELECT jsonb_build_object(
    'date', p_date, 'user_id', p_user_id,
    'interactions', (SELECT COUNT(*) FROM interactions WHERE user_id = p_user_id AND DATE(data_interacao) = p_date),
    'companies_contacted', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE user_id = p_user_id AND DATE(data_interacao) = p_date),
    'deals_created', (SELECT COUNT(*) FROM deals WHERE user_id = p_user_id AND DATE(created_at) = p_date),
    'revenue', (SELECT COALESCE(SUM(valor), 0) FROM deals WHERE user_id = p_user_id AND DATE(closed_at) = p_date AND status = 'ganho')
  ) INTO v_result;
  RETURN v_result;
END;
$function$;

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
        (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - (p_days || ' days')::interval)::numeric /
        NULLIF((SELECT COUNT(*) FROM alerts WHERE created_at >= now() - (p_days || ' days')::interval), 0) * 100, 2
      ),
      'taxa_followup_cumprido', ROUND(
        (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = false AND created_at >= now() - (p_days || ' days')::interval)::numeric /
        NULLIF((SELECT COUNT(*) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval), 0) * 100, 2
      )
    ),
    'vendedores_mais_eficientes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT s.name, COUNT(DISTINCT i.company_id) as empresas, COUNT(i.id) as interacoes,
               ROUND(COUNT(DISTINCT i.company_id)::numeric / NULLIF(COUNT(i.id), 0), 2) as eficiencia
        FROM users s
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

CREATE OR REPLACE FUNCTION public.get_executive_summary()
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
    'visao_geral', jsonb_build_object(
      'total_empresas', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
      'total_clientes', (SELECT COUNT(*) FROM customers WHERE deleted_at IS NULL),
      'clientes_ativos', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL),
      'valor_carteira', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL),
      'ticket_medio', (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL)
    ),
    'ultimos_30_dias', jsonb_build_object(
      'novas_empresas', (SELECT COUNT(*) FROM companies WHERE created_at >= now() - interval '30 days' AND deleted_at IS NULL),
      'novos_clientes', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= now() - interval '30 days' AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - interval '30 days'),
      'valor_vendas', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE ja_comprou = true AND updated_at >= now() - interval '30 days' AND deleted_at IS NULL)
    ),
    'alertas_criticos', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND priority = 'high'),
    'vendedores_ativos', (SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= now() - interval '7 days')
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_interaction_counts_by_type(p_company_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_object_agg(COALESCE(type, 'outros'), cnt)
  INTO result
  FROM (
    SELECT type, COUNT(*) as cnt
    FROM interactions
    WHERE (p_company_id IS NULL OR company_id = p_company_id)
    GROUP BY type
  ) t;
  
  RETURN COALESCE(result, '{}'::jsonb);
END;
$function$;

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
      'com_followup', (SELECT COUNT(*) FROM interactions WHERE created_at >= start_date AND (requer_followup AND NOT followup_concluido) = true)
    ),
    'por_tipo', (
      SELECT jsonb_object_agg(COALESCE(type, 'outros'), total)
      FROM (
        SELECT type, COUNT(*) as total
        FROM interactions WHERE created_at >= start_date
        GROUP BY type
      ) t
    ),
    'por_canal', (
      SELECT jsonb_object_agg(COALESCE(channel, 'outros'), total)
      FROM (
        SELECT channel, COUNT(*) as total
        FROM interactions WHERE created_at >= start_date
        GROUP BY channel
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
        JOIN users s ON s.id = i.usuario_responsavel_id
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

CREATE OR REPLACE FUNCTION public.get_interactions_analysis(p_days integer DEFAULT 30)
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
    'totais', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval),
      'empresas_distintas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval),
      'vendedores_ativos', (SELECT COUNT(DISTINCT usuario_responsavel_id) FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval)
    ),
    'por_tipo', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
      FROM (
        SELECT COALESCE(type, 'Não informado') as tipo, COUNT(*) as total
        FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval
        GROUP BY type
      ) t
    ),
    'por_canal', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.total DESC)
      FROM (
        SELECT COALESCE(channel, 'Não informado') as channel, COUNT(*) as total
        FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval
        GROUP BY channel
      ) t
    ),
    'media_diaria', ROUND(
      (SELECT COUNT(*)::numeric FROM interactions WHERE created_at >= now() - (p_days || ' days')::interval) / p_days, 2
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_interactions_report(p_start_date timestamp with time zone DEFAULT (now() - '30 days'::interval), p_end_date timestamp with time zone DEFAULT now(), p_vendedor_id integer DEFAULT NULL::integer)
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
    'vendedor_id', p_vendedor_id,
    'total_interacoes', (
      SELECT COUNT(*) FROM interactions 
      WHERE created_at BETWEEN p_start_date AND p_end_date
      AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
    ),
    'por_tipo', (
      SELECT jsonb_object_agg(COALESCE(type, 'outros'), cnt)
      FROM (
        SELECT type, COUNT(*) as cnt 
        FROM interactions 
        WHERE created_at BETWEEN p_start_date AND p_end_date
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
        GROUP BY type
      ) t
    ),
    'por_canal', (
      SELECT jsonb_object_agg(COALESCE(channel, 'outros'), cnt)
      FROM (
        SELECT channel, COUNT(*) as cnt 
        FROM interactions 
        WHERE created_at BETWEEN p_start_date AND p_end_date
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
        GROUP BY channel
      ) t
    ),
    'media_por_dia', (
      SELECT ROUND(COUNT(*)::numeric / GREATEST(EXTRACT(days FROM (p_end_date - p_start_date)), 1), 2)
      FROM interactions 
      WHERE created_at BETWEEN p_start_date AND p_end_date
      AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_latest_records(p_table text DEFAULT 'companies'::text, p_limit integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  IF p_table = 'companies' THEN
    SELECT jsonb_agg(row_to_json(t))
    INTO result
    FROM (
      SELECT id, nome_crm, cnpj, status, created_at
      FROM companies WHERE deleted_at IS NULL
      ORDER BY created_at DESC LIMIT p_limit
    ) t;
  ELSIF p_table = 'contacts' THEN
    SELECT jsonb_agg(row_to_json(t))
    INTO result
    FROM (
      SELECT id, full_name, email, created_at
      FROM contacts WHERE deleted_at IS NULL
      ORDER BY created_at DESC LIMIT p_limit
    ) t;
  ELSIF p_table = 'interactions' THEN
    SELECT jsonb_agg(row_to_json(t))
    INTO result
    FROM (
      SELECT id, type, channel, created_at
      FROM interactions
      ORDER BY created_at DESC LIMIT p_limit
    ) t;
  ELSE
    result := '[]'::jsonb;
  END IF;
  
  RETURN COALESCE(result, '[]'::jsonb);
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_lost_opportunities_analysis(p_days integer DEFAULT 90)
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
    'total_leads_abandonados', (
      SELECT COUNT(*) FROM companies c
      LEFT JOIN customers cu ON cu.company_id = c.id
      WHERE c.deleted_at IS NULL 
      AND (cu.ja_comprou IS NULL OR cu.ja_comprou = false)
      AND EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id)
      AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
    ),
    'por_motivo_estimado', jsonb_build_object(
      'sem_followup', (
        SELECT COUNT(*) FROM companies c
        LEFT JOIN customers cu ON cu.company_id = c.id
        WHERE c.deleted_at IS NULL 
        AND (cu.ja_comprou IS NULL OR cu.ja_comprou = false)
        AND EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND (i.requer_followup AND NOT i.followup_concluido) = true)
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
      ),
      'pouca_interacao', (
        SELECT COUNT(*) FROM companies c
        LEFT JOIN customers cu ON cu.company_id = c.id
        WHERE c.deleted_at IS NULL 
        AND (cu.ja_comprou IS NULL OR cu.ja_comprou = false)
        AND (SELECT COUNT(*) FROM interactions i WHERE i.company_id = c.id) < 3
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - (p_days || ' days')::interval)
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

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
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= v_start_date AND actioned_at < v_end_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= v_start_date AND i.created_at < v_end_date
        GROUP BY s.id, s.name
      ) t
    ),
    'por_canal', (
      SELECT jsonb_object_agg(COALESCE(channel, 'Não informado'), cnt)
      FROM (
        SELECT channel, COUNT(*) as cnt FROM interactions 
        WHERE created_at >= v_start_date AND created_at < v_end_date
        GROUP BY channel
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_next_recommended_action(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  dias_sem_contato int;
  tem_followup_pendente boolean;
  tem_alerta_pendente boolean;
  tem_cliente boolean;
  ja_comprou boolean;
BEGIN
  SELECT EXTRACT(DAY FROM now() - MAX(created_at))::int INTO dias_sem_contato FROM interactions WHERE company_id = p_company_id;
  SELECT EXISTS(SELECT 1 FROM interactions WHERE company_id = p_company_id AND (requer_followup AND NOT followup_concluido) = true AND data_followup <= now()) INTO tem_followup_pendente;
  SELECT EXISTS(SELECT 1 FROM alerts WHERE company_id = p_company_id AND actioned_at IS NULL) INTO tem_alerta_pendente;
  SELECT EXISTS(SELECT 1 FROM customers WHERE company_id = p_company_id AND cliente_ativado = true AND deleted_at IS NULL) INTO tem_cliente;
  SELECT COALESCE((SELECT cu.ja_comprou FROM customers cu WHERE cu.company_id = p_company_id AND cu.deleted_at IS NULL LIMIT 1), false) INTO ja_comprou;
  
  SELECT jsonb_build_object(
    'company_id', p_company_id,
    'acao_recomendada', CASE 
      WHEN tem_followup_pendente THEN 'Realizar followup pendente'
      WHEN tem_alerta_pendente THEN 'Resolver alerta pendente'
      WHEN dias_sem_contato IS NULL THEN 'Fazer primeiro contato'
      WHEN dias_sem_contato > 30 AND tem_cliente THEN 'Reativar relacionamento (30+ dias)'
      WHEN dias_sem_contato > 14 THEN 'Fazer contato de acompanhamento'
      WHEN NOT tem_cliente THEN 'Qualificar e ativar como cliente'
      WHEN tem_cliente AND NOT ja_comprou THEN 'Apresentar proposta comercial'
      ELSE 'Manter relacionamento ativo'
    END,
    'prioridade', CASE 
      WHEN tem_followup_pendente OR tem_alerta_pendente THEN 'alta'
      WHEN dias_sem_contato > 30 THEN 'alta'
      WHEN dias_sem_contato > 14 THEN 'media'
      ELSE 'normal'
    END,
    'contexto', jsonb_build_object(
      'dias_sem_contato', dias_sem_contato,
      'tem_followup', tem_followup_pendente,
      'tem_alerta', tem_alerta_pendente,
      'cliente_ativo', tem_cliente,
      'ja_comprou', ja_comprou
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_performance_analysis(p_vendedor_id integer DEFAULT NULL::integer, p_period text DEFAULT 'month'::text)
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
    WHEN 'week' THEN date_trunc('week', now())
    WHEN 'month' THEN date_trunc('month', now())
    WHEN 'quarter' THEN date_trunc('quarter', now())
    WHEN 'year' THEN date_trunc('year', now())
    ELSE date_trunc('month', now())
  END;
  
  IF p_vendedor_id IS NOT NULL THEN
    SELECT jsonb_build_object(
      'periodo', p_period,
      'vendedor_id', p_vendedor_id,
      'vendedor_nome', (SELECT name FROM users WHERE id = p_vendedor_id),
      'metricas', jsonb_build_object(
        'interacoes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= date_filter),
        'empresas_atendidas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= date_filter),
        'clientes_carteira', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL),
        'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND cliente_ativado = true AND updated_at >= date_filter AND deleted_at IS NULL),
        'valor_vendas', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = p_vendedor_id AND ja_comprou = true AND updated_at >= date_filter AND deleted_at IS NULL)
      )
    ) INTO result;
  ELSE
    SELECT jsonb_build_object(
      'periodo', p_period,
      'metricas_globais', jsonb_build_object(
        'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= date_filter),
        'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at >= date_filter AND deleted_at IS NULL),
        'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND updated_at >= date_filter AND deleted_at IS NULL),
        'valor_vendas', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE ja_comprou = true AND updated_at >= date_filter AND deleted_at IS NULL)
      )
    ) INTO result;
  END IF;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_quick_counts()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN jsonb_build_object(
    'timestamp', now(),
    'empresas', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
    'empresas_ativas', (SELECT COUNT(*) FROM companies WHERE status = 'ativo' AND deleted_at IS NULL),
    'contatos', (SELECT COUNT(*) FROM contacts WHERE deleted_at IS NULL),
    'clientes', (SELECT COUNT(*) FROM customers WHERE deleted_at IS NULL),
    'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL),
    'clientes_compradores', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND deleted_at IS NULL),
    'interacoes', (SELECT COUNT(*) FROM interactions),
    'interacoes_hoje', (SELECT COUNT(*) FROM interactions WHERE created_at::date = CURRENT_DATE),
    'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL),
    'followups_pendentes', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true),
    'followups_atrasados', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now()),
    'vendedores', (SELECT COUNT(*) FROM salespeople)
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_realtime_metrics()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN jsonb_build_object(
    'timestamp', now(),
    'agora', jsonb_build_object(
      'empresas', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
      'contatos', (SELECT COUNT(*) FROM contacts WHERE deleted_at IS NULL),
      'clientes', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL)
    ),
    'hoje', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at::date = CURRENT_DATE AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at::date = CURRENT_DATE),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date = CURRENT_DATE)
    ),
    'pendencias', jsonb_build_object(
      'alertas', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL),
      'followups', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup <= now())
    )
  );
END;
$function$;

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
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - interval '1 hour')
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
        FROM users s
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

CREATE OR REPLACE FUNCTION public.get_salesperson_achievements(p_vendedor_id integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  badges jsonb := '[]'::jsonb;
  total_interacoes int;
  total_clientes int;
  total_vendas numeric;
BEGIN
  -- Obter métricas
  SELECT COUNT(*) INTO total_interacoes FROM interactions WHERE usuario_responsavel_id = p_vendedor_id;
  SELECT COUNT(*) INTO total_clientes FROM customers WHERE vendedor_id = p_vendedor_id AND cliente_ativado = true AND deleted_at IS NULL;
  SELECT COALESCE(SUM(valor_total_compras), 0) INTO total_vendas FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL;
  
  -- Atribuir badges
  IF total_interacoes >= 100 THEN badges := badges || jsonb_build_object('badge', 'Comunicador', 'descricao', '100+ interações'); END IF;
  IF total_interacoes >= 500 THEN badges := badges || jsonb_build_object('badge', 'Super Comunicador', 'descricao', '500+ interações'); END IF;
  IF total_clientes >= 10 THEN badges := badges || jsonb_build_object('badge', 'Conquistador', 'descricao', '10+ clientes ativos'); END IF;
  IF total_clientes >= 50 THEN badges := badges || jsonb_build_object('badge', 'Mestre de Carteira', 'descricao', '50+ clientes ativos'); END IF;
  IF total_vendas >= 100000 THEN badges := badges || jsonb_build_object('badge', 'Vendedor de Ouro', 'descricao', 'R$100k+ em vendas'); END IF;
  IF total_vendas >= 500000 THEN badges := badges || jsonb_build_object('badge', 'Vendedor de Platina', 'descricao', 'R$500k+ em vendas'); END IF;
  
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'vendedor_nome', (SELECT name FROM users WHERE id = p_vendedor_id),
    'metricas', jsonb_build_object(
      'total_interacoes', total_interacoes,
      'total_clientes', total_clientes,
      'total_vendas', total_vendas
    ),
    'badges', badges,
    'total_badges', jsonb_array_length(badges)
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_salesperson_agenda(p_vendedor_id integer, p_start_date date DEFAULT CURRENT_DATE, p_end_date date DEFAULT (CURRENT_DATE + '7 days'::interval))
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'periodo', jsonb_build_object('inicio', p_start_date, 'fim', p_end_date),
    'compromissos', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.data_followup)
      FROM (
        SELECT 
          i.id,
          i.data_followup,
          i.type,
          c.nome_crm,
          c.id as company_id,
          i.resumo,
          CASE WHEN i.data_followup < now() THEN true ELSE false END as atrasado
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (i.requer_followup AND NOT i.followup_concluido) = true
        AND i.data_followup::date BETWEEN p_start_date AND p_end_date
      ) t
    ),
    'total_compromissos', (
      SELECT COUNT(*) FROM interactions 
      WHERE usuario_responsavel_id = p_vendedor_id 
      AND (requer_followup AND NOT followup_concluido) = true 
      AND data_followup::date BETWEEN p_start_date AND p_end_date
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_salesperson_history(p_vendedor_id integer, p_months integer DEFAULT 6)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'vendedor_nome', (SELECT name FROM users WHERE id = p_vendedor_id),
    'periodo_meses', p_months,
    'evolucao_mensal', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.mes)
      FROM (
        SELECT 
          date_trunc('month', i.created_at)::date as mes,
          COUNT(*) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas
        FROM interactions i
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND i.created_at >= now() - (p_months || ' months')::interval
        GROUP BY date_trunc('month', i.created_at)::date
      ) t
    ),
    'totais', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= now() - (p_months || ' months')::interval),
      'empresas_atendidas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= now() - (p_months || ' months')::interval),
      'clientes_carteira', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL),
      'clientes_ativados', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND cliente_ativado = true AND deleted_at IS NULL),
      'valor_vendas', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_salesperson_mobile_summary(p_vendedor_id integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'vendedor_id', p_vendedor_id,
    'hoje', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at::date = CURRENT_DATE),
      'empresas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at::date = CURRENT_DATE)
    ),
    'pendencias', jsonb_build_object(
      'followups', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND (requer_followup AND NOT followup_concluido) = true),
      'atrasados', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND (requer_followup AND NOT followup_concluido) = true AND data_followup < now())
    ),
    'carteira', jsonb_build_object(
      'clientes', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL),
      'valor', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_sla_monitoring()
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
    'followup_sla', jsonb_build_object(
      'dentro_prazo', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup >= now()),
      'atrasados_1_dia', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now() AND data_followup >= now() - interval '1 day'),
      'atrasados_3_dias', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now() - interval '1 day' AND data_followup >= now() - interval '3 days'),
      'atrasados_mais_3_dias', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now() - interval '3 days')
    ),
    'alerta_sla', jsonb_build_object(
      'pendentes_hoje', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND created_at::date = CURRENT_DATE),
      'pendentes_ontem', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND created_at::date = CURRENT_DATE - 1),
      'pendentes_mais_antigos', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND created_at < now() - interval '2 days')
    ),
    'tempo_medio_resolucao_alertas_horas', (
      SELECT ROUND(EXTRACT(EPOCH FROM AVG(actioned_at - created_at)) / 3600, 2)
      FROM alerts WHERE actioned_at IS NOT NULL AND actioned_at >= now() - interval '30 days'
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_smart_suggestions(p_vendedor_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 10)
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
    'sugestoes', jsonb_build_object(
      'clientes_vip_inativos', (
        SELECT jsonb_agg(row_to_json(t))
        FROM (
          SELECT c.id, c.nome_crm, cu.valor_total_compras,
                 EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions WHERE company_id = c.id))::int as dias_sem_contato
          FROM companies c
          JOIN customers cu ON cu.company_id = c.id
          WHERE cu.valor_total_compras >= 50000 AND cu.deleted_at IS NULL
          AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
          AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - interval '30 days')
          ORDER BY cu.valor_total_compras DESC
          LIMIT 5
        ) t
      ),
      'leads_quentes', (
        SELECT jsonb_agg(row_to_json(t))
        FROM (
          SELECT c.id, c.nome_crm, COUNT(i.id) as interacoes_recentes
          FROM companies c
          JOIN interactions i ON i.company_id = c.id AND i.created_at >= now() - interval '7 days'
          LEFT JOIN customers cu ON cu.company_id = c.id
          WHERE c.deleted_at IS NULL
          AND (cu.ja_comprou IS NULL OR cu.ja_comprou = false)
          AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
          GROUP BY c.id, c.nome_crm
          HAVING COUNT(i.id) >= 3
          ORDER BY COUNT(i.id) DESC
          LIMIT 5
        ) t
      ),
      'followups_urgentes', (
        SELECT jsonb_agg(row_to_json(t))
        FROM (
          SELECT c.id as company_id, c.nome_crm, i.data_followup, i.resumo
          FROM interactions i
          JOIN companies c ON c.id = i.company_id
          WHERE (i.requer_followup AND NOT i.followup_concluido) = true
          AND i.data_followup < now()
          AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
          ORDER BY i.data_followup
          LIMIT 5
        ) t
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_system_activity_summary(p_hours integer DEFAULT 24)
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
    'timestamp', now(),
    'atividades', jsonb_build_object(
      'interacoes_criadas', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - (p_hours || ' hours')::interval),
      'empresas_criadas', (SELECT COUNT(*) FROM companies WHERE created_at >= now() - (p_hours || ' hours')::interval AND deleted_at IS NULL),
      'contatos_criados', (SELECT COUNT(*) FROM contacts WHERE created_at >= now() - (p_hours || ' hours')::interval AND deleted_at IS NULL),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at >= now() - (p_hours || ' hours')::interval),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - (p_hours || ' hours')::interval)
    ),
    'usuarios_ativos', (
      SELECT jsonb_agg(DISTINCT usuario_responsavel_id)
      FROM interactions
      WHERE created_at >= now() - (p_hours || ' hours')::interval
      AND usuario_responsavel_id IS NOT NULL
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_system_snapshot()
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
    'database', jsonb_build_object(
      'empresas', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL),
      'contatos', (SELECT COUNT(*) FROM contacts WHERE deleted_at IS NULL),
      'clientes', (SELECT COUNT(*) FROM customers WHERE deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions),
      'alertas', (SELECT COUNT(*) FROM alerts),
      'vendedores', (SELECT COUNT(*) FROM salespeople)
    ),
    'atividade_24h', jsonb_build_object(
      'empresas_novas', (SELECT COUNT(*) FROM companies WHERE created_at >= now() - interval '24 hours' AND deleted_at IS NULL),
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE created_at >= now() - interval '24 hours'),
      'alertas_criados', (SELECT COUNT(*) FROM alerts WHERE created_at >= now() - interval '24 hours'),
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - interval '24 hours')
    ),
    'saude', jsonb_build_object(
      'alertas_pendentes', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL),
      'followups_atrasados', (SELECT COUNT(*) FROM interactions WHERE (requer_followup AND NOT followup_concluido) = true AND data_followup < now()),
      'empresas_sem_contato_30d', (
        SELECT COUNT(*) FROM companies c
        WHERE c.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.created_at >= now() - interval '30 days')
      )
    ),
    'financeiro', jsonb_build_object(
      'valor_total_carteira', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL),
      'ticket_medio', (SELECT ROUND(AVG(ticket_medio), 2) FROM customers WHERE ticket_medio > 0 AND deleted_at IS NULL)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_weekly_agenda(p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  week_start date := date_trunc('week', now())::date;
  week_end date := (date_trunc('week', now()) + interval '6 days')::date;
BEGIN
  SELECT jsonb_build_object(
    'semana', jsonb_build_object('inicio', week_start, 'fim', week_end),
    'vendedor_id', p_vendedor_id,
    'por_dia', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dia)
      FROM (
        SELECT 
          i.data_followup::date as dia,
          to_char(i.data_followup, 'Day') as dia_semana,
          COUNT(*) as total_followups,
          jsonb_agg(jsonb_build_object(
            'empresa', c.nome_crm,
            'tipo', i.type,
            'hora', to_char(i.data_followup, 'HH24:MI')
          ) ORDER BY i.data_followup) as followups
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE (i.requer_followup AND NOT i.followup_concluido) = true
        AND i.data_followup::date BETWEEN week_start AND week_end
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        GROUP BY i.data_followup::date, to_char(i.data_followup, 'Day')
      ) t
    ),
    'resumo', jsonb_build_object(
      'total_followups', (
        SELECT COUNT(*) FROM interactions
        WHERE (requer_followup AND NOT followup_concluido) = true
        AND data_followup::date BETWEEN week_start AND week_end
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'atrasados', (
        SELECT COUNT(*) FROM interactions
        WHERE (requer_followup AND NOT followup_concluido) = true
        AND data_followup < now()
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_weekly_plan(p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'semana', date_trunc('week', now()),
    'vendedor_id', p_vendedor_id,
    'resumo', jsonb_build_object(
      'followups_semana', (
        SELECT COUNT(*) FROM interactions i
        WHERE (i.requer_followup AND NOT i.followup_concluido) = true
        AND i.data_followup >= date_trunc('week', now())
        AND i.data_followup < date_trunc('week', now()) + interval '7 days'
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
      ),
      'alertas_pendentes', (
        SELECT COUNT(*) FROM alerts a
        LEFT JOIN customers cu ON cu.company_id = a.company_id
        WHERE a.actioned_at IS NULL
        AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
      ),
      'clientes_sem_contato_30d', (
        SELECT COUNT(*) FROM customers cu
        WHERE (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
        AND cu.deleted_at IS NULL
        AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '30 days')
      )
    ),
    'por_dia', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.dia)
      FROM (
        SELECT 
          i.data_followup::date as dia,
          to_char(i.data_followup, 'Day') as dia_nome,
          COUNT(*) as followups
        FROM interactions i
        WHERE (i.requer_followup AND NOT i.followup_concluido) = true
        AND i.data_followup >= date_trunc('week', now())
        AND i.data_followup < date_trunc('week', now()) + interval '7 days'
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        GROUP BY i.data_followup::date, to_char(i.data_followup, 'Day')
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.reschedule_followup(p_interaction_id uuid, p_new_date timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  affected int;
BEGIN
  PERFORM public.assert_interaction_access(p_interaction_id);
  UPDATE interactions SET data_followup = p_new_date WHERE id = p_interaction_id AND (requer_followup AND NOT followup_concluido) = true;
  GET DIAGNOSTICS affected = ROW_COUNT;
  
  IF affected = 0 THEN
    SELECT jsonb_build_object('success', false, 'message', 'Followup não encontrado') INTO result;
  ELSE
    SELECT jsonb_build_object('success', true, 'interaction_id', p_interaction_id, 'nova_data', p_new_date) INTO result;
  END IF;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.resolve_alert(p_alert_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  affected int;
BEGIN
  PERFORM public.assert_alert_access(p_alert_id);
  UPDATE alerts SET actioned_at = now() WHERE id = p_alert_id AND actioned_at IS NULL;
  GET DIAGNOSTICS affected = ROW_COUNT;
  
  IF affected = 0 THEN
    SELECT jsonb_build_object(
      'success', false,
      'message', 'Alerta não encontrado ou já resolvido'
    ) INTO result;
  ELSE
    SELECT jsonb_build_object(
      'success', true,
      'alert_id', p_alert_id,
      'actioned_at', now(),
      'message', 'Alerta resolvido com sucesso'
    ) INTO result;
  END IF;
  
  RETURN result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.resolve_alerts_batch(p_alert_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  result jsonb;
  affected int;
BEGIN
  IF auth.uid() IS NOT NULL AND EXISTS (
    SELECT 1 FROM alerts
    WHERE id = ANY(p_alert_ids) AND user_id IS DISTINCT FROM auth.uid()
  ) THEN
    RAISE EXCEPTION 'Unauthorized: one or more alerts do not belong to you'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  UPDATE alerts SET actioned_at = now()
  WHERE id = ANY(p_alert_ids) AND actioned_at IS NULL;
  GET DIAGNOSTICS affected = ROW_COUNT;

  SELECT jsonb_build_object(
    'success', true,
    'total_enviados', array_length(p_alert_ids, 1),
    'total_resolvidos', affected,
    'actioned_at', now()
  ) INTO result;

  RETURN result;
END;
$function$;

DROP FUNCTION IF EXISTS public.search_notes(text, integer) CASCADE;
CREATE OR REPLACE FUNCTION public.search_notes(p_query text, p_limit integer DEFAULT 50)
 RETURNS TABLE(interaction_id uuid, company_id uuid, nome_crm text, nota text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    i.id as interaction_id,
    i.company_id,
    c.nome_crm,
    i.resumo as nota,
    i.created_at
  FROM interactions i
  JOIN companies c ON c.id = i.company_id
  WHERE i.type = 'nota'
  AND i.resumo ILIKE '%' || p_query || '%'
  ORDER BY i.created_at DESC
  LIMIT p_limit;
END;
$function$;

CREATE OR REPLACE FUNCTION public.widget_alerts()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN jsonb_build_object(
    'pendentes', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL),
    'alta_prioridade', (SELECT COUNT(*) FROM alerts WHERE actioned_at IS NULL AND priority = 'high'),
    'resolvidos_hoje', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date = CURRENT_DATE),
    'criados_hoje', (SELECT COUNT(*) FROM alerts WHERE created_at::date = CURRENT_DATE)
  );
END;
$function$;
