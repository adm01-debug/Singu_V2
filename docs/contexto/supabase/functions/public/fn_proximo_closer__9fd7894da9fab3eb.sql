CREATE OR REPLACE FUNCTION public.fn_proximo_closer(p_customer_id uuid, p_excluir integer[])
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_state RECORD;
  v_candidato_id integer;
  v_excluir integer[] := COALESCE(p_excluir, '{}');
BEGIN
  SELECT * INTO v_customer FROM public.customers WHERE id = p_customer_id AND deleted_at IS NULL;
  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  SELECT * INTO v_state FROM public.customer_rotation_state WHERE customer_id = p_customer_id;
  IF NOT FOUND THEN
    INSERT INTO public.customer_rotation_state (customer_id)
    VALUES (p_customer_id)
    RETURNING * INTO v_state;
  END IF;

  SELECT u.id INTO v_candidato_id
  FROM public.users u
  WHERE u.participa_rodizio_closer AND u.is_active
    AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
    AND u.id IS DISTINCT FROM v_customer.vendedor_id
    AND NOT (u.id = ANY(COALESCE(v_state.closers_visitados, '{}')))
    AND NOT (u.id = ANY(v_excluir))
    AND (u.capacidade_max IS NULL OR public.fn_carga_atual_closer(u.id) < u.capacidade_max)
  ORDER BY public.fn_carga_atual_closer(u.id) ASC, u.ordem_rodizio ASC NULLS LAST
  LIMIT 1;

  IF v_candidato_id IS NOT NULL THEN
    RETURN v_candidato_id;
  END IF;

  IF cardinality(v_excluir) > 0 THEN
    -- A volta ainda tem closer que não teve o cliente, só que lotado nesta execução: fica para a próxima.
    IF EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.participa_rodizio_closer AND u.is_active
        AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
        AND u.id IS DISTINCT FROM v_customer.vendedor_id
        AND NOT (u.id = ANY(COALESCE(v_state.closers_visitados, '{}')))
        AND (u.capacidade_max IS NULL OR public.fn_carga_atual_closer(u.id) < u.capacidade_max)
    ) THEN
      RETURN NULL;
    END IF;
  END IF;

  -- anel fechou: todos os outros já tiveram o cliente → nova volta, sem pool frio (gira pra sempre)
  SELECT u.id INTO v_candidato_id
  FROM public.users u
  WHERE u.participa_rodizio_closer AND u.is_active
    AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
    AND u.id IS DISTINCT FROM v_customer.vendedor_id
    AND NOT (u.id = ANY(v_excluir))
    AND (u.capacidade_max IS NULL OR public.fn_carga_atual_closer(u.id) < u.capacidade_max)
  ORDER BY public.fn_carga_atual_closer(u.id) ASC, u.ordem_rodizio ASC NULLS LAST
  LIMIT 1;

  -- Nova volta só abre quando há quem receba agora; se todos os candidatos estão lotados nesta execução,
  -- não mexe no estado (a volta abre na próxima). Lista vazia = comportamento de 20261206210100.
  IF v_candidato_id IS NULL AND cardinality(v_excluir) > 0 THEN
    RETURN NULL;
  END IF;

  UPDATE public.customer_rotation_state
  SET ciclo_closer = ciclo_closer + 1, closers_visitados = '{}', pool_frio = false, updated_at = now()
  WHERE customer_id = p_customer_id;

  RETURN v_candidato_id;
END;
$function$
