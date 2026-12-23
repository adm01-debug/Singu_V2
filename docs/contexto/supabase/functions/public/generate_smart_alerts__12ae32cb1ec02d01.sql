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
