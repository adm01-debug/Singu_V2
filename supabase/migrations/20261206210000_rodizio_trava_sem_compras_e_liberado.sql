-- Rodízio: trava enquanto as compras não chegam + chave RODIZIO_LIBERADO (dono, 06/12/2026).
--
-- Por quê: em 06/12/2026 customer_purchases = 0 (nenhum pedido do ERP chega ao Singu). Sem compras,
-- o motor trata todo cliente como prospect e, assim que proxima_rotacao_closer vencer, tiraria da
-- carteira clientes que na verdade compram (regras.md, seção 7: "Não ligue a data de rotação do
-- rodízio antes de as compras entrarem"). RODIZIO_CLOSER_ATIVO/RODIZIO_SDR_ATIVO já estão 'true' em
-- produção, então a trava precisa estar no banco.
--
-- O que muda:
--   1. chave RODIZIO_LIBERADO (default 'false'): o rodízio automático (cron) só roda quando um
--      admin/gestor a liga, depois da simulação, pela RPC rodizio_definir_liberado(boolean);
--   2. fn_rodizio_trava_motivo(): devolve o motivo da trava ('SEM_COMPRAS' | 'RODIZIO_NAO_LIBERADO')
--      ou NULL quando pode rodar;
--   3. cron_rodizio_closer_tick / cron_rodizio_sdr_tick: guarda no início; travado → grava uma linha
--      em rodizio_execucoes com modo 'TRAVADO' e o motivo, e sai sem tocar em cliente nenhum;
--   4. rodizio_closer_executar em modo REAL (botão manual): recusa enquanto customer_purchases estiver
--      vazia (mesmo motivo). DRY_RUN (simulação) continua livre.
-- Ondas manuais do gestor (staging → aprovar → rodizio_aplicar_onda) continuam possíveis.

DO $migration$
DECLARE
  v_con record;
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
      ('RODIZIO_LIBERADO', 'false',
       'Liga o rodízio automático (cron). Só admin/gestor liga, depois da simulação (dono, 06/12/2026). '
       || 'Mesmo ligado, nada roda enquanto customer_purchases estiver vazia.')
    ON CONFLICT (chave) DO NOTHING;
  END IF;

  -- modo 'TRAVADO' em rodizio_execucoes (registro do tick que não rodou). Troca qualquer CHECK de modo,
  -- seja qual for o nome dele no ambiente.
  IF to_regclass('public.rodizio_execucoes') IS NOT NULL THEN
    FOR v_con IN
      SELECT conname FROM pg_constraint
      WHERE conrelid = 'public.rodizio_execucoes'::regclass AND contype = 'c'
        AND pg_get_constraintdef(oid) LIKE '%modo%'
    LOOP
      EXECUTE format('ALTER TABLE public.rodizio_execucoes DROP CONSTRAINT %I', v_con.conname);
    END LOOP;
    ALTER TABLE public.rodizio_execucoes ADD CONSTRAINT rodizio_execucoes_modo_check
      CHECK (modo IN ('DRY_RUN', 'REAL', 'ROLLBACK', 'TRAVADO'));
  END IF;
END;
$migration$;

-- Motivo da trava; NULL = pode rodar. SECURITY INVOKER: quem chama é o cron (postgres) ou o admin
-- no executor manual, e os dois leem customer_purchases inteira. Para outro perfil a policy esconde as
-- compras e a função responde SEM_COMPRAS, ou seja, falha travando, nunca liberando.
CREATE OR REPLACE FUNCTION public.fn_rodizio_trava_motivo(p_exigir_liberado boolean DEFAULT true)
RETURNS text
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.customer_purchases) THEN
    RETURN 'SEM_COMPRAS';
  END IF;

  IF p_exigir_liberado AND NOT EXISTS (
    SELECT 1 FROM public.config_regras_negocio
    WHERE chave = 'RODIZIO_LIBERADO' AND lower(btrim(valor)) = 'true'
  ) THEN
    RETURN 'RODIZIO_NAO_LIBERADO';
  END IF;

  RETURN NULL;
END;
$function$;

REVOKE ALL ON FUNCTION public.fn_rodizio_trava_motivo(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_rodizio_trava_motivo(boolean) TO authenticated, service_role;

-- Admin/gestor liga ou desliga o rodízio automático.
CREATE OR REPLACE FUNCTION public.rodizio_definir_liberado(p_liberado boolean)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
BEGIN
  IF v_uid IS NULL OR NOT EXISTS (
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = v_uid AND ur.role::text IN ('admin', 'manager')
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO',
      'message', 'Só admin ou gestor liga/desliga o rodízio automático');
  END IF;

  IF p_liberado IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'PARAMETRO_INVALIDO');
  END IF;

  UPDATE public.config_regras_negocio
  SET valor = CASE WHEN p_liberado THEN 'true' ELSE 'false' END, updated_at = now()
  WHERE chave = 'RODIZIO_LIBERADO';

  RETURN jsonb_build_object('status', 'success', 'liberado', p_liberado,
    'trava_atual', public.fn_rodizio_trava_motivo(true));
END;
$function$;

