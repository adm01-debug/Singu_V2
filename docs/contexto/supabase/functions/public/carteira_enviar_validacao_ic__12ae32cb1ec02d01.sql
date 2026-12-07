CREATE OR REPLACE FUNCTION public.carteira_enviar_validacao_ic()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_meses int;
  v_prazo_dias int;
  v_abertas int;
  v_atrasadas int;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_EMPRESA_NOVA'), '')::int, 6),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRAZO_VALIDACAO_IC_DIAS'), '')::int, 7)
    INTO v_meses, v_prazo_dias
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_MESES_EMPRESA_NOVA', 'RODIZIO_PRAZO_VALIDACAO_IC_DIAS');

  WITH novas AS (
    INSERT INTO public.validacoes_ic (customer_id, company_id, vendedor_id, prazo)
    SELECT c.id, c.company_id, c.vendedor_id, CURRENT_DATE + v_prazo_dias
    FROM public.customers c
    JOIN public.companies co ON co.id = c.company_id
    WHERE c.origem_cadastro = 'CADASTRO_VENDEDOR'
      AND c.deleted_at IS NULL AND co.deleted_at IS NULL
      AND co.ic_reprovada_em IS NULL
      AND (c.cadastro_vendedor_em + make_interval(months => v_meses))::date <= CURRENT_DATE
      AND NOT EXISTS (SELECT 1 FROM public.customer_purchases cp WHERE cp.customer_id = c.id)
      AND NOT EXISTS (SELECT 1 FROM public.validacoes_ic v
                      WHERE v.customer_id = c.id AND v.status <> 'CANCELADA')
    RETURNING id, customer_id, company_id, vendedor_id, prazo
  )
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  SELECT n.customer_id, n.company_id, 'IC_VALIDACAO_ABERTA', CURRENT_DATE, n.vendedor_id,
         jsonb_build_object('validacao_id', n.id, 'prazo', n.prazo)
  FROM novas n;
  GET DIAGNOSTICS v_abertas = ROW_COUNT;

  -- prazo vencido sem decisão: a empresa continua com o vendedor; só registra o atraso
  WITH atrasadas AS (
    UPDATE public.validacoes_ic v
    SET atraso_registrado_em = now()
    WHERE v.status = 'PENDENTE' AND v.prazo < CURRENT_DATE AND v.atraso_registrado_em IS NULL
    RETURNING v.id, v.customer_id, v.company_id, v.vendedor_id, v.prazo
  )
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  SELECT a.customer_id, a.company_id, 'IC_VALIDACAO_ATRASADA', CURRENT_DATE, a.vendedor_id,
         jsonb_build_object('validacao_id', a.id, 'prazo', a.prazo)
  FROM atrasadas a;
  GET DIAGNOSTICS v_atrasadas = ROW_COUNT;

  RETURN jsonb_build_object('status', 'success', 'validacoes_abertas', v_abertas, 'atrasos_registrados', v_atrasadas);
END;
$function$
