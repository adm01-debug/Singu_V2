-- Funções que existiam SÓ na produção (criadas fora das migrations) e que o banco montado a partir do
-- repositório precisa: sem a log_activity de 7 argumentos (activity_feed) o gatilho
-- trigger_log_interaction_activity impede gravar qualquer interação num banco novo. Corpo e permissões
-- copiados da produção em 16/12/2026: na produção esta migration não muda nada.
-- (create_notification de 7 argumentos, que também só existia na produção, entra pela PR #875.)
BEGIN;
CREATE OR REPLACE FUNCTION public.log_activity(p_user_id uuid, p_activity_type text, p_entity_type text, p_entity_id uuid, p_entity_name text DEFAULT NULL::text, p_description text DEFAULT NULL::text, p_metadata jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO activity_feed (user_id, activity_type, entity_type, entity_id, entity_name, description, metadata)
  VALUES (p_user_id, p_activity_type, p_entity_type, p_entity_id, p_entity_name, p_description, p_metadata)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.log_activity(uuid, text, text, uuid, text, text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.log_activity(uuid, text, text, uuid, text, text, jsonb) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.log_activity(p_user_id uuid, p_type text, p_title text, p_description text DEFAULT NULL::text, p_entity_type text DEFAULT NULL::text, p_entity_id uuid DEFAULT NULL::uuid, p_metadata jsonb DEFAULT '{}'::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_id UUID;
BEGIN
    INSERT INTO activities (user_id, type, title, description, entity_type, entity_id, metadata)
    VALUES (p_user_id, p_type, p_title, p_description, p_entity_type, p_entity_id, p_metadata)
    RETURNING id INTO v_id;
    
    RETURN v_id;
END;
$function$;
REVOKE ALL ON FUNCTION public.log_activity(uuid, text, text, text, text, uuid, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.log_activity(uuid, text, text, text, text, uuid, jsonb) TO service_role;

CREATE OR REPLACE FUNCTION public.generate_smart_alerts(p_user_id uuid)
 RETURNS TABLE(alert_type text, priority text, message text, entity_id uuid, action_url text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  PERFORM public.assert_self_user_id(p_user_id);
  -- Deals parados
  RETURN QUERY SELECT 'deal_stalled'::text, 'ALTA'::text, 
    'Deal "' || d.titulo || '" parado há ' || EXTRACT(DAY FROM NOW() - d.updated_at)::int || ' dias',
    d.id, '/deals/' || d.id
  FROM deals d WHERE d.user_id = p_user_id AND d.status NOT IN ('ganho', 'perdido') AND d.updated_at < NOW() - interval '7 days';
  
  -- Lembretes atrasados
  RETURN QUERY SELECT 'reminder_overdue', 'ALTA',
    'Lembrete atrasado: ' || r.title, r.id, '/reminders'
  FROM reminders r WHERE r.user_id = p_user_id AND r.is_completed = false AND r.reminder_date < NOW();
  
  -- Meta em risco
  RETURN QUERY SELECT 'goal_at_risk', 'MÉDIA',
    'Meta de ' || g.goal_type || ' em risco (' || ROUND(g.current_value/NULLIF(g.target_value,0)*100) || '%)',
    g.id, '/goals'
  FROM user_goals g WHERE g.user_id = p_user_id AND g.period_end >= CURRENT_DATE 
    AND g.current_value < g.target_value * 0.5 AND g.period_end < CURRENT_DATE + interval '10 days';
  
  -- Clientes sem contato
  RETURN QUERY SELECT 'customer_inactive', 'MÉDIA',
    'Cliente ' || COALESCE(c.nome_fantasia, c.nome_crm) || ' sem contato há 30+ dias',
    c.id, '/companies/' || c.id
  FROM companies c WHERE c.user_id = p_user_id AND c.is_customer = true AND c.deleted_at IS NULL
    AND NOT EXISTS (SELECT 1 FROM interactions i WHERE i.company_id = c.id AND i.data_interacao >= NOW() - interval '30 days')
  LIMIT 5;
END;
$function$;
REVOKE ALL ON FUNCTION public.generate_smart_alerts(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.generate_smart_alerts(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_best_contact_times()
 RETURNS TABLE(hour_range text, interactions bigint)
 LANGUAGE sql
 STABLE
 SET search_path TO 'public'
AS $function$
  SELECT CASE WHEN EXTRACT(HOUR FROM data_interacao) BETWEEN 8 AND 11 THEN '08-12h'
    WHEN EXTRACT(HOUR FROM data_interacao) BETWEEN 12 AND 14 THEN '12-14h'
    WHEN EXTRACT(HOUR FROM data_interacao) BETWEEN 14 AND 18 THEN '14-18h' ELSE 'Outros' END, COUNT(*)
  FROM interactions GROUP BY 1 ORDER BY 2 DESC;
$function$;
REVOKE ALL ON FUNCTION public.get_best_contact_times() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_best_contact_times() TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_daily_agenda(p_user_id uuid, p_date date DEFAULT CURRENT_DATE)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  v_result jsonb;
  v_follow_ups jsonb;
  v_visits jsonb;
  v_reminders jsonb;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  -- Follow-ups do dia
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'company_id', i.company_id,
    'company_name', COALESCE(c.nome_fantasia, c.nome_crm),
    'notes', COALESCE(i.resumo, i.content),
    'type', i.type
  )), '[]'::jsonb) INTO v_follow_ups
  FROM interactions i
  JOIN companies c ON c.id = i.company_id
  WHERE i.follow_up_date = p_date AND i.user_id = p_user_id
    AND COALESCE(i.followup_concluido, false) = false;
  
  -- Visitas do dia
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'visit_id', sv.id,
    'company_id', sv.company_id,
    'company_name', COALESCE(c.nome_fantasia, c.nome_crm),
    'visit_type', sv.visit_type,
    'notes', sv.notes
  )), '[]'::jsonb) INTO v_visits
  FROM scheduled_visits sv
  JOIN companies c ON c.id = sv.company_id
  WHERE sv.visit_date::date = p_date AND sv.user_id = p_user_id AND sv.status = 'pending';
  
  -- Lembretes do dia
  SELECT COALESCE(jsonb_agg(jsonb_build_object(
    'reminder_id', r.id,
    'title', r.title,
    'company_id', r.company_id
  )), '[]'::jsonb) INTO v_reminders
  FROM reminders r
  WHERE r.reminder_date::date = p_date AND r.user_id = p_user_id AND r.is_completed = false;

  v_result := jsonb_build_object(
    'date', p_date,
    'user_id', p_user_id,
    'follow_ups', v_follow_ups,
    'follow_ups_count', jsonb_array_length(v_follow_ups),
    'visits', v_visits,
    'visits_count', jsonb_array_length(v_visits),
    'reminders', v_reminders,
    'reminders_count', jsonb_array_length(v_reminders)
  );
  
  RETURN v_result;
END;
$function$;
REVOKE ALL ON FUNCTION public.get_daily_agenda(uuid, date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_daily_agenda(uuid, date) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.get_instant_kpis(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$ DECLARE result jsonb; user_filter uuid := p_user_id; BEGIN SELECT jsonb_build_object( 'timestamp', now(), 'empresas', jsonb_build_object( 'total', (SELECT COUNT(*) FROM companies WHERE deleted_at IS NULL AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'ativas', (SELECT COUNT(*) FROM companies WHERE status = 'ativo' AND deleted_at IS NULL AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'novas_hoje', (SELECT COUNT(*) FROM companies WHERE created_at::date = CURRENT_DATE AND deleted_at IS NULL AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'novas_semana', (SELECT COUNT(*) FROM companies WHERE created_at >= date_trunc('week', now()) AND deleted_at IS NULL AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)) ), 'clientes', jsonb_build_object( 'total', (SELECT COUNT(*) FROM customers WHERE deleted_at IS NULL), 'ativados', (SELECT COUNT(*) FROM customers WHERE cliente_ativado = true AND deleted_at IS NULL), 'compradores', (SELECT COUNT(*) FROM customers WHERE ja_comprou = true AND deleted_at IS NULL), 'valor_total', (SELECT COALESCE(SUM(valor_total_compras), 0) FROM customers WHERE deleted_at IS NULL) ), 'interacoes', jsonb_build_object( 'hoje', (SELECT COUNT(*) FROM interactions WHERE created_at::date = CURRENT_DATE AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'semana', (SELECT COUNT(*) FROM interactions WHERE created_at >= date_trunc('week', now()) AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'mes', (SELECT COUNT(*) FROM interactions WHERE created_at >= date_trunc('month', now()) AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)) ), 'alertas', jsonb_build_object( 'pendentes', (SELECT COUNT(*) FROM alerts WHERE status = 'pending' AND dismissed = false AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'alta_prioridade', (SELECT COUNT(*) FROM alerts WHERE status = 'pending' AND dismissed = false AND priority = 'high' AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)) ), 'followups', jsonb_build_object( 'pendentes', (SELECT COUNT(*) FROM interactions WHERE requer_followup = true AND followup_concluido = false AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)), 'atrasados', (SELECT COUNT(*) FROM interactions WHERE requer_followup = true AND followup_concluido = false AND data_followup < now() AND (user_filter IS NULL OR user_id IS NULL OR user_id = user_filter)) ) ) INTO result; RETURN result; END; $function$;
REVOKE ALL ON FUNCTION public.get_instant_kpis(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_instant_kpis(uuid) TO authenticated, service_role;

-- enqueue_contact_validation: mesmo corpo nos dois lados, mas na produção é SECURITY DEFINER com
-- search_path public, pg_temp (alterado fora das migrations). Como INVOKER, a fila de validação recusa
-- a linha quando o e-mail principal muda por gatilho de outro usuário (contact_relations_owner_scope).
ALTER FUNCTION public.enqueue_contact_validation() SECURITY DEFINER;
ALTER FUNCTION public.enqueue_contact_validation() SET search_path = public, pg_temp;
REVOKE ALL ON FUNCTION public.enqueue_contact_validation() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.enqueue_contact_validation() TO service_role;

COMMIT;

-- DOWN MIGRATION (Rollback): nada a desfazer na produção (as funções já existiam lá com este corpo).
/*
BEGIN;
-- em banco montado do zero: DROP FUNCTION das assinaturas acima, se necessário.
COMMIT;
*/
