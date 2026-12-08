-- Agenda, dashboard e alertas: 5 funcoes que estavam quebradas em producao.
--
-- Origem: PR #534 (fechada sem merge) reescreveu 12 funcoes que liam colunas
-- inexistentes em public.interactions (`tipo_interacao`, `canal`,
-- `resumo_interacao`, `followup_pendente`) e corrigiu 5 delas. As outras 7 ja
-- tinham sido corrigidas por migrations anteriores. Sobraram 5 funcoes ainda
-- quebradas, terminadas aqui:
--
--   generate_smart_alerts()            -> colunas de alerts (type/title/message/
--                                         description/priority/actioned_at),
--                                         alerts.user_id NOT NULL com FK para
--                                         profiles, alerts.message NOT NULL e
--                                         alerts_type_check (vocabulario canonico:
--                                         inactivity_warning / follow_up_due /
--                                         relationship_risk), ROW_COUNT lido sem
--                                         GET DIAGNOSTICS.
--   get_daily_agenda(integer,date)     -> ORDER BY t.data_followup exigia alias no
--                                         COALESCE da subconsulta.
--   get_pending_notifications(integer) -> i.resumo_interacao (coluna inexistente).
--   get_urgent_next_actions(i,i)       -> i.resumo_interacao.
--   get_salesperson_dashboard(integer) -> followup_pendente e ORDEM por
--                                         t.data_followup sem alias.
--
-- Mapeamento de colunas de interactions (medido na base, 10.461 linhas):
--   tipo_interacao -> type | canal -> channel | resumo_interacao -> COALESCE(resumo, assunto)
--   followup_pendente -> (COALESCE(follow_up_required, requer_followup, false)
--                         AND NOT COALESCE(followup_concluido, false))
--   data_followup -> COALESCE(data_followup, follow_up_date)
--
-- Idempotencia: CREATE OR REPLACE com o corpo final. Em banco novo (replay) as
-- funcoes passam a existir com o mesmo contrato.
--
CREATE OR REPLACE FUNCTION public.generate_smart_alerts()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  alerts_created int := 0;
  v_n int := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  -- Alerta: Clientes VIP inativos (60+ dias)
  INSERT INTO alerts (user_id, company_id, type, title, message, description, priority)
  SELECT 
    c_dono.user_id,
    cu.company_id,
    'inactivity_warning',
    'Cliente VIP inativo há mais de 60 dias',
    'Cliente com valor > R$10.000 sem interação recente',
    'Cliente com valor > R$10.000 sem interação recente',
    'high'
  FROM customers cu
  LEFT JOIN companies c_dono ON c_dono.id = cu.company_id
  WHERE c_dono.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM profiles pr1 WHERE pr1.id = c_dono.user_id)
  AND cu.valor_total_compras >= 10000
  AND cu.cliente_ativado = true
  AND cu.deleted_at IS NULL
  AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days')
  AND NOT EXISTS (SELECT 1 FROM alerts a WHERE a.company_id = cu.company_id AND a.type = 'inactivity_warning' AND a.actioned_at IS NULL);
  
  GET DIAGNOSTICS alerts_created = ROW_COUNT;
  
  -- Alerta: Followups atrasados
  INSERT INTO alerts (user_id, company_id, type, title, message, description, priority)
  SELECT 
    COALESCE(c_i.user_id, i.user_id),
    i.company_id,
    'follow_up_due',
    'Followup atrasado há mais de 7 dias',
    'Interação com followup pendente atrasado',
    'Interação com followup pendente atrasado',
    'medium'
  FROM interactions i
  LEFT JOIN companies c_i ON c_i.id = i.company_id
  WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
  AND COALESCE(c_i.user_id, i.user_id) IS NOT NULL
  AND EXISTS (SELECT 1 FROM profiles pr2 WHERE pr2.id = COALESCE(c_i.user_id, i.user_id))
  AND COALESCE(i.data_followup, i.follow_up_date) < now() - interval '7 days'
  AND NOT EXISTS (SELECT 1 FROM alerts a WHERE a.company_id = i.company_id AND a.type = 'follow_up_due' AND a.actioned_at IS NULL);
  
  GET DIAGNOSTICS v_n = ROW_COUNT;
  alerts_created := alerts_created + v_n;
  
  -- Alerta: Clientes sem contato cadastrado
  INSERT INTO alerts (user_id, company_id, type, title, message, description, priority)
  SELECT 
    c.user_id,
    c.id,
    'relationship_risk',
    'Empresa sem contato cadastrado',
    'Cadastrar pelo menos um contato para esta empresa',
    'Cadastrar pelo menos um contato para esta empresa',
    'low'
  FROM companies c
  WHERE c.deleted_at IS NULL
  AND c.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM profiles pr3 WHERE pr3.id = c.user_id)
  AND NOT EXISTS (SELECT 1 FROM contacts ct WHERE ct.company_id = c.id AND ct.deleted_at IS NULL)
  AND NOT EXISTS (SELECT 1 FROM alerts a WHERE a.company_id = c.id AND a.type = 'relationship_risk' AND a.actioned_at IS NULL)
  LIMIT 50; -- Limita para não criar muitos de uma vez
  
  GET DIAGNOSTICS v_n = ROW_COUNT;
  alerts_created := alerts_created + v_n;
  
  SELECT jsonb_build_object(
    'success', true,
    'alertas_criados', alerts_created,
    'timestamp', now()
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_salesperson_dashboard(p_vendedor_id integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'vendedor', (SELECT row_to_json(s) FROM (SELECT id, name, email FROM users WHERE id = p_vendedor_id) s),
    'hoje', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at::date = CURRENT_DATE),
      'empresas_atendidas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at::date = CURRENT_DATE),
      'followups_pendentes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND (COALESCE(follow_up_required, requer_followup, false) AND NOT COALESCE(followup_concluido, false)) = true AND COALESCE(data_followup, follow_up_date)::date = CURRENT_DATE)
    ),
    'semana', jsonb_build_object(
      'interacoes', (SELECT COUNT(*) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= date_trunc('week', now())),
      'empresas_atendidas', (SELECT COUNT(DISTINCT company_id) FROM interactions WHERE usuario_responsavel_id = p_vendedor_id AND created_at >= date_trunc('week', now()))
    ),
    'carteira', jsonb_build_object(
      'total_clientes', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL),
      'clientes_ativos', (SELECT COUNT(*) FROM customers WHERE vendedor_id = p_vendedor_id AND cliente_ativado = true AND deleted_at IS NULL),
      'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE vendedor_id = p_vendedor_id AND deleted_at IS NULL)
    ),
    'alertas_pendentes', (SELECT COUNT(*) FROM alerts a JOIN customers cu ON cu.company_id = a.company_id WHERE cu.vendedor_id = p_vendedor_id AND COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed')),
    'proximos_followups', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.data_followup)
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date) AS data_followup, i.type
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date) >= now()
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT 5
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_urgent_next_actions(p_vendedor_id integer DEFAULT NULL::integer, p_limit integer DEFAULT 10)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
BEGIN
  SELECT jsonb_build_object(
    'followups_atrasados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date), COALESCE(i.resumo, i.assunto),
               EXTRACT(DAY FROM now() - COALESCE(i.data_followup, i.follow_up_date))::int as dias_atraso
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true AND COALESCE(i.data_followup, i.follow_up_date) < now()
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT p_limit
      ) t
    ),
    'alertas_urgentes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT a.id, a.type, a.message, c.nome_crm
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        LEFT JOIN customers cu ON cu.company_id = a.company_id
        WHERE COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed') AND a.priority = 'high'
        AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
        LIMIT p_limit
      ) t
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_pending_notifications(p_vendedor_id integer)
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
    'timestamp', now(),
    'followups_hoje', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.resumo, i.assunto), COALESCE(i.data_followup, i.follow_up_date)
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date)::date = CURRENT_DATE
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT 10
      ) t
    ),
    'followups_atrasados', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date), EXTRACT(DAY FROM now() - COALESCE(i.data_followup, i.follow_up_date))::int as dias_atraso
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE i.usuario_responsavel_id = p_vendedor_id
        AND (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date) < CURRENT_DATE
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
        LIMIT 10
      ) t
    ),
    'alertas_urgentes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT a.id, a.type, a.message, c.nome_crm
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        JOIN customers cu ON cu.company_id = a.company_id
        WHERE cu.vendedor_id = p_vendedor_id
        AND COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed')
        AND a.priority = 'high'
        LIMIT 5
      ) t
    ),
    'clientes_sem_contato_30d', (
      SELECT COUNT(*)
      FROM customers cu
      JOIN companies c ON c.id = cu.company_id
      WHERE cu.vendedor_id = p_vendedor_id
      AND cu.cliente_ativado = true
      AND cu.deleted_at IS NULL
      AND NOT EXISTS (
        SELECT 1 FROM interactions i 
        WHERE i.company_id = cu.company_id 
        AND i.created_at >= now() - interval '30 days'
      )
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.get_daily_agenda(p_vendedor_id integer DEFAULT NULL::integer, p_date date DEFAULT CURRENT_DATE)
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
    'vendedor_id', p_vendedor_id,
    'followups_agendados', (
      SELECT jsonb_agg(row_to_json(t) ORDER BY t.data_followup)
      FROM (
        SELECT i.id, c.nome_crm, COALESCE(i.data_followup, i.follow_up_date) AS data_followup, COALESCE(i.resumo, i.assunto) AS resumo, i.channel
        FROM interactions i
        JOIN companies c ON c.id = i.company_id
        WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true
        AND COALESCE(i.data_followup, i.follow_up_date)::date = p_date
        AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
        ORDER BY COALESCE(i.data_followup, i.follow_up_date)
      ) t
    ),
    'alertas_urgentes', (
      SELECT jsonb_agg(row_to_json(t))
      FROM (
        SELECT a.id, a.type, a.message, c.nome_crm
        FROM alerts a
        JOIN companies c ON c.id = a.company_id
        LEFT JOIN customers cu ON cu.company_id = a.company_id
        WHERE COALESCE(a.status, 'pending') NOT IN ('actioned', 'dismissed') AND a.priority = 'high'
        AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
        LIMIT 5
      ) t
    ),
    'followups_atrasados', (
      SELECT COUNT(*) FROM interactions i
      LEFT JOIN customers cu ON cu.company_id = i.company_id
      WHERE (COALESCE(i.follow_up_required, i.requer_followup, false) AND NOT COALESCE(i.followup_concluido, false)) = true AND COALESCE(i.data_followup, i.follow_up_date) < p_date
      AND (p_vendedor_id IS NULL OR i.usuario_responsavel_id = p_vendedor_id)
    )
  ) INTO result;
  
  RETURN result;
END;
$function$
;
