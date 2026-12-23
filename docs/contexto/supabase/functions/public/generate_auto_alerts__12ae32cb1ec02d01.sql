CREATE OR REPLACE FUNCTION public.generate_auto_alerts()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  alerts_created int := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  -- Alerta: Clientes VIP sem interação há 60+ dias
  -- alerts.user_id é obrigatório: o alerta vai para o vendedor da carteira (customers.vendedor_id ->
  -- profiles.bitrix_user_id). Cliente sem vendedor com login não gera alerta (fica com o gestor pela carteira).
  INSERT INTO alerts (user_id, company_id, contact_id, type, priority, title, message)
  SELECT DISTINCT ON (cu.company_id) p.id, cu.company_id, NULL, 'churn_risk', 'high',
    'Cliente VIP sem interação',
    'Cliente VIP sem interação há mais de 60 dias. Valor total: R$ ' || COALESCE(cu.valor_total_compras, 0)::text
  FROM customers cu
  JOIN profiles p ON p.bitrix_user_id = cu.vendedor_id AND p.is_active IS TRUE
  WHERE cu.ja_comprou = true
  AND cu.cliente_ativado = true
  AND cu.valor_total_compras > 5000
  AND cu.deleted_at IS NULL
  AND cu.company_id IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days'
  )
  AND NOT EXISTS (
    SELECT 1 FROM alerts a WHERE a.company_id = cu.company_id AND a.type = 'churn_risk' AND a.created_at >= now() - interval '7 days'
  )
  ORDER BY cu.company_id, p.created_at;

  GET DIAGNOSTICS alerts_created = ROW_COUNT;
  
  SELECT jsonb_build_object(
    'timestamp', now(),
    'alerts_created', alerts_created,
    'message', 'Alertas automáticos gerados com sucesso'
  ) INTO result;
  
  RETURN result;
END;
$function$
