-- Rodízio: teto REAL de clientes novos por closer por execução/onda (dono, 06/12/2026; regras.md, seção 6).
--
-- Antes: rodizio_closer_executar lia RODIZIO_MAX_POR_CLOSER_POR_ONDA (100 desde 20261206210200) e não usava
-- o valor; rodizio_sugerir_distribuicao nem lia. Um closer podia receber todos os clientes de uma execução.
-- Agora:
--   * fn_proximo_closer(uuid, integer[]) escolhe o próximo closer pulando os da lista (os que já bateram o
--     teto nesta execução). Pular por teto NÃO fecha o anel nem soma ciclo: se o único candidato da volta
--     está lotado, devolve NULL sem mexer em customer_rotation_state. fn_proximo_closer(uuid) continua igual
--     (chama a nova com lista vazia).
--   * rodizio_closer_rotacionar_cliente(uuid, uuid, text, integer[]) idem; a de 3 parâmetros chama a nova.
--   * rodizio_closer_executar (cron e botão; REAL e DRY_RUN) conta quantos clientes cada closer recebeu na
--     execução; ao chegar em N (chave RODIZIO_MAX_POR_CLOSER_POR_ONDA) o closer sai da escolha e o cliente vai
--     ao próximo elegível. Sem vaga em ninguém: o cliente fica com o dono atual e com a data de rotação
--     vencida, e entra na próxima execução. Resultado e rodizio_execucoes.parametros registram teto_por_closer,
--     por_closer e adiados_teto.
--   * rodizio_sugerir_distribuicao aplica o mesmo teto na onda (conta também o que a onda já tem em
--     rascunho/aprovado/aplicado); cliente sem vaga não entra no rascunho e é contado em adiados_teto.
-- Trava (SEM_COMPRAS / RODIZIO_LIBERADO), clientes retidos (proteção / validação IC) e "gira pra sempre"
-- ficam exatamente como em 20261206210000, 20261206210100 e 20261206210300.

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
$function$;

CREATE OR REPLACE FUNCTION public.fn_proximo_closer(p_customer_id uuid)
RETURNS integer
LANGUAGE sql
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT public.fn_proximo_closer(p_customer_id, '{}'::integer[]);
$function$;

