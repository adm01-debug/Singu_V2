CREATE OR REPLACE FUNCTION public.rodizio_closer_executar(p_modo text, p_limit integer DEFAULT 250, p_executado_por_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_exec_id uuid;
  v_customer RECORD;
  v_total_elegiveis int := 0;
  v_total_rotacionados int := 0;
  v_distribuicao jsonb := '[]'::jsonb;
  v_erros jsonb := '[]'::jsonb;
  v_res jsonb;
  v_max_por_closer int;
  v_trava text;
  v_sugerido_id integer;
  v_recebeu integer;
  v_por_closer jsonb := '{}'::jsonb;
  v_lotados integer[] := '{}';
  v_adiados jsonb := '[]'::jsonb;
BEGIN
  IF p_modo NOT IN ('DRY_RUN', 'REAL') THEN
    RETURN jsonb_build_object('status', 'error', 'message', 'modo deve ser DRY_RUN ou REAL');
  END IF;

  IF p_modo = 'REAL' THEN
    v_trava := public.fn_rodizio_trava_motivo(false);
    IF v_trava IS NOT NULL THEN
      INSERT INTO public.rodizio_execucoes
        (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros, executado_por_id)
      VALUES ('CLOSER', 'TRAVADO', jsonb_build_object('origem', 'manual', 'motivo', v_trava, 'limit', p_limit),
        0, 0, now(), jsonb_build_array(jsonb_build_object('motivo', v_trava)), p_executado_por_id);
      RETURN jsonb_build_object('status', 'error', 'code', v_trava,
        'message', 'Rodízio travado: nenhuma compra registrada no Singu (customer_purchases vazia)');
    END IF;
  END IF;

  PERFORM pg_advisory_xact_lock(hashtext('rodizio_closer_executar'));

  SELECT COALESCE(NULLIF(valor,'')::int, 250) INTO v_max_por_closer
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_MAX_POR_CLOSER_POR_ONDA';
  v_max_por_closer := COALESCE(v_max_por_closer, 250);
  IF v_max_por_closer <= 0 THEN
    SELECT COALESCE(array_agg(u.id), '{}') INTO v_lotados FROM public.users u WHERE u.participa_rodizio_closer;
  END IF;

  IF p_modo = 'REAL' THEN
    INSERT INTO public.rodizio_execucoes (tipo, modo, parametros, executado_por_id)
    VALUES ('CLOSER', 'REAL', jsonb_build_object('limit', p_limit, 'teto_por_closer', v_max_por_closer),
      p_executado_por_id)
    RETURNING id INTO v_exec_id;
  END IF;

  FOR v_customer IN
    SELECT c.id, c.vendedor_id
    FROM public.customers c
    JOIN public.customer_rotation_state s ON s.customer_id = c.id
    WHERE c.deleted_at IS NULL
      AND s.segmento IN ('NAO_ATIVADO', 'INATIVO')
      AND s.pool_frio = false
      AND s.proxima_rotacao_closer IS NOT NULL
      AND s.proxima_rotacao_closer <= CURRENT_DATE
      AND NOT public.fn_rodizio_cliente_retido(c.id)
    ORDER BY s.proxima_rotacao_closer ASC
    LIMIT p_limit
  LOOP
    v_total_elegiveis := v_total_elegiveis + 1;
    v_sugerido_id := NULL;

    IF p_modo = 'DRY_RUN' THEN
      v_sugerido_id := public.fn_proximo_closer(v_customer.id, v_lotados);
      IF v_sugerido_id IS NULL AND public.fn_rodizio_sem_vaga_teto(v_customer.vendedor_id, v_lotados) THEN
        v_adiados := v_adiados || to_jsonb(v_customer.id);
        CONTINUE;
      END IF;
      v_distribuicao := v_distribuicao || jsonb_build_object(
        'customer_id', v_customer.id, 'anterior_id', v_customer.vendedor_id,
        'sugerido_id', v_sugerido_id);
    ELSE
      BEGIN
        v_res := public.rodizio_closer_rotacionar_cliente(v_customer.id, v_exec_id, 'RODIZIO', v_lotados);
        IF v_res->>'status' = 'success' THEN
          v_total_rotacionados := v_total_rotacionados + 1;
          v_distribuicao := v_distribuicao || v_res;
          v_sugerido_id := (v_res->>'novo_id')::integer;
        ELSIF v_res->>'status' = 'skip' AND public.fn_rodizio_sem_vaga_teto(v_customer.vendedor_id, v_lotados) THEN
          v_adiados := v_adiados || to_jsonb(v_customer.id);
        END IF;
      EXCEPTION WHEN OTHERS THEN
        v_erros := v_erros || jsonb_build_object('customer_id', v_customer.id, 'erro', SQLERRM);
      END;
    END IF;

    IF v_sugerido_id IS NOT NULL THEN
      v_recebeu := COALESCE((v_por_closer->>v_sugerido_id::text)::integer, 0) + 1;
      v_por_closer := jsonb_set(v_por_closer, ARRAY[v_sugerido_id::text], to_jsonb(v_recebeu));
      IF v_recebeu >= v_max_por_closer AND NOT (v_sugerido_id = ANY(v_lotados)) THEN
        v_lotados := array_append(v_lotados, v_sugerido_id);
      END IF;
    END IF;
  END LOOP;

  IF p_modo = 'REAL' THEN
    UPDATE public.rodizio_execucoes
    SET finalizado_em = now(), total_elegiveis = v_total_elegiveis, total_rotacionados = v_total_rotacionados,
        distribuicao = v_distribuicao, erros = v_erros,
        parametros = COALESCE(parametros, '{}'::jsonb) || jsonb_build_object(
          'por_closer', v_por_closer, 'adiados_teto', jsonb_array_length(v_adiados))
    WHERE id = v_exec_id;
  END IF;

  RETURN jsonb_build_object('status', 'success', 'modo', p_modo, 'execucao_id', v_exec_id,
    'total_elegiveis', v_total_elegiveis, 'total_rotacionados', v_total_rotacionados,
    'distribuicao', v_distribuicao, 'erros', v_erros,
    'teto_por_closer', v_max_por_closer, 'por_closer', v_por_closer,
    'adiados_teto', jsonb_array_length(v_adiados), 'adiados', v_adiados);
END;
$function$
