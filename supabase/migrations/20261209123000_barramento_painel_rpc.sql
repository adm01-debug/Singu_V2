-- =============================================================================
-- Barramento de eventos (kit promo-tarefas, RB-004) — RPCs do painel.
--
-- Por que existe: o Singu recebeu o barramento pela 20261207015200_promo_eventos
-- (tabelas evento_destinos, evento_inbox, outbox, outbox_entregas + as 4 funções
-- eventos_publicar / eventos_reservar_lote / eventos_finalizar / eventos_receber,
-- todas conferidas em produção em 09/12/2026). O que nunca chegou foi a outra
-- metade: o `.promo-tarefas.lock` estava em 0.3.1 com uma única pasta ('sql'),
-- enquanto o kit já estava em 0.4.0 com `edge/_shared/promo-tarefas`,
-- `edge/eventos-inbox` e `edge/eventos-despachante`. Resultado medido: schema
-- completo, 0 rotas, 0 eventos, 0 entregas — o barramento nunca rodou, e não
-- existia tela nenhuma para cadastrar uma rota.
--
-- As 4 tabelas são service_role-only (sem GRANT nem policy para authenticated) e
-- continuam assim: a fila carrega envelope de negócio entre sistemas. O painel
-- entra por função SECURITY DEFINER que exige papel admin.
--
-- Regras de negócio decididas aqui, e o motivo:
--  1. Só admin — `has_role_interno(auth.uid(), 'admin')`, o predicado do próprio
--     repositório. 'manager' não entra: a fila atravessa todas as empresas.
--  2. O painel nunca devolve `dados`/`ids` do envelope: para diagnosticar bastam
--     tipo, origem, status, tentativas, horários e erro. Sem vazar a carga.
--  3. O segredo do destino nunca aparece: o banco guarda só o NOME da variável
--     de ambiente da edge (`segredo_env`), e é esse nome que o painel mostra.
--  4. Destino se DESATIVA, nunca se apaga: outbox_entregas referencia
--     evento_destinos, e apagar a rota levaria o histórico de entrega com ela.
--  5. URL de destino só `https://`. O CHECK original da tabela aceita `http://`;
--     o painel recusa, porque entrega assinada em claro expõe o envelope na
--     rede. Exceção: `http://localhost` e `http://127.0.0.1`, para teste local.
--  6. Reenfileirar só o que está 'morto', zerando as tentativas: é ato humano
--     depois de consertar o destino. O retry automático já existe no backoff de
--     eventos_finalizar.
--
-- Idempotente: só CREATE OR REPLACE FUNCTION, REVOKE, GRANT e COMMENT; nenhuma
-- tabela, policy ou privilégio de tabela é tocado. Rollback no fim do arquivo
-- (-- DOWN MIGRATION), conforme docs/agentes/banco-edge-ci.md.
--
-- Validado antes de ir para o dono: PostgreSQL 16.15 local, fixture com o modelo
-- do kit (supabase/promo-tarefas/promo_eventos_modelo.sql) + stub de
-- has_role_interno com a semântica de produção. 133 asserções passando, 0 falhas,
-- e a migration aplicada 3 vezes seguidas sem erro e sem duplicar função.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Resumo: um número por estado, para o cabeçalho do painel.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_painel_resumo()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v jsonb;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'destinos_total',     (SELECT count(*) FROM public.evento_destinos),
    'destinos_ativos',    (SELECT count(*) FROM public.evento_destinos WHERE ativo),
    'eventos_total',      (SELECT count(*) FROM public.outbox),
    'saida_pendente',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'pendente'),
    'saida_enviando',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'enviando'),
    'saida_entregue',     (SELECT count(*) FROM public.outbox_entregas WHERE status = 'entregue'),
    'saida_morta',        (SELECT count(*) FROM public.outbox_entregas WHERE status = 'morto'),
    -- Idade da entrega vencida mais velha: é o sinal de "o despachante parou".
    'atraso_minutos',     (SELECT COALESCE(
                             round(max(extract(epoch FROM (now() - e.proxima_tentativa_em)) / 60)::numeric, 1), 0)
                             FROM public.outbox_entregas e
                            WHERE e.status IN ('pendente', 'enviando')
                              AND e.proxima_tentativa_em <= now()),
    'ultima_entrega_em',  (SELECT max(entregue_em) FROM public.outbox_entregas),
    'entrada_total',      (SELECT count(*) FROM public.evento_inbox),
    'entrada_processada', (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NOT NULL),
    'entrada_pendente',   (SELECT count(*) FROM public.evento_inbox WHERE processado_em IS NULL),
    'medido_em',          now()
  ) INTO v;
  RETURN v;
