-- Alertas da carteira (dono, 06/12/2026; regras.md, seções 6 e 6.1):
--   1. saída da carteira: aviso ao vendedor faltando 90, 60, 30 e 15 dias para o cliente passar a outro
--      vendedor no rodízio; o gestor vê a mesma lista (carteira_alertas_listar). Substitui o alerta único
--      de 150 dias (DIAS_ALERTA_INATIVACAO). Protegida não recebe contagem;
--   2. primeiro contato: cliente recebido no rodízio sem interação do vendedor em 7 dias → aviso ao
--      vendedor e aos gestores; 15 dias sem nenhuma ação → volta ao gestor (sem vendedor), com histórico.
--
-- Trava do rodízio (fn_rodizio_trava_motivo, PR #557): enquanto customer_purchases estiver vazia ou
-- RODIZIO_LIBERADO <> 'true', o cliente não sai da carteira pelo rodízio automático. Escolha mais segura:
--   * aviso de saída NÃO é gerado nem registrado (avisar "sai em 15 dias" uma saída que não vai acontecer
--     faria o vendedor correr atrás de milhares de clientes por nada; e, como o marco não fica gravado,
--     os avisos começam do zero quando o rodízio for liberado). A lista do gestor/vendedor continua
--     mostrando as datas, marcadas como "rodízio suspenso";
--   * devolução ao gestor com 15 dias NÃO acontece; fica só o aviso (7 e 15 dias).
-- "Recebido no rodízio" = posse aberta com motivo_entrada 'RODIZIO' (motor) ou vinda de uma onda
-- (execucao_id preenchido), iniciada a partir de RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE (data em que
-- esta migration roda): a regra não pega a carteira que já existia antes dela.
-- Notificações vão para public.notifications (o sino do app), uma por vendedor/gestor por execução,
-- resumindo os clientes; carteira_alertas guarda cada marco por cliente (idempotente).

CREATE TABLE IF NOT EXISTS public.carteira_alertas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  customer_id uuid NOT NULL REFERENCES public.customers(id),
  company_id uuid,
  vendedor_id integer,
  tipo text NOT NULL CHECK (tipo IN ('SAIDA', 'PRIMEIRO_CONTATO')),
  marco integer NOT NULL,
  referencia date NOT NULL,
  devolvido_ao_gestor boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT carteira_alertas_unico UNIQUE (customer_id, tipo, marco, referencia)
);

COMMENT ON TABLE public.carteira_alertas IS
  'Marcos de alerta já emitidos por cliente: SAIDA (90/60/30/15 dias, referencia = data de saída) e '
  'PRIMEIRO_CONTATO (7/15 dias, referencia = início da posse). Escrita só por carteira_gerar_alertas().';

CREATE INDEX IF NOT EXISTS idx_carteira_alertas_vendedor ON public.carteira_alertas (vendedor_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_carteira_alertas_company ON public.carteira_alertas (company_id);

ALTER TABLE public.carteira_alertas ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS carteira_alertas_select ON public.carteira_alertas;
CREATE POLICY carteira_alertas_select ON public.carteira_alertas
  FOR SELECT TO authenticated
  USING (
    vendedor_id = (SELECT public.fn_usuario_app_id())
    OR (SELECT public.fn_eh_gestor_ou_admin())
  );

REVOKE ALL ON TABLE public.carteira_alertas FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.carteira_alertas TO authenticated;
GRANT ALL ON TABLE public.carteira_alertas TO service_role;

DO $migration$
BEGIN
  IF to_regclass('public.config_regras_negocio') IS NOT NULL THEN
    INSERT INTO public.config_regras_negocio (chave, valor, descricao) VALUES
      ('RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS', '15',
       'Dias sem nenhuma ação do vendedor no cliente recebido no rodízio até ele voltar ao gestor (dono, 06/12/2026).'),
      ('RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE', to_char(CURRENT_DATE, 'YYYY-MM-DD'),
       'Aviso/devolução de primeiro contato só vale para posses iniciadas a partir desta data.')
    ON CONFLICT (chave) DO NOTHING;

    UPDATE public.config_regras_negocio
    SET descricao = 'Dias sem contato do vendedor no cliente recebido no rodízio até o aviso ao vendedor e ao gestor '
                    || '(dono, 06/12/2026; usado por carteira_gerar_alertas).',
        updated_at = now()
    WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS';

    UPDATE public.config_regras_negocio
    SET descricao = 'SEM USO desde 06/12/2026 (substituído pelos alertas de 90/60/30/15 dias). ' || COALESCE(descricao, ''),
        updated_at = now()
    WHERE chave = 'DIAS_ALERTA_INATIVACAO' AND COALESCE(descricao, '') NOT LIKE 'SEM USO%';
  END IF;
END;
$migration$;

-- Teve interação do vendedor com a empresa (ou um contato dela) desde a data?
CREATE OR REPLACE FUNCTION public.fn_carteira_teve_contato(p_company_id uuid, p_vendedor_id integer, p_desde date)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'pg_catalog'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.interactions i
    WHERE (i.company_id = p_company_id
           OR i.contact_id IN (SELECT ct.id FROM public.contacts ct WHERE ct.company_id = p_company_id))
      AND COALESCE(i.data_interacao, i.created_at) >= p_desde
      AND (i.usuario_responsavel_id = p_vendedor_id
           OR i.user_id IN (SELECT pr.id FROM public.profiles pr WHERE pr.bitrix_user_id = p_vendedor_id)
           OR i.created_by IN (SELECT pr.id FROM public.profiles pr WHERE pr.bitrix_user_id = p_vendedor_id))
  );