REVOKE ALL ON FUNCTION public.rodizio_definir_liberado(boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rodizio_definir_liberado(boolean) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.cron_rodizio_closer_tick()
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_ativo boolean;
  v_trava text;
BEGIN
  v_trava := public.fn_rodizio_trava_motivo(true);
  IF v_trava IS NOT NULL THEN
    INSERT INTO public.rodizio_execucoes
      (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros)
    VALUES ('CLOSER', 'TRAVADO', jsonb_build_object('origem', 'cron', 'motivo', v_trava), 0, 0, now(),
      jsonb_build_array(jsonb_build_object('motivo', v_trava)));
    RETURN;
  END IF;

  SELECT COALESCE(valor,'false')='true' INTO v_ativo
    FROM public.config_regras_negocio WHERE chave='RODIZIO_CLOSER_ATIVO';
  IF v_ativo THEN
    PERFORM public.rodizio_closer_executar('REAL', 250);
  END IF;
END;
$$;

CREATE OR REPLACE FUNCTION public.cron_rodizio_sdr_tick()
RETURNS void
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_ativo boolean;
  v_trava text;
BEGIN
  v_trava := public.fn_rodizio_trava_motivo(true);
  IF v_trava IS NOT NULL THEN
    INSERT INTO public.rodizio_execucoes
      (tipo, modo, parametros, total_elegiveis, total_rotacionados, finalizado_em, erros)
    VALUES ('SDR', 'TRAVADO', jsonb_build_object('origem', 'cron', 'motivo', v_trava), 0, 0, now(),
      jsonb_build_array(jsonb_build_object('motivo', v_trava)));
    RETURN;
  END IF;

  SELECT COALESCE(valor,'false')='true' INTO v_ativo
    FROM public.config_regras_negocio WHERE chave='RODIZIO_SDR_ATIVO';
  IF v_ativo THEN
    PERFORM public.rodizio_sdr_executar('REAL', 250);
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.cron_rodizio_closer_tick() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.cron_rodizio_sdr_tick() FROM PUBLIC, anon, authenticated;

-- rodizio_closer_executar: igual à versão de 20260926194114, mais a trava SEM_COMPRAS no modo REAL.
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

  IF p_modo = 'REAL' THEN
    INSERT INTO public.rodizio_execucoes (tipo, modo, parametros, executado_por_id)
    VALUES ('CLOSER', 'REAL', jsonb_build_object('limit', p_limit), p_executado_por_id)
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
    ORDER BY s.proxima_rotacao_closer ASC
    LIMIT p_limit
  LOOP
    v_total_elegiveis := v_total_elegiveis + 1;

    IF p_modo = 'DRY_RUN' THEN
      v_distribuicao := v_distribuicao || jsonb_build_object(
        'customer_id', v_customer.id, 'anterior_id', v_customer.vendedor_id,
        'sugerido_id', public.fn_proximo_closer(v_customer.id));
    ELSE
      BEGIN
        v_res := public.rodizio_closer_rotacionar_cliente(v_customer.id, v_exec_id);
        IF v_res->>'status' = 'success' THEN
          v_total_rotacionados := v_total_rotacionados + 1;
          v_distribuicao := v_distribuicao || v_res;
        END IF;
      EXCEPTION WHEN OTHERS THEN
        v_erros := v_erros || jsonb_build_object('customer_id', v_customer.id, 'erro', SQLERRM);
      END;
    END IF;
  END LOOP;

  IF p_modo = 'REAL' THEN
    UPDATE public.rodizio_execucoes
    SET finalizado_em = now(), total_elegiveis = v_total_elegiveis, total_rotacionados = v_total_rotacionados,
        distribuicao = v_distribuicao, erros = v_erros
    WHERE id = v_exec_id;
  END IF;

  RETURN jsonb_build_object('status', 'success', 'modo', p_modo, 'execucao_id', v_exec_id,
    'total_elegiveis', v_total_elegiveis, 'total_rotacionados', v_total_rotacionados,
    'distribuicao', v_distribuicao, 'erros', v_erros);
END;
$function$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- -- recriar cron_rodizio_closer_tick, cron_rodizio_sdr_tick e rodizio_closer_executar com o corpo de
-- -- 20260924213115_t213_rodizio_pg_cron_jobs.sql e 20260926194114_rodizio_locks_capacidade_max_rls_performance.sql;
-- DROP FUNCTION IF EXISTS public.rodizio_definir_liberado(boolean);
-- DROP FUNCTION IF EXISTS public.fn_rodizio_trava_motivo(boolean);
-- DELETE FROM public.rodizio_execucoes WHERE modo = 'TRAVADO';
-- ALTER TABLE public.rodizio_execucoes DROP CONSTRAINT IF EXISTS rodizio_execucoes_modo_check;
-- ALTER TABLE public.rodizio_execucoes ADD CONSTRAINT rodizio_execucoes_modo_check
--   CHECK (modo IN ('DRY_RUN', 'REAL', 'ROLLBACK'));
-- DELETE FROM public.config_regras_negocio WHERE chave = 'RODIZIO_LIBERADO';
-- COMMIT;
