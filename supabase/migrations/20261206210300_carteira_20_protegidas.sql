-- Carteira: 20 empresas protegidas por vendedor (dono, 06/12/2026; regras.md, seção 6).
-- Substitui o bloqueio de 60 dias / 10 por mês (rodizio_bloquear_cliente), que fica no banco só por
-- histórico (COMMENT abaixo) e não é ligado a nada novo.
--
-- Regras implementadas:
--   * cada vendedor protege até 20 prospects/ex-clientes da própria carteira (cliente ativo não ocupa
--     vaga: é recusado, porque já não roda);
--   * a proteção vale 6 meses (expira_em = protegida_em + 6 meses);
--   * cada empresa só pode ser protegida UMA vez por ciclo: se já teve proteção encerrada (VENCEU ou
--     RETIRADA) depois da última compra — ou sem compra nenhuma —, recusa. Uma compra nova zera o direito;
--   * comprou durante a proteção → encerra com COMPROU (trigger em customer_purchases, o mesmo fluxo de
--     registrar_pedido_erp → trg_after_purchase);
--   * venceu sem compra → encerra com VENCEU e o cliente fica elegível ao rodízio
--     (proxima_rotacao_closer = data do vencimento) — job diário carteira_expirar_protecoes();
--   * executor (rodizio_closer_executar) e sugestão de onda (rodizio_sugerir_distribuicao) ignoram
--     clientes com proteção ativa (fn_rodizio_cliente_retido).
-- RLS: o vendedor vê as próprias proteções; gestor (manager) e admin veem todas. Escrita só pelas RPCs.

-- usuário do app (users.id, inteiro do Bitrix) do usuário autenticado, pela ponte profiles.bitrix_user_id
-- (a mesma de src/hooks/useAppUserId.ts). Devolve só o id do próprio chamador.
CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$;

REVOKE ALL ON FUNCTION public.fn_usuario_app_id() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_usuario_app_id() TO authenticated, service_role;

CREATE TABLE IF NOT EXISTS public.carteira_protecoes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid NOT NULL REFERENCES public.customers(id),
  company_id uuid REFERENCES public.companies(id),
  vendedor_id integer NOT NULL REFERENCES public.users(id),
  protegida_em date NOT NULL DEFAULT CURRENT_DATE,
  expira_em date NOT NULL,
  encerrada_em timestamptz,
  motivo_fim text CHECK (motivo_fim IN ('COMPROU', 'VENCEU', 'RETIRADA')),
  criada_por uuid,
  encerrada_por uuid,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT carteira_protecoes_fim_coerente CHECK ((encerrada_em IS NULL) = (motivo_fim IS NULL)),
  CONSTRAINT carteira_protecoes_prazo CHECK (expira_em > protegida_em)
);

COMMENT ON TABLE public.carteira_protecoes IS
  '20 empresas protegidas por vendedor (dono, 06/12/2026). Proteção de 6 meses; uma vez por ciclo de compra. '
  'Escrita só por carteira_proteger/carteira_desproteger/carteira_expirar_protecoes e pela compra.';

CREATE UNIQUE INDEX IF NOT EXISTS uq_carteira_protecoes_ativa_cliente
  ON public.carteira_protecoes (customer_id) WHERE encerrada_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_carteira_protecoes_vendedor_ativas
  ON public.carteira_protecoes (vendedor_id) WHERE encerrada_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_carteira_protecoes_expira_ativas
  ON public.carteira_protecoes (expira_em) WHERE encerrada_em IS NULL;
CREATE INDEX IF NOT EXISTS idx_carteira_protecoes_cliente
  ON public.carteira_protecoes (customer_id, protegida_em DESC);
CREATE INDEX IF NOT EXISTS idx_carteira_protecoes_company
  ON public.carteira_protecoes (company_id);