REVOKE ALL ON FUNCTION public.fn_proximo_closer(uuid, integer[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_proximo_closer(uuid, integer[]) TO authenticated, service_role;

-- Rotação transacional (corpo de 20260924181919), escolhendo o closer fora da lista p_excluir.
CREATE OR REPLACE FUNCTION public.rodizio_closer_rotacionar_cliente(
  p_customer_id uuid,
  p_execucao_id uuid,
  p_motivo_entrada text,
  p_excluir integer[]
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_novo_closer_id integer;
  v_novo_closer_nome text;
  v_anterior_id integer;
  v_state RECORD;
  v_dias_ciclo int;
BEGIN
  SELECT COALESCE(NULLIF(valor,'')::int, 180) INTO v_dias_ciclo
    FROM public.config_regras_negocio WHERE chave = 'RODIZIO_DIAS_CICLO_CLOSER';

  SELECT * INTO v_customer FROM public.customers WHERE id = p_customer_id AND deleted_at IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'message', 'Cliente não encontrado');
  END IF;

  v_anterior_id := v_customer.vendedor_id;
  v_novo_closer_id := public.fn_proximo_closer(p_customer_id, p_excluir);

  IF v_novo_closer_id IS NULL THEN
    SELECT * INTO v_state FROM public.customer_rotation_state WHERE customer_id = p_customer_id;
    RETURN jsonb_build_object('status', 'skip',
      'message', CASE WHEN v_state.pool_frio THEN 'Cliente foi para pool frio' ELSE 'Nenhum closer elegível' END,
      'customer_id', p_customer_id);
  END IF;

  SELECT name INTO v_novo_closer_nome FROM public.users WHERE id = v_novo_closer_id;

  -- 1. fecha customer_ownership_history aberta
  UPDATE public.customer_ownership_history
  SET data_fim = CURRENT_DATE, motivo_saida = 'EXPIROU_CICLO', execucao_id = p_execucao_id
  WHERE customer_id = p_customer_id AND data_fim IS NULL;

  -- 2. abre nova linha
  SELECT * INTO v_state FROM public.customer_rotation_state WHERE customer_id = p_customer_id;

  INSERT INTO public.customer_ownership_history
    (customer_id, company_id, vendedor_id, vendedor_nome, data_inicio, motivo_entrada, ciclo, execucao_id)
  VALUES
    (p_customer_id, v_customer.company_id, v_novo_closer_id, v_novo_closer_nome, CURRENT_DATE,
     p_motivo_entrada, v_state.ciclo_closer, p_execucao_id);

  -- 3. atualiza customers
  UPDATE public.customers
  SET vendedor_id = v_novo_closer_id, vendedor_nome = v_novo_closer_nome, data_entrada_carteira = CURRENT_DATE,
      updated_at = now()
  WHERE id = p_customer_id;

  -- 4. atualiza rotation_state
  UPDATE public.customer_rotation_state
  SET closers_visitados = array_append(COALESCE(closers_visitados, '{}'), v_anterior_id),
      proxima_rotacao_closer = CURRENT_DATE + v_dias_ciclo,
      updated_at = now()
  WHERE customer_id = p_customer_id;

  -- 5. evento
  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (p_customer_id, v_customer.company_id, 'RODIZIO_CLOSER', CURRENT_DATE, v_novo_closer_id,
    jsonb_build_object('anterior_id', v_anterior_id, 'novo_id', v_novo_closer_id, 'ciclo', v_state.ciclo_closer, 'execucao_id', p_execucao_id));

  RETURN jsonb_build_object('status', 'success', 'customer_id', p_customer_id,
    'anterior_id', v_anterior_id, 'novo_id', v_novo_closer_id, 'novo_nome', v_novo_closer_nome);
END;
$function$;

CREATE OR REPLACE FUNCTION public.rodizio_closer_rotacionar_cliente(
  p_customer_id uuid,
  p_execucao_id uuid DEFAULT NULL,
  p_motivo_entrada text DEFAULT 'RODIZIO'
)
RETURNS jsonb
LANGUAGE sql
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT public.rodizio_closer_rotacionar_cliente(p_customer_id, p_execucao_id, p_motivo_entrada, '{}'::integer[]);
$function$;

REVOKE ALL ON FUNCTION public.rodizio_closer_rotacionar_cliente(uuid, uuid, text, integer[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rodizio_closer_rotacionar_cliente(uuid, uuid, text, integer[]) TO authenticated, service_role;

-- Teto por closer: o cliente ficou sem closer porque um elegível já estava lotado nesta execução/onda?
CREATE OR REPLACE FUNCTION public.fn_rodizio_sem_vaga_teto(p_vendedor_atual integer, p_lotados integer[])
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT cardinality(COALESCE(p_lotados, '{}')) > 0 AND EXISTS (
    SELECT 1 FROM public.users u
    WHERE u.id = ANY(p_lotados)
      AND u.participa_rodizio_closer AND u.is_active
      AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
      AND u.id IS DISTINCT FROM p_vendedor_atual
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_rodizio_sem_vaga_teto(integer, integer[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_rodizio_sem_vaga_teto(integer, integer[]) TO authenticated, service_role;

-- Executor: igual a 20261206210300, mais o teto por closer na execução.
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
$function$;

-- Sugestão de onda: igual a 20261206210300, mais o teto por closer na onda.
CREATE OR REPLACE FUNCTION public.rodizio_sugerir_distribuicao(
  p_onda integer, p_filtros jsonb DEFAULT '{}'::jsonb, p_criado_por_id integer DEFAULT NULL::integer
)
RETURNS jsonb
LANGUAGE plpgsql SECURITY INVOKER
SET search_path = public, pg_catalog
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
$function$;

REVOKE EXECUTE ON FUNCTION public.rodizio_sugerir_distribuicao(integer, jsonb, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rodizio_sugerir_distribuicao(integer, jsonb, integer) TO authenticated, service_role;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- -- recriar fn_proximo_closer(uuid) com o corpo de 20261206210100_rodizio_gira_para_sempre.sql,
-- -- rodizio_closer_rotacionar_cliente(uuid,uuid,text) com o de 20260924181919_rodizio_bloco2_motor.sql e
-- -- rodizio_closer_executar / rodizio_sugerir_distribuicao com os de 20261206210300_carteira_20_protegidas.sql;
-- DROP FUNCTION IF EXISTS public.fn_rodizio_sem_vaga_teto(integer, integer[]);
-- DROP FUNCTION IF EXISTS public.rodizio_closer_rotacionar_cliente(uuid, uuid, text, integer[]);
-- DROP FUNCTION IF EXISTS public.fn_proximo_closer(uuid, integer[]);
-- COMMIT;