$function$;

REVOKE ALL ON FUNCTION public.fn_carteira_teve_contato(uuid, integer, date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.fn_carteira_teve_contato(uuid, integer, date) TO service_role;

-- Job diário (cron). Só service role.
CREATE OR REPLACE FUNCTION public.carteira_gerar_alertas()
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_trava text;
  v_aviso_dias int;
  v_devolve_dias int;
  v_desde date;
  v_ids uuid[];
  v_saida int := 0;
  v_aviso int := 0;
  v_devolvidos int := 0;
  v_notif int := 0;
  v_n int;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role' USING ERRCODE = 'insufficient_privilege';
  END IF;

  v_trava := public.fn_rodizio_trava_motivo(true);

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS'), '')::int, 7),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS'), '')::int, 15),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE'), '')::date, CURRENT_DATE)
    INTO v_aviso_dias, v_devolve_dias, v_desde
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS',
                    'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');
  v_aviso_dias := COALESCE(v_aviso_dias, 7);
  v_devolve_dias := COALESCE(v_devolve_dias, 15);
  v_desde := COALESCE(v_desde, CURRENT_DATE);

  CREATE TEMP TABLE IF NOT EXISTS _carteira_alertas_novos (
    vendedor_id integer, tipo text, marco integer, devolvido boolean
  ) ON COMMIT DROP;
  TRUNCATE _carteira_alertas_novos;

  -- 1. Primeiro contato: posse aberta vinda do rodízio, sem interação do vendedor desde o início
  CREATE TEMP TABLE IF NOT EXISTS _carteira_sem_contato (
    customer_id uuid, company_id uuid, vendedor_id integer, vendedor_nome text, historico_id uuid,
    data_inicio date, dias integer
  ) ON COMMIT DROP;
  TRUNCATE _carteira_sem_contato;

  INSERT INTO _carteira_sem_contato
  SELECT c.id, c.company_id, c.vendedor_id, c.vendedor_nome, h.id, h.data_inicio, CURRENT_DATE - h.data_inicio
  FROM public.customer_ownership_history h
  JOIN public.customers c ON c.id = h.customer_id AND c.vendedor_id = h.vendedor_id
  WHERE h.data_fim IS NULL AND c.deleted_at IS NULL
    AND (h.motivo_entrada = 'RODIZIO' OR h.execucao_id IS NOT NULL)
    AND h.data_inicio >= v_desde
    AND CURRENT_DATE - h.data_inicio >= v_aviso_dias
    AND NOT public.fn_carteira_teve_contato(c.company_id, c.vendedor_id, h.data_inicio);

  WITH novos AS (
    INSERT INTO public.carteira_alertas (customer_id, company_id, vendedor_id, tipo, marco, referencia)
    SELECT s.customer_id, s.company_id, s.vendedor_id, 'PRIMEIRO_CONTATO',
           -- marco 15 = devolvido; travado, o cliente fica e o marco gravado é o do aviso (7)
           CASE WHEN s.dias >= v_devolve_dias AND v_trava IS NULL THEN v_devolve_dias ELSE v_aviso_dias END,
           s.data_inicio
    FROM _carteira_sem_contato s
    ON CONFLICT ON CONSTRAINT carteira_alertas_unico DO NOTHING
    RETURNING vendedor_id, marco
  )
  INSERT INTO _carteira_alertas_novos SELECT n.vendedor_id, 'PRIMEIRO_CONTATO', n.marco, false FROM novos n;
  GET DIAGNOSTICS v_aviso = ROW_COUNT;

  UPDATE public.customer_rotation_state rs SET sla_contato_vencido = true, updated_at = now()
  FROM _carteira_sem_contato s
  WHERE rs.customer_id = s.customer_id AND rs.sla_contato_vencido IS DISTINCT FROM true;

  -- devolução ao gestor: só com o rodízio liberado
  IF v_trava IS NULL THEN
    UPDATE public.customer_ownership_history h
    SET data_fim = CURRENT_DATE, motivo_saida = 'SEM_PRIMEIRO_CONTATO', updated_at = now()
    FROM _carteira_sem_contato s
    WHERE h.id = s.historico_id AND s.dias >= v_devolve_dias;

    UPDATE public.customers c
    SET vendedor_id = NULL, vendedor_nome = NULL, updated_at = now()
    FROM _carteira_sem_contato s
    WHERE c.id = s.customer_id AND s.dias >= v_devolve_dias AND c.vendedor_id = s.vendedor_id;
    GET DIAGNOSTICS v_devolvidos = ROW_COUNT;

    UPDATE public.carteira_alertas a SET devolvido_ao_gestor = true
    FROM _carteira_sem_contato s
    WHERE s.dias >= v_devolve_dias AND a.customer_id = s.customer_id AND a.tipo = 'PRIMEIRO_CONTATO'
      AND a.marco = v_devolve_dias AND a.referencia = s.data_inicio;

    INSERT INTO public.customer_events (customer_id, company_id, evento_tipo, data_evento, vendedor_id, vendedor_nome,
                                        motivo, dados_extras)
    SELECT s.customer_id, s.company_id, 'DEVOLVIDO_AO_GESTOR', CURRENT_DATE, s.vendedor_id, s.vendedor_nome,
           'SEM_PRIMEIRO_CONTATO',
           jsonb_build_object('posse_desde', s.data_inicio, 'dias_sem_contato', s.dias)
    FROM _carteira_sem_contato s
    WHERE s.dias >= v_devolve_dias;

    UPDATE _carteira_alertas_novos n SET devolvido = true
    WHERE n.tipo = 'PRIMEIRO_CONTATO' AND n.marco = v_devolve_dias;
  END IF;

  -- 2. Saída da carteira (só com o rodízio liberado; ver cabeçalho). Depois da devolução, para não
  --    avisar o vendedor sobre cliente que acabou de voltar ao gestor
  IF v_trava IS NULL THEN
    SELECT array_agg(s.customer_id) INTO v_ids
    FROM public.customer_rotation_state s
    JOIN public.customers c ON c.id = s.customer_id
    WHERE c.vendedor_id IS NOT NULL AND c.deleted_at IS NULL
      AND s.proxima_rotacao_closer BETWEEN CURRENT_DATE AND CURRENT_DATE + 90;

    IF v_ids IS NOT NULL THEN
      WITH novos AS (
        INSERT INTO public.carteira_alertas (customer_id, company_id, vendedor_id, tipo, marco, referencia)
        SELECT x.customer_id, x.company_id, x.vendedor_id, 'SAIDA',
               CASE WHEN x.dias_para_sair <= 15 THEN 15 WHEN x.dias_para_sair <= 30 THEN 30
                    WHEN x.dias_para_sair <= 60 THEN 60 ELSE 90 END,
               x.saida_em
        FROM public.fn_carteira_situacao(v_ids) x
        WHERE x.saida_tipo = 'RODIZIO' AND x.dias_para_sair BETWEEN 0 AND 90
        ON CONFLICT ON CONSTRAINT carteira_alertas_unico DO NOTHING
        RETURNING vendedor_id, marco
      )
      INSERT INTO _carteira_alertas_novos SELECT n.vendedor_id, 'SAIDA', n.marco, false FROM novos n;
      GET DIAGNOSTICS v_saida = ROW_COUNT;
    END IF;
  END IF;

  -- 3. Notificações (uma por vendedor e uma por gestor, resumindo o que é novo nesta execução)
  INSERT INTO public.notifications (user_id, title, message, type, action_url, metadata)
  SELECT pr.id,
         'Carteira: clientes precisam de atenção',
         concat_ws(' ',
           CASE WHEN sum((n.tipo = 'SAIDA')::int) > 0 THEN
             sum((n.tipo = 'SAIDA')::int) || ' cliente(s) chegaram a um marco de saída da sua carteira'
             || ' (menor prazo: ' || min(n.marco) FILTER (WHERE n.tipo = 'SAIDA') || ' dias).' END,
           CASE WHEN sum((n.tipo = 'PRIMEIRO_CONTATO' AND NOT n.devolvido)::int) > 0 THEN
             sum((n.tipo = 'PRIMEIRO_CONTATO' AND NOT n.devolvido)::int)
             || ' cliente(s) recebido(s) no rodízio sem primeiro contato.' END,
           CASE WHEN sum(n.devolvido::int) > 0 THEN
             sum(n.devolvido::int) || ' cliente(s) voltaram ao gestor por falta de contato.' END),
         'carteira', '/minha-carteira',
         jsonb_build_object('origem', 'carteira_gerar_alertas', 'vendedor_id', n.vendedor_id)
  FROM _carteira_alertas_novos n
  JOIN public.profiles pr ON pr.bitrix_user_id = n.vendedor_id
  GROUP BY pr.id, n.vendedor_id;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  v_notif := v_n;

  INSERT INTO public.notifications (user_id, title, message, type, action_url, metadata)
  SELECT g.user_id,
         'Carteira: primeiro contato atrasado',
         concat_ws(' ',
           CASE WHEN sum((NOT n.devolvido)::int) > 0 THEN
             sum((NOT n.devolvido)::int) || ' cliente(s) recebido(s) no rodízio sem primeiro contato do vendedor.' END,
           CASE WHEN sum(n.devolvido::int) > 0 THEN
             sum(n.devolvido::int) || ' cliente(s) voltaram para você redistribuir.' END),
         'carteira', '/minha-carteira',
         jsonb_build_object('origem', 'carteira_gerar_alertas')
  FROM _carteira_alertas_novos n
  CROSS JOIN (SELECT DISTINCT ur.user_id FROM public.user_roles ur WHERE ur.role::text = 'manager') g
  WHERE n.tipo = 'PRIMEIRO_CONTATO'
  GROUP BY g.user_id;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  v_notif := v_notif + v_n;

  RETURN jsonb_build_object('status', 'success', 'rodizio_trava', v_trava,
    'alertas_saida', v_saida, 'avisos_primeiro_contato', v_aviso,
    'devolvidos_ao_gestor', v_devolvidos, 'notificacoes', v_notif);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_gerar_alertas() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.carteira_gerar_alertas() TO service_role;

