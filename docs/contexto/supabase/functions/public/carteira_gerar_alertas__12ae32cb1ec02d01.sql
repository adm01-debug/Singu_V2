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
$function$
