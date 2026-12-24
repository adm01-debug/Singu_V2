CREATE OR REPLACE FUNCTION public.carteira_expirar_protecoes()
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_count int;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';
  END IF;

  WITH vencidas AS (
    UPDATE public.carteira_protecoes p
    SET encerrada_em = now(), motivo_fim = 'VENCEU'
    WHERE p.encerrada_em IS NULL AND p.expira_em <= CURRENT_DATE
    RETURNING p.id, p.customer_id, p.company_id, p.vendedor_id, p.expira_em
  ), estado AS (
    INSERT INTO public.customer_rotation_state (customer_id, proxima_rotacao_closer, updated_at)
    SELECT v.customer_id, v.expira_em, now() FROM vencidas v
    ON CONFLICT (customer_id) DO UPDATE
      SET proxima_rotacao_closer = EXCLUDED.proxima_rotacao_closer, updated_at = now()
    RETURNING customer_id
  )
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  SELECT v.customer_id, v.company_id, 'CARTEIRA_PROTECAO_VENCEU', CURRENT_DATE, v.vendedor_id,
         jsonb_build_object('protecao_id', v.id, 'expira_em', v.expira_em,
                            'estado_atualizado', EXISTS (SELECT 1 FROM estado e WHERE e.customer_id = v.customer_id))
  FROM vencidas v;

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$function$
