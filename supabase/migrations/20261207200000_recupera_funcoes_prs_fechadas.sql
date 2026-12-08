-- As 4 funcoes *_periodo/*_mensal/*_semanal/*_padrao vieram das PRs fechadas como
-- SECURITY DEFINER. Elas agregam interactions/deals/companies do banco inteiro sem
-- filtro por auth.uid() e por isso vazariam a receita de todos os usuarios para
-- qualquer authenticated (mesma causa do 20261126220000). Ficam INVOKER, com o
-- search_path que veio no dump original preservado.
-- Recupera funcoes de PRs fechadas sem merge (auditoria byte-a-byte de
-- refs/pull/*, 2026-12-08). 19 migrations cujo conteudo nunca chegou ao repo.
-- Todas as definicoes abaixo foram calibradas contra o schema real de producao
-- (salespeople->users, resolved_at->actioned_at, tipo_interacao->type,
-- canal->channel, resumo_interacao->resumo, followup_pendente->requer_followup,
-- companies.cidade/uf->empresa_cidade()/empresa_uf(), alias de interactions)
-- e validadas com plpgsql_check antes de serem gravadas.
-- Origem: PRs #523, #524, #529, #534, #537, #541, #542, #543, #544, #545, #547.

-- get_pending_callbacks (fonte: /tmp/blocos/get_pending_callbacks.sql)
CREATE OR REPLACE FUNCTION public.get_pending_callbacks(p_user_id uuid DEFAULT NULL::uuid, p_include_overdue boolean DEFAULT true)
 RETURNS TABLE(interaction_id uuid, company_id uuid, company_name text, contact_name text, scheduled_date timestamp with time zone, is_overdue boolean, hours_until numeric, assunto text, channel text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);

  RETURN QUERY
  SELECT
    i.id,
    i.company_id,
    c.nome_fantasia::TEXT,
    ct.full_name,
    i.data_agendada,
    i.data_agendada < NOW(),
    ROUND(EXTRACT(EPOCH FROM (i.data_agendada - NOW())) / 3600, 1),
    i.assunto::TEXT,
    i.channel
  FROM interactions i
  JOIN companies c ON c.id = i.company_id
  LEFT JOIN contacts ct ON ct.id = i.contact_id
  WHERE i.data_agendada IS NOT NULL
    AND i.status IN ('agendado', 'pendente')
    AND (p_user_id IS NULL OR i.user_id = p_user_id)
    AND c.deleted_at IS NULL
    AND (p_include_overdue OR i.data_agendada >= NOW())
  ORDER BY i.data_agendada ASC;
END;
$function$;
-- register_call (fonte: /tmp/blocos/register_call.sql)
CREATE OR REPLACE FUNCTION public.register_call(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'call', 'telefone', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'ligacao',
    'message', 'Ligação registrada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;
-- register_email (fonte: /tmp/blocos/register_email.sql)
CREATE OR REPLACE FUNCTION public.register_email(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'email', 'email', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'email',
    'message', 'Email registrado com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;
-- register_visit (fonte: /tmp/blocos/register_visit.sql)
CREATE OR REPLACE FUNCTION public.register_visit(p_company_id uuid, p_vendedor_id integer, p_resumo text DEFAULT NULL::text, p_data_followup timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'meeting', 'presencial', 'outbound', p_resumo, p_resumo,
    auth.uid(), p_vendedor_id, p_data_followup, p_data_followup IS NOT NULL
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'tipo', 'visita',
    'message', 'Visita registrada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;
-- schedule_visit (fonte: /tmp/blocos/schedule_visit.sql)
CREATE OR REPLACE FUNCTION public.schedule_visit(p_company_id uuid, p_vendedor_id integer, p_data_agendada timestamp with time zone, p_observacao text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  new_id uuid;
  v_texto text;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  v_texto := COALESCE(p_observacao, 'Visita agendada');

  INSERT INTO interactions (
    company_id, type, channel, direction, conteudo, content,
    user_id, usuario_responsavel_id, data_agendada, data_followup, requer_followup
  )
  VALUES (
    p_company_id, 'meeting', 'presencial', 'outbound', v_texto, v_texto,
    auth.uid(), p_vendedor_id, p_data_agendada, p_data_agendada, true
  )
  RETURNING id INTO new_id;

  SELECT jsonb_build_object(
    'success', true,
    'interaction_id', new_id,
    'data_agendada', p_data_agendada,
    'message', 'Visita agendada com sucesso'
  ) INTO result;

  RETURN result;
END;
$function$;
-- compare_salespeople (fonte: /tmp/blocos2/compare_salespeople.sql)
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
        FROM users s
        WHERE s.id = ANY(p_vendedor_ids)
        ORDER BY valor_total DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- compare_salespeople_detailed (fonte: /tmp/blocos2/compare_salespeople_detailed.sql)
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
        FROM users s
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- get_salespeople_activity (fonte: /tmp/blocos2/get_salespeople_activity.sql)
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
        FROM users s
        ORDER BY interacoes DESC
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- get_salespeople_ranking (fonte: /tmp/blocos2/get_salespeople_ranking.sql)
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
    'total_vendedores', (SELECT COUNT(*) FROM users),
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
        FROM users s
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
-- get_salespeople_ranking_v2 (fonte: /tmp/blocos2/get_salespeople_ranking_v2.sql)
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
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at >= now() - (p_days || ' days')::interval
        GROUP BY s.id, s.name
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- list_salespeople_with_metrics (fonte: /tmp/blocos2/list_salespeople_with_metrics.sql)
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
  FROM users s
  LEFT JOIN customers cu ON cu.vendedor_id = s.id AND cu.deleted_at IS NULL
  GROUP BY s.id, s.name, s.email
  ORDER BY valor_carteira DESC NULLS LAST;
END;
$function$;
-- calculate_lead_score_full (fonte: /tmp/blocos3/calculate_lead_score_full.sql)
CREATE OR REPLACE FUNCTION public.calculate_lead_score_full(p_company_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_company companies%ROWTYPE;
  v_engagement_score integer := 0;
  v_fit_score integer := 0;
  v_behavior_score integer := 0;
  v_total_score integer;
  v_factors jsonb := '{}';
  v_interaction_count integer;
  v_last_interaction timestamptz;
  v_deal_count integer;
  v_contact_count integer;
  v_contacts_com_email integer := 0;
  v_contacts_com_telefone integer := 0;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  SELECT * INTO v_company FROM companies WHERE id = p_company_id AND deleted_at IS NULL;

  IF NOT FOUND THEN
    RETURN jsonb_build_object('success', false, 'error', 'Empresa não encontrada');
  END IF;

  -- Dados auxiliares
  SELECT COUNT(*), MAX(data_interacao) INTO v_interaction_count, v_last_interaction
  FROM interactions WHERE company_id = p_company_id;

  SELECT COUNT(*) INTO v_deal_count FROM deals WHERE company_id = p_company_id;
  SELECT COUNT(*) INTO v_contact_count FROM contacts WHERE company_id = p_company_id;

  -- ENGAGEMENT SCORE (0-40)
  -- Baseado em interações recentes
  IF v_interaction_count >= 10 THEN v_engagement_score := v_engagement_score + 15;
  ELSIF v_interaction_count >= 5 THEN v_engagement_score := v_engagement_score + 10;
  ELSIF v_interaction_count >= 1 THEN v_engagement_score := v_engagement_score + 5;
  END IF;
  v_factors := v_factors || jsonb_build_object('interactions', v_interaction_count);

  -- Recência da última interação
  IF v_last_interaction IS NOT NULL THEN
    IF v_last_interaction > NOW() - INTERVAL '7 days' THEN v_engagement_score := v_engagement_score + 15;
    ELSIF v_last_interaction > NOW() - INTERVAL '30 days' THEN v_engagement_score := v_engagement_score + 10;
    ELSIF v_last_interaction > NOW() - INTERVAL '90 days' THEN v_engagement_score := v_engagement_score + 5;
    END IF;
    v_factors := v_factors || jsonb_build_object('days_since_interaction', EXTRACT(DAY FROM NOW() - v_last_interaction)::integer);
  END IF;

  -- Múltiplos canais
  IF (SELECT COUNT(DISTINCT channel) FROM interactions WHERE company_id = p_company_id) >= 3 THEN
    v_engagement_score := v_engagement_score + 10;
  END IF;

  -- FIT SCORE (0-30)
  -- Status
  IF v_company.status = 'ativo' THEN v_fit_score := v_fit_score + 10; END IF;

  -- Tem CNPJ válido
  IF v_company.cnpj IS NOT NULL AND LENGTH(v_company.cnpj) >= 14 THEN
    v_fit_score := v_fit_score + 5;
  END IF;

  -- Tem contatos cadastrados
  IF v_contact_count >= 3 THEN v_fit_score := v_fit_score + 10;
  ELSIF v_contact_count >= 1 THEN v_fit_score := v_fit_score + 5;
  END IF;
  v_factors := v_factors || jsonb_build_object('contacts', v_contact_count);

  -- Dados completos: e-mail e telefone ficam nos contatos da empresa, nao em companies
  SELECT
    COUNT(*) FILTER (WHERE c.email IS NOT NULL AND c.email <> ''),
    COUNT(*) FILTER (WHERE c.phone IS NOT NULL AND c.phone <> '')
  INTO v_contacts_com_email, v_contacts_com_telefone
  FROM contacts c
  WHERE c.company_id = p_company_id AND c.deleted_at IS NULL;

  IF v_contacts_com_email > 0 THEN v_fit_score := v_fit_score + 2; END IF;
  IF v_contacts_com_telefone > 0 THEN v_fit_score := v_fit_score + 3; END IF;

  -- BEHAVIOR SCORE (0-30)
  -- Tem deals
  IF v_deal_count >= 3 THEN v_behavior_score := v_behavior_score + 15;
  ELSIF v_deal_count >= 1 THEN v_behavior_score := v_behavior_score + 10;
  END IF;
  v_factors := v_factors || jsonb_build_object('deals', v_deal_count);

  -- Já é cliente
  IF v_company.is_customer THEN v_behavior_score := v_behavior_score + 10; END IF;

  -- Lead score já atribuído
  IF v_company.lead_score IS NOT NULL AND v_company.lead_score > 0 THEN
    v_behavior_score := v_behavior_score + 5;
  END IF;

  -- Calcular total
  v_total_score := v_engagement_score + v_fit_score + v_behavior_score;

  -- Salvar histórico
  INSERT INTO lead_score_history (company_id, lead_score, engagement_score, fit_score, behavior_score, factors)
  VALUES (p_company_id, v_total_score, v_engagement_score, v_fit_score, v_behavior_score, v_factors)
  ON CONFLICT (company_id, score_date) DO UPDATE SET
    lead_score = v_total_score,
    engagement_score = v_engagement_score,
    fit_score = v_fit_score,
    behavior_score = v_behavior_score,
    factors = v_factors;

  -- Atualizar lead_score na empresa
  UPDATE companies SET lead_score = v_total_score WHERE id = p_company_id;

  RETURN jsonb_build_object(
    'success', true,
    'company_id', p_company_id,
    'total_score', v_total_score,
    'engagement_score', v_engagement_score,
    'fit_score', v_fit_score,
    'behavior_score', v_behavior_score,
    'grade', CASE
      WHEN v_total_score >= 80 THEN 'A'
      WHEN v_total_score >= 60 THEN 'B'
      WHEN v_total_score >= 40 THEN 'C'
      WHEN v_total_score >= 20 THEN 'D'
      ELSE 'F'
    END,
    'factors', v_factors
  );
END;
$function$;

-- get_gamified_leaderboard (fonte: /tmp/blocos3/get_gamified_leaderboard.sql)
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
      SELECT jsonb_agg(row_to_json(x) ORDER BY x.posicao)
      FROM (
        SELECT
          ROW_NUMBER() OVER (ORDER BY t.score DESC) as posicao,
          t.id,
          t.name,
          t.interacoes,
          t.novos_clientes,
          t.score,
          CASE ROW_NUMBER() OVER (ORDER BY t.score DESC)
            WHEN 1 THEN 'MEDALHA-OURO' WHEN 2 THEN 'MEDALHA-PRATA' WHEN 3 THEN 'MEDALHA-BRONZE' ELSE '' END as medalha
        FROM (
          SELECT
            s.id,
            s.name,
            COUNT(i.id) as interacoes,
            (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true
               AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL) as novos_clientes,
            ROUND(COUNT(i.id)::numeric
              + (SELECT COUNT(*) FROM customers WHERE vendedor_id = s.id AND cliente_ativado = true
                   AND updated_at >= now() - (p_days || ' days')::interval AND deleted_at IS NULL)::numeric * 10, 0) as score
          FROM users s
          LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id
            AND i.created_at >= now() - (p_days || ' days')::interval
          GROUP BY s.id, s.name
        ) t
      ) x
    )
  ) INTO result;
  RETURN result;
END;
$function$;

-- get_response_time_analysis (fonte: /tmp/blocos3/get_response_time_analysis.sql)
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
          d.id as vendedor_id,
          d.name as vendedor_nome,
          COUNT(*) as total_interacoes,
          ROUND(AVG(d.intervalo_horas), 2) as media_horas
        FROM (
          SELECT s.id, s.name,
                 EXTRACT(EPOCH FROM (i.created_at - LAG(i.created_at) OVER (PARTITION BY i.company_id ORDER BY i.created_at))) / 3600 AS intervalo_horas
          FROM interactions i
          JOIN users s ON s.id = i.usuario_responsavel_id
          WHERE i.created_at >= start_date
        ) d
        GROUP BY d.id, d.name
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
-- generate_daily_report (fonte: /tmp/blocos3/generate_daily_report.sql)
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
      'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date = p_date)
    ),
    'por_vendedor', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.interacoes DESC)
      FROM (
        SELECT 
          s.name,
          COUNT(i.id) as interacoes,
          COUNT(DISTINCT i.company_id) as empresas_atendidas
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date = p_date
        GROUP BY s.id, s.name
        HAVING COUNT(i.id) > 0
      ) t
    ),
    'por_tipo_interacao', (
      SELECT jsonb_object_agg(COALESCE(type, 'outros'), cnt)
      FROM (SELECT type, COUNT(*) as cnt FROM interactions WHERE created_at::date = p_date GROUP BY type) t
    ),
    'empresas_criadas', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (SELECT c2.id, c2.nome_crm, public.empresa_cidade(c2.id) AS cidade, public.empresa_uf(c2.id) AS uf FROM companies c2 WHERE created_at::date = p_date AND deleted_at IS NULL LIMIT 10) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- get_full_performance_report (fonte: /tmp/blocos3/get_full_performance_report.sql)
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
        FROM users s
        LEFT JOIN interactions i ON i.usuario_responsavel_id = s.id AND i.created_at::date BETWEEN p_start_date AND p_end_date
        GROUP BY s.id, s.name
      ) t
    ),
    'alertas', jsonb_build_object(
      'criados', (SELECT COUNT(*) FROM alerts WHERE created_at::date BETWEEN p_start_date AND p_end_date),
      'resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at::date BETWEEN p_start_date AND p_end_date)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- get_company_notes (fonte: /tmp/blocos3/get_company_notes.sql)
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
    i.resumo as nota,
    s.name as vendedor_nome,
    i.created_at
  FROM interactions i
  LEFT JOIN users s ON s.id = i.usuario_responsavel_id
  WHERE i.company_id = p_company_id
  AND i.type = 'nota'
  ORDER BY i.created_at DESC
  LIMIT p_limit;
END;
$function$;
-- get_recent_activity (fonte: /tmp/blocos3/get_recent_activity.sql)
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
        SELECT i.id, i.type, i.channel, c.nome_crm, s.name as vendedor, i.created_at
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        LEFT JOIN users s ON s.id = i.usuario_responsavel_id
        WHERE i.created_at >= now() - (p_hours || ' hours')::interval
        ORDER BY i.created_at DESC
        LIMIT 20
      ) t
    ),
    'empresas_novas', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.created_at DESC)
      FROM (
        SELECT c2.id, c2.nome_crm, public.empresa_cidade(c2.id) AS cidade, public.empresa_uf(c2.id) AS uf, c2.created_at
        FROM companies c2
        WHERE created_at >= now() - (p_hours || ' hours')::interval AND deleted_at IS NULL
        ORDER BY created_at DESC
        LIMIT 10
      ) t
    ),
    'alertas_resolvidos', (SELECT COUNT(*) FROM alerts WHERE actioned_at >= now() - (p_hours || ' hours')::interval)
  ) INTO result;
  
  RETURN result;
END;
$function$;
-- list_interactions_paginated (fonte: /tmp/blocos3/list_interactions_paginated.sql)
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
        SELECT i.id, i.type, i.channel, i.resumo, i.data_followup, (i.requer_followup AND NOT i.followup_concluido) as followup_pendente,
               c.nome_crm as empresa, s.name as vendedor, i.created_at
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        LEFT JOIN users s ON s.id = i.usuario_responsavel_id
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
-- get_churn_prediction_list (fonte: /tmp/blocos3/get_churn_prediction_list.sql)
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
    COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id))::int, 999) as dias_sem_contato,
    cu.valor_total_compras as valor_historico,
    CASE 
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 90 THEN 'crítico'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 60 THEN 'alto'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 30 THEN 'médio'
      ELSE 'baixo'
    END as risco,
    s.name as vendedor
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL AND cu.ja_comprou = true
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  ORDER BY dias_sem_contato DESC
  LIMIT p_limit;
END;
$function$;
-- get_urgent_actions (fonte: /tmp/blocos3/get_urgent_actions.sql)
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
      WHEN (SELECT COUNT(*) FROM contacts WHERE contacts.company_id = c.id AND deleted_at IS NULL) = 0 THEN 'Cadastrar contato'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 90 THEN 'Reativar cliente (90+ dias)'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 60 THEN 'Follow-up urgente (60+ dias)'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 30 THEN 'Follow-up (30+ dias)'
      ELSE 'Manter contato'
    END as acao,
    CASE
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 90 THEN 'alta'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 60 THEN 'alta'
      WHEN EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)) > 30 THEN 'media'
      ELSE 'baixa'
    END as prioridade,
    COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id))::int, 999) as dias_sem_interacao,
    s.name as vendedor_nome
  FROM companies c
  JOIN customers cu ON cu.company_id = c.id AND cu.deleted_at IS NULL
  LEFT JOIN users s ON s.id = cu.vendedor_id
  WHERE c.deleted_at IS NULL
  AND cu.cliente_ativado = true
  AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
  AND COALESCE(EXTRACT(DAY FROM now() - (SELECT MAX(created_at) FROM interactions i WHERE i.company_id = c.id)), 999) > 30
  ORDER BY dias_sem_interacao DESC
  LIMIT p_limit;
END;
$function$;
-- Bloco 2: nove funcoes que recusavam a chamada com 42702 (column reference is
-- ambiguous) - subconsulta lia coluna sem qualificar e o mesmo nome existia no
-- RETURNS TABLE. Assinatura, RETURNS e regra de negocio nao mudam; so o corpo
-- ganha o prefixo da tabela / alias (origem: PR #547). A assercao da migration
-- original vira NOTICE e as duas que restaram ambiguas foram reescritas aqui:
--   get_at_risk_accounts : last_sent/sentiment::text (sentiment e enum)
--   get_team_ranking     : aliases uid/uname/valor (colidiam com RETURNS TABLE)

-- get_active_conversations (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_active_conversations(p_user_id uuid DEFAULT NULL::uuid, p_hours integer DEFAULT 24)
 RETURNS TABLE(company_id uuid, company_name text, last_message_at timestamp with time zone, last_direction text, messages_today bigint, awaiting_response boolean, contact_phone text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN QUERY
  WITH recent_msgs AS (
    SELECT 
      i.company_id,
      MAX(i.created_at) as last_msg,
      (SELECT direction FROM interactions 
       WHERE interactions.company_id = i.company_id 
       ORDER BY created_at DESC LIMIT 1) as last_dir,
      COUNT(*) FILTER (WHERE i.created_at::DATE = CURRENT_DATE) as today_count
    FROM interactions i
    WHERE i.channel = 'whatsapp'
      AND i.created_at >= NOW() - (p_hours || ' hours')::INTERVAL
      AND (p_user_id IS NULL OR i.user_id = p_user_id)
    GROUP BY i.company_id
  )
  SELECT 
    c.id,
    c.nome_fantasia::TEXT,
    rm.last_msg,
    rm.last_dir,
    rm.today_count,
    (rm.last_dir = 'inbound'),
    (SELECT phone FROM contact_phones cp 
     JOIN contacts ct ON ct.id = cp.contact_id 
     WHERE ct.company_id = c.id LIMIT 1)
  FROM recent_msgs rm
  JOIN companies c ON c.id = rm.company_id
  WHERE c.deleted_at IS NULL
  ORDER BY rm.last_msg DESC;
END;
$function$
;

-- get_at_risk_accounts (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_at_risk_accounts(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 30)
 RETURNS TABLE(company_id uuid, company_name text, risk_score integer, risk_factors text[], last_interaction timestamp with time zone, last_sentiment text, days_inactive integer)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN QUERY
  WITH risk_calc AS (
    SELECT 
      c.id as cid,
      c.nome_fantasia,
      0 
      + CASE WHEN MAX(i.created_at) < NOW() - INTERVAL '30 days' THEN 30 ELSE 0 END
      + CASE WHEN MAX(i.created_at) < NOW() - INTERVAL '60 days' THEN 20 ELSE 0 END
      + CASE WHEN COUNT(CASE WHEN i.sentiment = 'negativo' AND i.created_at > NOW() - INTERVAL '90 days' THEN 1 END) >= 2 THEN 25 ELSE 0 END
      + CASE WHEN COUNT(CASE WHEN i.follow_up_required AND NOT COALESCE(i.followup_concluido, FALSE) THEN 1 END) >= 3 THEN 15 ELSE 0 END
      + CASE WHEN COUNT(CASE WHEN i.prioridade IN ('alta', 'urgente') AND i.status = 'pendente' THEN 1 END) >= 1 THEN 10 ELSE 0 END
      as score,
      MAX(i.created_at) as last_int,
      (SELECT sentiment::text FROM interactions WHERE interactions.company_id = c.id ORDER BY created_at DESC LIMIT 1) as last_sent,
      ARRAY_REMOVE(ARRAY[
        CASE WHEN MAX(i.created_at) < NOW() - INTERVAL '60 days' THEN 'Inativo há 60+ dias' END,
        CASE WHEN COUNT(CASE WHEN i.sentiment = 'negativo' AND i.created_at > NOW() - INTERVAL '90 days' THEN 1 END) >= 2 THEN 'Sentimento negativo recorrente' END,
        CASE WHEN COUNT(CASE WHEN i.follow_up_required AND NOT COALESCE(i.followup_concluido, FALSE) THEN 1 END) >= 3 THEN 'Followups pendentes' END,
        CASE WHEN COUNT(CASE WHEN i.prioridade IN ('alta', 'urgente') AND i.status = 'pendente' THEN 1 END) >= 1 THEN 'Urgências não resolvidas' END
      ], NULL) as factors
    FROM companies c
    LEFT JOIN interactions i ON i.company_id = c.id
    WHERE c.deleted_at IS NULL
      AND c.status = 'ativo'
      AND (p_user_id IS NULL OR c.user_id = p_user_id)
    GROUP BY c.id, c.nome_fantasia
    HAVING 0 
      + CASE WHEN MAX(i.created_at) < NOW() - INTERVAL '30 days' THEN 30 ELSE 0 END
      + CASE WHEN MAX(i.created_at) < NOW() - INTERVAL '60 days' THEN 20 ELSE 0 END
      + CASE WHEN COUNT(CASE WHEN i.sentiment = 'negativo' AND i.created_at > NOW() - INTERVAL '90 days' THEN 1 END) >= 2 THEN 25 ELSE 0 END
      + CASE WHEN COUNT(CASE WHEN i.follow_up_required AND NOT COALESCE(i.followup_concluido, FALSE) THEN 1 END) >= 3 THEN 15 ELSE 0 END
      > 20
  )
  SELECT 
    cid,
    nome_fantasia::TEXT,
    score,
    factors,
    last_int,
    last_sent::text,
    COALESCE((CURRENT_DATE - last_int::DATE), 999)
  FROM risk_calc
  ORDER BY score DESC
  LIMIT p_limit;
END;
$function$
;

-- get_channel_effectiveness (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_channel_effectiveness(p_days integer DEFAULT 90)
 RETURNS TABLE(channel text, total_interactions bigint, avg_response_time_min numeric, positive_sentiment_pct numeric, followup_completion_pct numeric, companies_reached bigint, effectiveness_score numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    i.channel,
    COUNT(*),
    ROUND(AVG(i.response_time)::NUMERIC / 60, 2),
    ROUND(100.0 * COUNT(*) FILTER (WHERE i.sentiment = 'positivo') / NULLIF(COUNT(*), 0), 1),
    ROUND(100.0 * COUNT(*) FILTER (WHERE i.follow_up_required AND i.followup_concluido) / NULLIF(COUNT(*) FILTER (WHERE i.follow_up_required), 0), 1),
    COUNT(DISTINCT i.company_id),
    -- Score composto: 40% volume, 30% sentimento, 30% resolução
    ROUND(
      0.4 * (COUNT(*)::NUMERIC / NULLIF((SELECT MAX(cnt) FROM (SELECT COUNT(*) as cnt FROM interactions WHERE created_at >= NOW() - (p_days || ' days')::INTERVAL GROUP BY interactions.channel) sub), 0) * 100) +
      0.3 * COALESCE(100.0 * COUNT(*) FILTER (WHERE i.sentiment = 'positivo') / NULLIF(COUNT(*), 0), 0) +
      0.3 * COALESCE(100.0 * COUNT(*) FILTER (WHERE i.follow_up_required AND i.followup_concluido) / NULLIF(COUNT(*) FILTER (WHERE i.follow_up_required), 0), 0)
    , 1)
  FROM interactions i
  WHERE i.created_at >= NOW() - (p_days || ' days')::INTERVAL
  GROUP BY i.channel
  ORDER BY COUNT(*) DESC;
END;
$function$
;

-- get_hot_leads_ranked (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_hot_leads_ranked(p_limit integer DEFAULT 20)
 RETURNS TABLE(company_id uuid, company_name text, lead_score integer, engagement_score integer, last_interaction date, recommendation text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    c.id,
    COALESCE(c.nome_fantasia, c.nome_crm)::text,
    COALESCE(c.lead_score, 0),
    COALESCE((SELECT COUNT(*)::int FROM interactions i WHERE i.company_id = c.id AND i.data_interacao >= CURRENT_DATE - 30), 0),
    (SELECT MAX(i.data_interacao)::date FROM interactions i WHERE i.company_id = c.id),
    CASE 
      WHEN c.lead_score >= 80 THEN 'Contato prioritário'
      WHEN c.lead_score >= 60 THEN 'Agendar reunião'
      WHEN c.lead_score >= 40 THEN 'Enviar proposta'
      ELSE 'Nutrir com conteúdo'
    END::text
  FROM companies c
  WHERE c.deleted_at IS NULL
    AND c.status = 'ativo'
    AND c.is_customer = false
    AND COALESCE(c.lead_score, 0) >= 30
  ORDER BY c.lead_score DESC NULLS LAST, 
    (SELECT MAX(data_interacao) FROM interactions WHERE interactions.company_id = c.id) DESC NULLS LAST
  LIMIT p_limit;
END;
$function$
;

-- get_pending_duplicates (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_pending_duplicates(p_entity_type text DEFAULT NULL::text, p_limit integer DEFAULT 50)
 RETURNS TABLE(id uuid, entity_type text, entity_1_id uuid, entity_1_name text, entity_2_id uuid, entity_2_name text, similarity_score numeric, match_fields text[])
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT 
    dc.id,
    dc.entity_type::text,
    dc.entity_1_id,
    CASE dc.entity_type 
      WHEN 'company' THEN (SELECT COALESCE(nome_fantasia, nome_crm) FROM companies WHERE companies.id = dc.entity_1_id)
      WHEN 'contact' THEN (SELECT COALESCE(full_name, first_name) FROM contacts WHERE contacts.id = dc.entity_1_id)
    END::text as entity_1_name,
    dc.entity_2_id,
    CASE dc.entity_type 
      WHEN 'company' THEN (SELECT COALESCE(nome_fantasia, nome_crm) FROM companies WHERE companies.id = dc.entity_2_id)
      WHEN 'contact' THEN (SELECT COALESCE(full_name, first_name) FROM contacts WHERE contacts.id = dc.entity_2_id)
    END::text as entity_2_name,
    dc.similarity_score,
    dc.match_fields
  FROM duplicate_candidates dc
  WHERE dc.status = 'pending'
    AND (p_entity_type IS NULL OR dc.entity_type = p_entity_type)
  ORDER BY dc.similarity_score DESC
  LIMIT p_limit;
END;
$function$
;

-- get_related_companies (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_related_companies(p_company_id uuid)
 RETURNS TABLE(id uuid, nome_crm text, cnpj text, razao_social text, tipo_relacao text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  company_razao text;
  company_root_cnpj text;
BEGIN
  -- Pegar razão social e raiz do CNPJ
  SELECT companies.razao_social, LEFT(REGEXP_REPLACE(companies.cnpj, '[^0-9]', '', 'g'), 8)
  INTO company_razao, company_root_cnpj
  FROM companies WHERE companies.id = p_company_id;
  
  RETURN QUERY
  SELECT 
    c.id,
    c.nome_crm,
    c.cnpj,
    c.razao_social,
    CASE 
      WHEN LEFT(REGEXP_REPLACE(c.cnpj, '[^0-9]', '', 'g'), 8) = company_root_cnpj THEN 'mesmo_grupo_cnpj'
      WHEN c.razao_social = company_razao THEN 'mesma_razao'
      ELSE 'similar'
    END as tipo_relacao
  FROM companies c
  WHERE c.id != p_company_id
  AND c.deleted_at IS NULL
  AND (
    LEFT(REGEXP_REPLACE(c.cnpj, '[^0-9]', '', 'g'), 8) = company_root_cnpj
    OR c.razao_social = company_razao
  )
  ORDER BY c.nome_crm;
END;
$function$
;

-- get_sales_forecasts (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_sales_forecasts(p_user_id uuid DEFAULT NULL::uuid, p_months integer DEFAULT 6)
 RETURNS TABLE(forecast_month date, pipeline_forecast numeric, ai_forecast numeric, actual_value numeric, accuracy numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN QUERY
  WITH months AS (
    SELECT generate_series(
      DATE_TRUNC('month', CURRENT_DATE - (3 || ' month')::interval),
      DATE_TRUNC('month', CURRENT_DATE + (p_months || ' month')::interval),
      '1 month'
    )::date as month
  ),
  actuals AS (
    SELECT DATE_TRUNC('month', closed_at)::date as month, SUM(valor) as total
    FROM deals
    WHERE status = 'ganho'
      AND (p_user_id IS NULL OR user_id = p_user_id)
    GROUP BY DATE_TRUNC('month', closed_at)
  )
  SELECT 
    m.month,
    (SELECT predicted_value FROM sales_forecasts WHERE sales_forecasts.forecast_month = m.month AND forecast_type = 'pipeline' AND (sales_forecasts.user_id = p_user_id OR (p_user_id IS NULL AND sales_forecasts.user_id IS NULL)) LIMIT 1),
    (SELECT predicted_value FROM sales_forecasts WHERE sales_forecasts.forecast_month = m.month AND forecast_type = 'ai' AND user_id IS NULL LIMIT 1),
    a.total,
    CASE 
      WHEN a.total IS NOT NULL AND (SELECT predicted_value FROM sales_forecasts WHERE sales_forecasts.forecast_month = m.month AND forecast_type = 'pipeline' LIMIT 1) IS NOT NULL
      THEN ROUND((1 - ABS(a.total - (SELECT predicted_value FROM sales_forecasts WHERE sales_forecasts.forecast_month = m.month AND forecast_type = 'pipeline' LIMIT 1)) / NULLIF(a.total, 0)) * 100, 1)
      ELSE NULL
    END
  FROM months m
  LEFT JOIN actuals a ON a.month = m.month
  ORDER BY m.month;
END;
$function$
;

-- get_team_ranking (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_team_ranking(p_period_start date DEFAULT (date_trunc('month'::text, (CURRENT_DATE)::timestamp with time zone))::date, p_period_end date DEFAULT CURRENT_DATE, p_metric text DEFAULT 'interactions'::text)
 RETURNS TABLE(rank integer, user_id uuid, user_name text, metric_value bigint, delta_vs_avg numeric)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  WITH metrics AS (
    SELECT 
      p.id as uid,
      p.full_name as uname,
      CASE p_metric
        WHEN 'interactions' THEN (
          SELECT COUNT(*) FROM interactions i 
          WHERE i.user_id = p.id AND i.created_at::date BETWEEN p_period_start AND p_period_end
        )
        WHEN 'companies' THEN (
          SELECT COUNT(*) FROM companies c 
          WHERE c.user_id = p.id AND c.created_at::date BETWEEN p_period_start AND p_period_end
        )
        ELSE (
          SELECT COUNT(*) FROM interactions i 
          WHERE i.user_id = p.id AND i.created_at::date BETWEEN p_period_start AND p_period_end
        )
      END as valor
    FROM profiles p
    WHERE p.id IN (SELECT DISTINCT interactions.user_id FROM interactions WHERE created_at >= NOW() - interval '90 days')
  ),
  avg_metric AS (
    SELECT AVG(m.valor)::numeric as avg_val FROM metrics m WHERE metric_value > 0
  )
  SELECT 
    ROW_NUMBER() OVER (ORDER BY m.valor DESC)::int as rank,
    m.uid,
    m.uname,
    m.valor,
    ROUND((m.valor - a.avg_val) / NULLIF(a.avg_val, 0) * 100, 2) as delta_vs_avg
  FROM metrics m
  CROSS JOIN avg_metric a
  WHERE m.valor > 0
  ORDER BY m.valor DESC;
END;
$function$
;

-- get_whatsapp_stats (estado validado por plpgsql_check em producao)
CREATE OR REPLACE FUNCTION public.get_whatsapp_stats(p_user_id uuid DEFAULT NULL::uuid, p_days integer DEFAULT 30)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN (
    SELECT jsonb_build_object(
      'total_messages', COUNT(*),
      'sent', COUNT(*) FILTER (WHERE direction = 'outbound'),
      'received', COUNT(*) FILTER (WHERE direction = 'inbound'),
      'delivered_rate', ROUND(COUNT(*) FILTER (WHERE wm.status IN ('delivered', 'read'))::numeric / NULLIF(COUNT(*) FILTER (WHERE direction = 'outbound'), 0) * 100, 2),
      'read_rate', ROUND(COUNT(*) FILTER (WHERE wm.status = 'read')::numeric / NULLIF(COUNT(*) FILTER (WHERE direction = 'outbound'), 0) * 100, 2),
      'by_type', jsonb_build_object(
        'text', COUNT(*) FILTER (WHERE message_type = 'text'),
        'image', COUNT(*) FILTER (WHERE message_type = 'image'),
        'audio', COUNT(*) FILTER (WHERE message_type = 'audio'),
        'document', COUNT(*) FILTER (WHERE message_type = 'document')
      ),
      'period_days', p_days
    )
    FROM whatsapp_messages wm
    JOIN companies c ON c.id = wm.company_id
    WHERE wm.created_at >= NOW() - (p_days || ' days')::interval
      AND (p_user_id IS NULL OR c.user_id = p_user_id)
  );
END;
$function$
;

-- ---------------------------------------------------------------------------
-- Grants: as definicoes acima foram restauradas via DROP/CREATE e perderam o
-- EXECUTE herdado dos grantors anteriores. Repoe o contrato (o mesmo dos pares
-- compare_salespeople / get_salespeople_*), senao anon e authenticated param de
-- enxergar as RPCs que o app chama.
-- ---------------------------------------------------------------------------

-- Grants: anon/public revogados e authenticated preservado. As definicoes acima voltam via CREATE OR REPLACE e preservam o EXECUTE
-- existente; num banco novo (replay) as funcoes nascem sem grant, entao o
-- contrato precisa ser declarado aqui com assinatura explicita.


-- Grants: anon/public revogados e authenticated preservado. As definicoes acima voltam via CREATE OR REPLACE e preservam o EXECUTE
-- existente; num banco novo (replay) as funcoes nascem sem grant, entao o
-- contrato precisa ser declarado aqui, com assinatura de tipos (nome de
-- parametro nao e aceito pelo GRANT).
DO $gr$ BEGIN IF to_regprocedure('compare_users(integer[],integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION compare_users(integer[],integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION compare_users(integer[],integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION compare_users(integer[],integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('compare_users_detailed(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION compare_users_detailed(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION compare_users_detailed(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION compare_users_detailed(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('compare_users_performance(integer,integer,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION compare_users_performance(integer,integer,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION compare_users_performance(integer,integer,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION compare_users_performance(integer,integer,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_cep(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cep(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cep(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_cep(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_cidade(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cidade(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cidade(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_cidade(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_cnae(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cnae(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_cnae(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_cnae(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_email(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_email(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_email(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_email(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_endereco_id(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_endereco_id(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_endereco_id(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_endereco_id(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_logradouro(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_logradouro(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_logradouro(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_logradouro(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_telefone(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_telefone(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_telefone(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_telefone(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('empresa_uf(uuid)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION empresa_uf(uuid) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION empresa_uf(uuid) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION empresa_uf(uuid) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_users_activity(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION get_users_activity(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION get_users_activity(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION get_users_activity(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_users_ranking(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION get_users_ranking(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION get_users_ranking(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION get_users_ranking(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('get_users_ranking_v2(integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION get_users_ranking_v2(integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION get_users_ranking_v2(integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION get_users_ranking_v2(integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('list_users_with_metrics()') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION list_users_with_metrics() FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION list_users_with_metrics() FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION list_users_with_metrics() TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('search_companies_unaccent(uuid,text,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION search_companies_unaccent(uuid,text,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION search_companies_unaccent(uuid,text,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION search_companies_unaccent(uuid,text,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('search_contacts_unaccent(uuid,text,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION search_contacts_unaccent(uuid,text,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION search_contacts_unaccent(uuid,text,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION search_contacts_unaccent(uuid,text,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('search_interactions_unaccent(uuid,text,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION search_interactions_unaccent(uuid,text,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION search_interactions_unaccent(uuid,text,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION search_interactions_unaccent(uuid,text,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('search_notes(text,integer)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION search_notes(text,integer) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION search_notes(text,integer) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION search_notes(text,integer) TO authenticated, service_role$q$; END IF; END $gr$;
DO $gr$ BEGIN IF to_regprocedure('search_products_semantic(uuid,text,integer,real)') IS NOT NULL THEN EXECUTE $q$REVOKE ALL ON FUNCTION search_products_semantic(uuid,text,integer,real) FROM public$q$; EXECUTE $q$REVOKE ALL ON FUNCTION search_products_semantic(uuid,text,integer,real) FROM anon$q$; EXECUTE $q$GRANT EXECUTE ON FUNCTION search_products_semantic(uuid,text,integer,real) TO authenticated, service_role$q$; END IF; END $gr$;
-- Overloads que a 20261206142000_resolve_overloads_ambiguos.sql renomeia (nada e
-- apagado) herdam o SECURITY DEFINER da versao original. Estes 4 sao os aliases de
-- analise agregada e, como os pares, agregam interactions/deals/companies do banco
-- inteiro sem filtro por auth.uid(): sob DEFINER vazam a receita de todos os
-- usuarios. Ficam INVOKER, igual aos pares em 20261126220000.
DO $g$ BEGIN IF to_regprocedure('public.get_cohort_analysis_periodo(text)') IS NOT NULL THEN EXECUTE $s$alter function public.get_cohort_analysis_periodo(text) security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_seasonality_analysis_mensal()') IS NOT NULL THEN EXECUTE $s$alter function public.get_seasonality_analysis_mensal() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_trend_analysis_semanal()') IS NOT NULL THEN EXECUTE $s$alter function public.get_trend_analysis_semanal() security invoker$s$; END IF; END $g$;
DO $g$ BEGIN IF to_regprocedure('public.get_yoy_comparison_padrao()') IS NOT NULL THEN EXECUTE $s$alter function public.get_yoy_comparison_padrao() security invoker$s$; END IF; END $g$;