ALTER TABLE public.carteira_protecoes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS carteira_protecoes_select ON public.carteira_protecoes;
CREATE POLICY carteira_protecoes_select ON public.carteira_protecoes
  FOR SELECT TO authenticated
  USING (
    vendedor_id = (SELECT public.fn_usuario_app_id())
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
    OR (SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role))
  );

REVOKE ALL ON TABLE public.carteira_protecoes FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.carteira_protecoes TO authenticated;
GRANT ALL ON TABLE public.carteira_protecoes TO service_role;

DO $migration$
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
      ('RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR', '20',
       'Empresas protegidas ativas por vendedor (dono, 06/12/2026; substitui o bloqueio).'),
      ('RODIZIO_MESES_PROTECAO', '6',
       'Duração da proteção, em meses, contada do dia em que a empresa entrou na lista (dono, 06/12/2026).')
    ON CONFLICT (chave) DO NOTHING;

    UPDATE public.config_regras_negocio
    SET descricao = 'SEM USO desde 06/12/2026 (bloqueio substituído pelas 20 protegidas). ' || COALESCE(descricao, ''),
        updated_at = now()
    WHERE chave IN ('RODIZIO_BLOQUEIO_MAX_DIAS', 'RODIZIO_MAX_BLOQUEIOS_MES')
      AND COALESCE(descricao, '') NOT LIKE 'SEM USO%';
  END IF;
END;
$migration$;