-- Lista para as telas: vendedor vê os da própria carteira; gestor/admin veem todos.
-- Saída: clientes que saem em até 90 dias (ou já vencidos, se o rodízio estiver suspenso);
-- primeiro contato: recebidos no rodízio sem interação há 7+ dias.
CREATE OR REPLACE FUNCTION public.carteira_alertas_listar()
RETURNS TABLE (
  tipo text,
  customer_id uuid,
  company_id uuid,
  empresa text,
  vendedor_id integer,
  vendedor_nome text,
  dias integer,
  marco integer,
  data_referencia date,
  rodizio_trava text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  v_vendedor integer := public.fn_usuario_app_id();
  v_gestor boolean := public.fn_eh_gestor_ou_admin();
  v_ids uuid[];
  v_aviso_dias int;
  v_desde date;
  v_trava text := public.fn_rodizio_trava_motivo(true);
BEGIN
  IF auth.uid() IS NULL OR (v_vendedor IS NULL AND NOT v_gestor) THEN
    RETURN;
  END IF;

  SELECT COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS'), '')::int, 7),
         COALESCE(NULLIF(max(valor) FILTER (WHERE chave = 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE'), '')::date, CURRENT_DATE)
    INTO v_aviso_dias, v_desde
    FROM public.config_regras_negocio
    WHERE chave IN ('RODIZIO_SLA_PRIMEIRO_CONTATO_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');
  v_aviso_dias := COALESCE(v_aviso_dias, 7);
  v_desde := COALESCE(v_desde, CURRENT_DATE);

  SELECT array_agg(s.customer_id) INTO v_ids
  FROM public.customer_rotation_state s
  JOIN public.customers c ON c.id = s.customer_id
  WHERE c.vendedor_id IS NOT NULL AND c.deleted_at IS NULL
    AND (v_gestor OR c.vendedor_id = v_vendedor)
    AND s.proxima_rotacao_closer <= CURRENT_DATE + 90;

  RETURN QUERY
  (SELECT 'SAIDA'::text, x.customer_id, x.company_id, co.name, x.vendedor_id, u.name, x.dias_para_sair,
          CASE WHEN x.dias_para_sair <= 15 THEN 15 WHEN x.dias_para_sair <= 30 THEN 30
               WHEN x.dias_para_sair <= 60 THEN 60 ELSE 90 END,
          x.saida_em, x.rodizio_trava
   FROM public.fn_carteira_situacao(COALESCE(v_ids, '{}'::uuid[])) x
   LEFT JOIN public.companies co ON co.id = x.company_id
   LEFT JOIN public.users u ON u.id = x.vendedor_id
   WHERE x.saida_tipo = 'RODIZIO' AND x.dias_para_sair <= 90
   ORDER BY x.dias_para_sair, co.name
   LIMIT 500)
  UNION ALL
  (SELECT 'PRIMEIRO_CONTATO'::text, c.id, c.company_id, co.name, c.vendedor_id, u.name,
          CURRENT_DATE - h.data_inicio, v_aviso_dias, h.data_inicio, v_trava
   FROM public.customer_ownership_history h
   JOIN public.customers c ON c.id = h.customer_id AND c.vendedor_id = h.vendedor_id
   LEFT JOIN public.companies co ON co.id = c.company_id
   LEFT JOIN public.users u ON u.id = c.vendedor_id
   WHERE h.data_fim IS NULL AND c.deleted_at IS NULL
     AND (v_gestor OR c.vendedor_id = v_vendedor)
     AND (h.motivo_entrada = 'RODIZIO' OR h.execucao_id IS NOT NULL)
     AND h.data_inicio >= v_desde
     AND CURRENT_DATE - h.data_inicio >= v_aviso_dias
     AND NOT public.fn_carteira_teve_contato(c.company_id, c.vendedor_id, h.data_inicio)
   ORDER BY h.data_inicio
   LIMIT 500);
END;
$function$;

REVOKE ALL ON FUNCTION public.carteira_alertas_listar() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.carteira_alertas_listar() TO authenticated, service_role;

DO $migration$
BEGIN
  IF to_regnamespace('cron') IS NOT NULL THEN
    PERFORM cron.schedule('singu-carteira-alertas', '40 7 * * *',
      $$SELECT public.carteira_gerar_alertas()$$);
  END IF;
END;
$migration$;

-- DOWN MIGRATION (rollback manual; não roda sozinho)
-- BEGIN;
-- SELECT cron.unschedule('singu-carteira-alertas');
-- DROP FUNCTION IF EXISTS public.carteira_alertas_listar();
-- DROP FUNCTION IF EXISTS public.carteira_gerar_alertas();
-- DROP FUNCTION IF EXISTS public.fn_carteira_teve_contato(uuid, integer, date);
-- DROP TABLE IF EXISTS public.carteira_alertas;
-- DELETE FROM public.config_regras_negocio
--   WHERE chave IN ('RODIZIO_PRIMEIRO_CONTATO_DEVOLVE_DIAS', 'RODIZIO_PRIMEIRO_CONTATO_VIGENTE_DESDE');
-- COMMIT;
