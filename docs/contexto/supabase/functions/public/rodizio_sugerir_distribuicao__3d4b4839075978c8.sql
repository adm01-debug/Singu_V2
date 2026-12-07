CREATE OR REPLACE FUNCTION public.rodizio_sugerir_distribuicao(p_onda integer, p_filtros jsonb DEFAULT '{}'::jsonb, p_criado_por_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_count int := 0;
  v_sugerido_id integer;
  v_max_por_closer int;
  v_recebeu integer;
  v_por_closer jsonb;
  v_lotados integer[];
  v_adiados int := 0;
BEGIN
  SELECT COALESCE(NULLIF(valor,'')::int, 250) INTO v_max_por_closer
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
  v_max_por_closer := COALESCE(v_max_por_closer, 250);

  -- O que a onda já tem (rascunho, aprovado ou aplicado) conta no teto.
  SELECT COALESCE(jsonb_object_agg(t.closer_destino_id::text, t.n), '{}'::jsonb),
         COALESCE(array_agg(t.closer_destino_id) FILTER (WHERE t.n >= v_max_por_closer), '{}')
    INTO v_por_closer, v_lotados
  FROM (
    SELECT st.closer_destino_id, count(*)::int AS n
    FROM public.rodizio_distribuicao_staging st
    WHERE st.onda = p_onda AND st.closer_destino_id IS NOT NULL AND st.status <> 'REJEITADO'
    GROUP BY st.closer_destino_id
  ) t;
  IF v_max_por_closer <= 0 THEN
    SELECT COALESCE(array_agg(u.id), '{}') INTO v_lotados FROM public.users u WHERE u.participa_rodizio_closer;
  END IF;

  FOR v_customer IN
    SELECT c.id, c.vendedor_id
    FROM public.customers c
    LEFT JOIN public.customer_rotation_state crs ON crs.customer_id = c.id
    WHERE c.deleted_at IS NULL
      AND (NOT (p_filtros ? 'vendedor_id') OR c.vendedor_id = (p_filtros->>'vendedor_id')::integer)
      AND (NOT (p_filtros ? 'uf') OR (SELECT ca.estado
        FROM public.company_addresses ca WHERE ca.company_id = c.company_id
        ORDER BY ca.is_primary DESC NULLS LAST, ca.created_at DESC LIMIT 1
      ) = p_filtros->>'uf')
      AND (NOT (p_filtros ? 'ramo_atividade') OR c.ramo_atividade = p_filtros->>'ramo_atividade')
      AND (NOT (p_filtros ? 'grupo_clientes') OR c.grupo_clientes = p_filtros->>'grupo_clientes')
      AND (NOT (p_filtros ? 'valor_min') OR c.valor_total_compras >= (p_filtros->>'valor_min')::numeric)
      AND (NOT (p_filtros ? 'valor_max') OR c.valor_total_compras <= (p_filtros->>'valor_max')::numeric)
      AND (NOT (p_filtros ? 'segmento') OR COALESCE(crs.segmento, 'NAO_ATIVADO') = p_filtros->>'segmento')
      AND NOT EXISTS (
        SELECT 1 FROM public.rodizio_distribuicao_staging st
        WHERE st.onda = p_onda AND st.customer_id = c.id
      )
      AND NOT public.fn_rodizio_cliente_retido(c.id)
    LIMIT COALESCE((p_filtros->>'limit')::integer, 5000)
  LOOP
    v_sugerido_id := public.fn_proximo_closer(v_customer.id, v_lotados);
    IF v_sugerido_id IS NULL AND public.fn_rodizio_sem_vaga_teto(v_customer.vendedor_id, v_lotados) THEN
      v_adiados := v_adiados + 1;  -- sem vaga nesta onda: fica fora do rascunho, com o dono atual
      CONTINUE;
    END IF;
    INSERT INTO public.rodizio_distribuicao_staging
      (onda, customer_id, closer_destino_id, origem, status, criado_por_id)
    VALUES
      (p_onda, v_customer.id, v_sugerido_id, 'SUGESTAO_MOTOR', 'RASCUNHO', p_criado_por_id)
    ON CONFLICT (onda, customer_id) DO NOTHING;
    v_count := v_count + 1;
    IF v_sugerido_id IS NOT NULL THEN
      v_recebeu := COALESCE((v_por_closer->>v_sugerido_id::text)::integer, 0) + 1;
      v_por_closer := jsonb_set(v_por_closer, ARRAY[v_sugerido_id::text], to_jsonb(v_recebeu));
      IF v_recebeu >= v_max_por_closer AND NOT (v_sugerido_id = ANY(v_lotados)) THEN
        v_lotados := array_append(v_lotados, v_sugerido_id);
      END IF;
    END IF;
  END LOOP;
  RETURN jsonb_build_object('status', 'success', 'onda', p_onda, 'clientes_sugeridos', v_count,
    'teto_por_closer', v_max_por_closer, 'por_closer', v_por_closer, 'adiados_teto', v_adiados);
END;
$function$