-- Cliente fora do rodízio automático por regra do dono (aqui: proteção ativa; a migration da
-- validação da Inteligência Comercial amplia esta função).
CREATE OR REPLACE FUNCTION public.fn_rodizio_cliente_retido(p_customer_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.carteira_protecoes p
    WHERE p.customer_id = p_customer_id AND p.encerrada_em IS NULL
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_rodizio_cliente_retido(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.fn_rodizio_cliente_retido(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.carteira_proteger(p_customer_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_customer RECORD;
  v_ultima_compra date;
  v_dias_ativo int;
  v_max int;
  v_meses int;
  v_ativas int;
  v_expira date;
  v_id uuid;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_vendedor := public.fn_usuario_app_id();
  IF v_vendedor IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_VINCULO_VENDEDOR',
      'message', 'Seu login não está ligado a um vendedor (profiles.bitrix_user_id vazio)');
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR'), '')::int, 20),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_MESES_PROTECAO'), '')::int, 6),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO'), '')::int, 180)
    INTO v_max, v_meses, v_dias_ativo
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR', 'RODIZIO_MESES_PROTECAO', 'RODIZIO_DIAS_PROTECAO_POS_PEDIDO');

  -- serializa as proteções do mesmo vendedor (duas abas não furam o limite de 20)
  PERFORM pg_advisory_xact_lock(hashtext('carteira_protecoes:vendedor:' || v_vendedor));

  SELECT * INTO v_customer FROM public.customers
  WHERE id = p_customer_id AND deleted_at IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_NAO_ENCONTRADO');
  END IF;

  IF v_customer.vendedor_id IS DISTINCT FROM v_vendedor THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'FORA_DA_SUA_CARTEIRA');
  END IF;

  SELECT max(data_pedido) INTO v_ultima_compra
  FROM public.customer_purchases WHERE customer_id = p_customer_id;

  IF v_ultima_compra IS NOT NULL AND CURRENT_DATE - v_ultima_compra < v_dias_ativo THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'CLIENTE_ATIVO',
      'message', 'Cliente ativo não ocupa vaga: já não sai no rodízio');
  END IF;

  IF EXISTS (SELECT 1 FROM public.carteira_protecoes
             WHERE customer_id = p_customer_id AND encerrada_em IS NULL) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_PROTEGIDA');
  END IF;

  -- uma vez por ciclo: proteção encerrada sem compra depois da última compra (ou sem compra nenhuma)
  IF EXISTS (
    SELECT 1 FROM public.carteira_protecoes
    WHERE customer_id = p_customer_id
      AND encerrada_em IS NOT NULL
      AND motivo_fim <> 'COMPROU'
      AND (v_ultima_compra IS NULL OR protegida_em > v_ultima_compra)
  ) THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'JA_FOI_PROTEGIDA',
      'message', 'Esta empresa já usou a proteção neste ciclo; só volta a poder depois de uma nova compra');
  END IF;

  SELECT count(*) INTO v_ativas FROM public.carteira_protecoes
  WHERE vendedor_id = v_vendedor AND encerrada_em IS NULL;

  IF v_ativas >= v_max THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'LIMITE_ATINGIDO',
      'vagas_usadas', v_ativas, 'vagas_max', v_max);
  END IF;

  v_expira := (CURRENT_DATE + make_interval(months => v_meses))::date;

  INSERT INTO public.carteira_protecoes
    (customer_id, company_id, vendedor_id, protegida_em, expira_em, criada_por)
  VALUES
    (p_customer_id, v_customer.company_id, v_vendedor, CURRENT_DATE, v_expira, v_uid)
  RETURNING id INTO v_id;

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (p_customer_id, v_customer.company_id, 'CARTEIRA_PROTEGIDA', CURRENT_DATE, v_vendedor,
    jsonb_build_object('protecao_id', v_id, 'expira_em', v_expira));

  RETURN jsonb_build_object('status', 'success', 'protecao_id', v_id, 'expira_em', v_expira,
    'vagas_usadas', v_ativas + 1, 'vagas_max', v_max);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_proteger(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_proteger(uuid) TO authenticated, service_role;

-- Retira a proteção antes do prazo (o vendedor, para usar a vaga em outra; ou gestor/admin).
-- Conta como uso da proteção do ciclo (regra "uma vez").
CREATE OR REPLACE FUNCTION public.carteira_desproteger(p_customer_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_uid uuid := auth.uid();
  v_vendedor integer;
  v_gestor boolean;
  v_prot RECORD;
BEGIN
  IF v_uid IS NULL THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'NAO_AUTENTICADO');
  END IF;

  v_vendedor := public.fn_usuario_app_id();
  v_gestor := EXISTS (SELECT 1 FROM public.user_roles ur
                      WHERE ur.user_id = v_uid AND ur.role::text IN ('admin', 'manager'));

  SELECT * INTO v_prot FROM public.carteira_protecoes
  WHERE customer_id = p_customer_id AND encerrada_em IS NULL
  FOR UPDATE;
  IF NOT FOUND THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PROTECAO_ATIVA');
  END IF;

  IF NOT v_gestor AND v_prot.vendedor_id IS DISTINCT FROM v_vendedor THEN
    RETURN jsonb_build_object('status', 'error', 'code', 'SEM_PERMISSAO');
  END IF;

  UPDATE public.carteira_protecoes
  SET encerrada_em = now(), motivo_fim = 'RETIRADA', encerrada_por = v_uid
  WHERE id = v_prot.id;

  INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, dados_extras)
  VALUES (p_customer_id, v_prot.company_id, 'CARTEIRA_PROTECAO_RETIRADA', CURRENT_DATE, v_prot.vendedor_id,
    jsonb_build_object('protecao_id', v_prot.id, 'retirada_por', v_uid));

  RETURN jsonb_build_object('status', 'success', 'protecao_id', v_prot.id);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_desproteger(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_desproteger(uuid) TO authenticated, service_role;

-- Job diário: proteção vencida sem compra → VENCEU, e o cliente fica elegível ao rodízio na data do
-- vencimento. Só service role/cron.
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
$function$;

REVOKE ALL ON FUNCTION public.carteira_expirar_protecoes() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.carteira_expirar_protecoes() TO service_role;

-- Compra durante a proteção → encerra com COMPROU (libera a vaga). Roda no mesmo INSERT em
-- customer_purchases que dispara trg_after_purchase (registrar_pedido_erp).
CREATE OR REPLACE FUNCTION public.trg_fn_carteira_protecao_compra()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  UPDATE public.carteira_protecoes
  SET encerrada_em = now(), motivo_fim = 'COMPROU'
  WHERE customer_id = NEW.customer_id AND encerrada_em IS NULL;
  RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.trg_fn_carteira_protecao_compra() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS trg_customer_purchases_encerra_protecao ON public.customer_purchases;
CREATE TRIGGER trg_customer_purchases_encerra_protecao
  AFTER INSERT ON public.customer_purchases
  FOR EACH ROW EXECUTE FUNCTION public.trg_fn_carteira_protecao_compra();

-- Executor: igual a 20261206210000 (trava), mais: ignora cliente retido (proteção ativa etc.).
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
      AND NOT public.fn_rodizio_cliente_retido(c.id)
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

-- Sugestão de onda: igual a 20261012120000, mais: não sugere cliente retido.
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
BEGIN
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
    v_sugerido_id := public.fn_proximo_closer(v_customer.id);
    INSERT INTO public.rodizio_distribuicao_staging
      (onda, customer_id, closer_destino_id, origem, status, criado_por_id)
    VALUES
      (p_onda, v_customer.id, v_sugerido_id, 'SUGESTAO_MOTOR', 'RASCUNHO', p_criado_por_id)
    ON CONFLICT (onda, customer_id) DO NOTHING;
    v_count := v_count + 1;
  END LOOP;
  RETURN jsonb_build_object('status', 'success', 'onda', p_onda, 'clientes_sugeridos', v_count);
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.rodizio_sugerir_distribuicao(integer, jsonb, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rodizio_sugerir_distribuicao(integer, jsonb, integer) TO authenticated, service_role;

-- O bloqueio antigo fica no banco só por histórico.
COMMENT ON FUNCTION public.rodizio_bloquear_cliente(uuid, integer, text, integer) IS
  'SUBSTITUÍDA em 06/12/2026 pelas 20 empresas protegidas por vendedor (carteira_proteger / '
  'carteira_desproteger), decisão do dono. Mantida só por histórico: não ligue nada novo a ela.';
COMMENT ON FUNCTION public.rodizio_aprovar_bloqueio(uuid, integer) IS
  'SUBSTITUÍDA em 06/12/2026 pelas 20 empresas protegidas por vendedor (o bloqueio de 60 dias/10 por mês '
  'deixou de existir). Mantida só por histórico.';

DO $migration$
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    PERFORM cron.schedule('singu-carteira-protecoes', '20 7 * * *',
      $$SELECT public.carteira_expirar_protecoes()$$);
  END IF;
END;
$migration$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- SELECT cron.unschedule('singu-carteira-protecoes');
-- DROP TRIGGER IF EXISTS trg_customer_purchases_encerra_protecao ON public.customer_purchases;
-- DROP FUNCTION IF EXISTS public.trg_fn_carteira_protecao_compra();
-- -- recriar rodizio_closer_executar (20261206210000) e rodizio_sugerir_distribuicao (20261012120000)
-- -- sem a linha "AND NOT public.fn_rodizio_cliente_retido(c.id)";
-- DROP FUNCTION IF EXISTS public.carteira_expirar_protecoes();
-- DROP FUNCTION IF EXISTS public.carteira_desproteger(uuid);
-- DROP FUNCTION IF EXISTS public.carteira_proteger(uuid);
-- DROP FUNCTION IF EXISTS public.fn_rodizio_cliente_retido(uuid);
-- DROP TABLE IF EXISTS public.carteira_protecoes;
-- DROP FUNCTION IF EXISTS public.fn_usuario_app_id();
-- DELETE FROM public.config_regras_negocio
--   WHERE chave IN ('RODIZIO_MAX_PROTEGIDAS_POR_VENDEDOR', 'RODIZIO_MESES_PROTECAO');
-- COMMENT ON FUNCTION public.rodizio_bloquear_cliente(uuid, integer, text, integer) IS NULL;
-- COMMENT ON FUNCTION public.rodizio_aprovar_bloqueio(uuid, integer) IS NULL;
-- COMMIT;
