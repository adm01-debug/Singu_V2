-- Rodízio: fim do pool frio — "GIRA PRA SEMPRE" (dono, 06/12/2026; regras.md, seção 6).
--
-- Antes: fn_proximo_closer marcava pool_frio = true quando ciclo_closer passava de
-- RODIZIO_CICLOS_ATE_POOL_FRIO (2) e o cliente parava de rodar.
-- Agora: quando o anel fecha (todos os closers já tiveram o cliente), zera closers_visitados, soma o
-- ciclo e continua para o próximo closer, indefinidamente, até o cliente comprar.
--
-- Também: zera pool_frio eventualmente true (em 06/12/2026 nenhum cliente estava marcado), recalcula o
-- segmento de quem estava em POOL_FRIO e documenta RODIZIO_CICLOS_ATE_POOL_FRIO como sem uso (a chave
-- fica, para histórico).

CREATE OR REPLACE FUNCTION public.fn_proximo_closer(p_customer_id uuid)
RETURNS integer
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_customer RECORD;
  v_state RECORD;
  v_candidato_id integer;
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
    AND (u.capacidade_max IS NULL OR public.fn_carga_atual_closer(u.id) < u.capacidade_max)
  ORDER BY public.fn_carga_atual_closer(u.id) ASC, u.ordem_rodizio ASC NULLS LAST
  LIMIT 1;

  IF v_candidato_id IS NULL THEN
    -- anel fechou: todos os outros já tiveram o cliente → nova volta, sem pool frio (gira pra sempre)
    UPDATE public.customer_rotation_state
    SET ciclo_closer = ciclo_closer + 1, closers_visitados = '{}', pool_frio = false, updated_at = now()
    WHERE customer_id = p_customer_id;

    SELECT u.id INTO v_candidato_id
    FROM public.users u
    WHERE u.participa_rodizio_closer AND u.is_active
      AND (u.afastado_ate IS NULL OR u.afastado_ate < CURRENT_DATE)
      AND u.id IS DISTINCT FROM v_customer.vendedor_id
      AND (u.capacidade_max IS NULL OR public.fn_carga_atual_closer(u.id) < u.capacidade_max)
    ORDER BY public.fn_carga_atual_closer(u.id) ASC, u.ordem_rodizio ASC NULLS LAST
    LIMIT 1;
  END IF;

  RETURN v_candidato_id;
END;
$function$;

DO $migration$
BEGIN
  IF to_regclass('public.customer_rotation_state') IS NOT NULL THEN
    UPDATE public.customer_rotation_state
    SET pool_frio = false, updated_at = now()
    WHERE pool_frio;

    UPDATE public.customer_rotation_state s
    SET segmento = COALESCE(public.fn_segmento_cliente(s.customer_id), 'FORA_RODIZIO'), updated_at = now()
    WHERE s.segmento = 'POOL_FRIO';
  END IF;

  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    UPDATE public.config_regras_negocio
    SET descricao = 'SEM USO desde 06/12/2026: o dono aboliu o pool frio ("gira pra sempre"). '
                    || 'fn_proximo_closer não lê mais esta chave. Mantida só por histórico.',
        updated_at = now()
    WHERE chave = 'RODIZIO_CICLOS_ATE_POOL_FRIO'
      AND descricao IS DISTINCT FROM 'SEM USO desde 06/12/2026: o dono aboliu o pool frio ("gira pra sempre"). '
                    || 'fn_proximo_closer não lê mais esta chave. Mantida só por histórico.';
  END IF;
END;
$migration$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- -- recriar fn_proximo_closer com o corpo de 20260924181919_rodizio_bloco2_motor.sql (com o bloco
-- -- "IF v_state.ciclo_closer > v_ciclos_max THEN ... pool_frio = true ... RETURN NULL");
-- UPDATE public.config_regras_negocio SET descricao = 'Ciclos completos do anel sem pedido até pool frio'
--   WHERE chave = 'RODIZIO_CICLOS_ATE_POOL_FRIO';
-- COMMIT;