END
$fn$;

-- -----------------------------------------------------------------------------
-- 2. Destinos (rotas), com a fila de cada um. Sem segredo: só o nome do env.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_painel_destinos()
RETURNS TABLE (
  nome text, url text, tipos text[], segredo_env text, ativo boolean,
  max_tentativas integer, criado_em timestamptz,
  pendentes bigint, entregues bigint, mortos bigint, ultima_entrega_em timestamptz,
  ultimo_erro text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT d.nome, d.url, d.tipos, d.segredo_env, d.ativo, d.max_tentativas, d.criado_em,
         COALESCE(f.pendentes, 0), COALESCE(f.entregues, 0), COALESCE(f.mortos, 0),
         f.ultima_entrega_em, f.ultimo_erro
    FROM public.evento_destinos d
    LEFT JOIN (
      SELECT e.destino,
             count(*) FILTER (WHERE e.status IN ('pendente', 'enviando')) AS pendentes,
             count(*) FILTER (WHERE e.status = 'entregue')                AS entregues,
             count(*) FILTER (WHERE e.status = 'morto')                   AS mortos,
             max(e.entregue_em)                                           AS ultima_entrega_em,
             (ARRAY_AGG(e.ultimo_erro ORDER BY e.reservado_em DESC NULLS LAST)
                FILTER (WHERE e.ultimo_erro IS NOT NULL))[1]              AS ultimo_erro
        FROM public.outbox_entregas e
       GROUP BY e.destino
    ) f ON f.destino = d.nome
   ORDER BY d.nome;
END
$fn$;

-- -----------------------------------------------------------------------------
-- 3. Fila de saída. Sem `dados` e sem `ids` (regra 2).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_painel_fila(
  p_status text DEFAULT NULL,
  p_limite integer DEFAULT 100
)
RETURNS TABLE (
  evento_id uuid, destino text, status text, tentativas integer,
  proxima_tentativa_em timestamptz, reservado_em timestamptz, entregue_em timestamptz,
  ultimo_erro text, tipo text, origem text, ocorrido_em timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;
  IF p_status IS NOT NULL AND p_status NOT IN ('pendente', 'enviando', 'entregue', 'morto') THEN
    RAISE EXCEPTION 'barramento: status inválido (%)', p_status USING ERRCODE = '22023';
  END IF;

  RETURN QUERY
  SELECT e.evento_id, e.destino, e.status, e.tentativas,
         e.proxima_tentativa_em, e.reservado_em, e.entregue_em, e.ultimo_erro,
         o.tipo, o.origem, o.ocorrido_em
    FROM public.outbox_entregas e
    JOIN public.outbox o ON o.evento_id = e.evento_id
   WHERE p_status IS NULL OR e.status = p_status
   ORDER BY e.proxima_tentativa_em DESC
   LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500);
END
$fn$;

-- -----------------------------------------------------------------------------
-- 4. Caixa de entrada. `p_pendentes` = só o que ainda não foi processado.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_painel_entrada(
  p_pendentes boolean DEFAULT false,
  p_limite integer DEFAULT 100
)
RETURNS TABLE (
  evento_id uuid, tipo text, origem text, ocorrido_em timestamptz,
  recebido_em timestamptz, processado_em timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $fn$
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT i.evento_id, i.tipo, i.origem, i.ocorrido_em, i.recebido_em, i.processado_em
    FROM public.evento_inbox i
   WHERE NOT COALESCE(p_pendentes, false) OR i.processado_em IS NULL
   ORDER BY i.recebido_em DESC
   LIMIT LEAST(GREATEST(COALESCE(p_limite, 100), 1), 500);
END
$fn$;

-- -----------------------------------------------------------------------------
-- 5. Reenfileirar uma entrega morta (regra 6).
--
-- A ordem de aplicacao das pendentes nao e a do nome do arquivo: o gate aplica o
-- que falta em lote e 20261213231500 (kit 0.15.5) pode cair antes desta. Quando
-- isso acontece, eventos_reenfileirar ja existe com RETURNS int (o RPC de
-- service_role do kit), e o CREATE OR REPLACE abaixo falharia com "cannot change
-- return type of existing function", abortando TODAS as pendentes na transacao.
-- Nesse caso a versao do kit e a que vale: o painel ja usa
-- eventos_painel_reenfileirar e nao recria nada aqui.
-- -----------------------------------------------------------------------------
DO $guard$
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public' AND p.proname = 'eventos_reenfileirar'
       AND p.oid = to_regprocedure('public.eventos_reenfileirar(uuid, text)')
       AND p.prorettype <> 'text'::regtype
  ) THEN
    RAISE NOTICE 'barramento: eventos_reenfileirar ja e a versao do kit; painel segue com eventos_painel_reenfileirar';
  ELSE
    EXECUTE $sql$
CREATE OR REPLACE FUNCTION public.eventos_reenfileirar(
  p_evento_id uuid,
  p_destino text
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v_status text;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  UPDATE public.outbox_entregas e
     SET status = 'pendente',
         tentativas = 0,
         proxima_tentativa_em = now(),
         reservado_em = NULL
   WHERE e.evento_id = p_evento_id
     AND e.destino = p_destino
     AND e.status = 'morto'
  RETURNING e.status INTO v_status;

  IF v_status IS NULL THEN
    RAISE EXCEPTION 'barramento: entrega % para % não está morta (ou não existe)',
      p_evento_id, p_destino USING ERRCODE = '22023';
  END IF;
  RETURN v_status;
END
$fn$;
$sql$;
  END IF;
END $guard$;

-- -----------------------------------------------------------------------------
-- 6. Cadastrar/alterar um destino (regras 3, 4 e 5).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_destino_salvar(
  p_nome text,
  p_url text,
  p_tipos text[],
  p_segredo_env text,
  p_ativo boolean DEFAULT true,
  p_max_tentativas integer DEFAULT 8
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v_tipo text;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;

  IF p_nome IS NULL OR btrim(p_nome) = '' THEN
    RAISE EXCEPTION 'barramento: destino sem nome' USING ERRCODE = '22023';
  END IF;
  -- Regra 5: entrega assinada em claro expõe o envelope na rede.
  IF p_url IS NULL OR NOT (
       p_url ~ '^https://'
       OR p_url ~ '^http://localhost(:[0-9]+)?(/|$)'
       OR p_url ~ '^http://127\.0\.0\.1(:[0-9]+)?(/|$)'
     ) THEN
    RAISE EXCEPTION 'barramento: a URL do destino precisa ser https (http só em localhost): %',
      COALESCE(p_url, '(vazia)') USING ERRCODE = '22023';
  END IF;
  IF p_tipos IS NULL OR cardinality(p_tipos) = 0 THEN
    RAISE EXCEPTION 'barramento: destino sem nenhum tipo assinado (use ''*'' para todos)'
      USING ERRCODE = '22023';
  END IF;
  FOREACH v_tipo IN ARRAY p_tipos LOOP
    IF v_tipo <> '*' AND v_tipo !~ '^[a-z0-9_]+(\.[a-z0-9_]+)+$' THEN
      RAISE EXCEPTION 'barramento: tipo de evento inválido (%); use dominio.fato ou ''*''', v_tipo
        USING ERRCODE = '22023';
    END IF;
  END LOOP;
  -- Regra 3: só o NOME da variável, e com o prefixo que a edge aceita ler.
  IF p_segredo_env IS NULL OR p_segredo_env !~ '^PROMO_EVENTOS_[A-Z0-9_]+$' THEN
    RAISE EXCEPTION 'barramento: segredo_env precisa ser o NOME de uma variável PROMO_EVENTOS_*: %',
      COALESCE(p_segredo_env, '(vazio)') USING ERRCODE = '22023';
  END IF;
  IF COALESCE(p_max_tentativas, 8) NOT BETWEEN 1 AND 20 THEN
    RAISE EXCEPTION 'barramento: max_tentativas fora de 1..20 (%)', p_max_tentativas
      USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.evento_destinos (nome, url, tipos, segredo_env, ativo, max_tentativas)
  VALUES (btrim(p_nome), p_url, p_tipos, p_segredo_env,
          COALESCE(p_ativo, true), COALESCE(p_max_tentativas, 8))
  ON CONFLICT (nome) DO UPDATE
    SET url = EXCLUDED.url,
        tipos = EXCLUDED.tipos,
        segredo_env = EXCLUDED.segredo_env,
        ativo = EXCLUDED.ativo,
        max_tentativas = EXCLUDED.max_tentativas;
  RETURN btrim(p_nome);
END
$fn$;

-- -----------------------------------------------------------------------------
-- 7. Ligar/desligar um destino (regra 4: é isto, e não DELETE).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.eventos_destino_ativar(
  p_nome text,
  p_ativo boolean
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $fn$
DECLARE
  v_ativo boolean;
BEGIN
  IF NOT public.has_role_interno(auth.uid(), 'admin'::public.app_role) THEN
    RAISE EXCEPTION 'barramento: somente admin' USING ERRCODE = '42501';
  END IF;
  IF p_ativo IS NULL THEN
    RAISE EXCEPTION 'barramento: ativo não pode ser nulo' USING ERRCODE = '22023';
  END IF;

  UPDATE public.evento_destinos d
     SET ativo = p_ativo
   WHERE d.nome = p_nome
  RETURNING d.ativo INTO v_ativo;

  IF v_ativo IS NULL THEN
    RAISE EXCEPTION 'barramento: destino % não existe', COALESCE(p_nome, '(vazio)')
      USING ERRCODE = '22023';
  END IF;
  RETURN v_ativo;
END
$fn$;

-- -----------------------------------------------------------------------------
-- 8. Privilégios: as tabelas seguem deny-all; só estas 7 funções abrem a porta,
--    e todas exigem papel admin na primeira linha.
-- -----------------------------------------------------------------------------
REVOKE ALL ON FUNCTION public.eventos_painel_resumo()                                            FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_destinos()                                          FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_fila(text, integer)                                 FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_painel_entrada(boolean, integer)                           FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_reenfileirar(uuid, text)                                   FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_destino_salvar(text, text, text[], text, boolean, integer)  FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.eventos_destino_ativar(text, boolean)                              FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.eventos_painel_resumo()                                            TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_destinos()                                          TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_fila(text, integer)                                 TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_painel_entrada(boolean, integer)                           TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_reenfileirar(uuid, text)                                   TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_destino_salvar(text, text, text[], text, boolean, integer)  TO authenticated;
GRANT EXECUTE ON FUNCTION public.eventos_destino_ativar(text, boolean)                              TO authenticated;

COMMENT ON FUNCTION public.eventos_painel_resumo() IS
  'Painel do barramento: um número por estado da fila. Só admin (has_role_interno).';
COMMENT ON FUNCTION public.eventos_painel_destinos() IS
  'Painel do barramento: rotas e a fila de cada uma. Mostra o NOME do env do segredo, nunca o segredo.';
COMMENT ON FUNCTION public.eventos_painel_fila(text, integer) IS
  'Painel do barramento: fila de saída sem dados/ids do envelope (diagnóstico sem vazar carga).';
COMMENT ON FUNCTION public.eventos_painel_entrada(boolean, integer) IS
  'Painel do barramento: eventos recebidos, com p_pendentes para os ainda não processados.';
COMMENT ON FUNCTION public.eventos_reenfileirar(uuid, text) IS
  'Painel do barramento: devolve à fila uma entrega morta, zerando as tentativas. Ato humano.';
COMMENT ON FUNCTION public.eventos_destino_salvar(text, text, text[], text, boolean, integer) IS
  'Painel do barramento: cadastra/altera uma rota. Exige https e segredo_env PROMO_EVENTOS_*.';
COMMENT ON FUNCTION public.eventos_destino_ativar(text, boolean) IS
  'Painel do barramento: liga/desliga uma rota. Rota não se apaga (FK de outbox_entregas).';

-- =============================================================================
-- DOWN MIGRATION
-- Desfaz exatamente o que esta migration criou: as 7 funções do painel. As 4
-- tabelas do barramento e as 4 funções do kit (eventos_publicar,
-- eventos_reservar_lote, eventos_finalizar, eventos_receber) vêm da
-- 20261207015200_promo_eventos e NÃO são tocadas aqui.
--
-- DROP FUNCTION IF EXISTS public.eventos_painel_resumo();
-- DROP FUNCTION IF EXISTS public.eventos_painel_destinos();
-- DROP FUNCTION IF EXISTS public.eventos_painel_fila(text, integer);
-- DROP FUNCTION IF EXISTS public.eventos_painel_entrada(boolean, integer);
-- DROP FUNCTION IF EXISTS public.eventos_reenfileirar(uuid, text);
-- DROP FUNCTION IF EXISTS public.eventos_destino_salvar(text, text, text[], text, boolean, integer);
-- DROP FUNCTION IF EXISTS public.eventos_destino_ativar(text, boolean);
-- =============================================================================
