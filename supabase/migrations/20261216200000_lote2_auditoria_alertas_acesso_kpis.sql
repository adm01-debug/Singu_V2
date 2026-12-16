-- Lote 2 da auditoria do banco de 16/12/2026 (_docs/auditoria-banco-2026-12-16, etapas 16-30, 46-47, 53-54, 171-172).
-- Corrige rotinas e gatilhos que falhavam por coluna ou valor inexistente, restringe escrita de cadastros
-- de configuração a admin, fecha duas leituras amplas demais e volta a atualizar os painéis de KPI.
-- Nada é apagado: nenhuma linha de dado e nenhuma função (a sobrecarga quebrada é renomeada).
BEGIN;

-- ── 1. Avisos dos crons (notifications.type só aceita info|warning|success|error|action_required) ──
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
  INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)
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
         'action_required', 'carteira', '/minha-carteira'
  FROM _carteira_alertas_novos n
  JOIN public.profiles pr ON pr.bitrix_user_id = n.vendedor_id
  GROUP BY pr.id, n.vendedor_id;
  GET DIAGNOSTICS v_n = ROW_COUNT;
  v_notif := v_n;

  INSERT INTO public.notifications (user_id, title, message, type, entity_type, action_url)
  SELECT g.user_id,
         'Carteira: primeiro contato atrasado',
         concat_ws(' ',
           CASE WHEN sum((NOT n.devolvido)::int) > 0 THEN
             sum((NOT n.devolvido)::int) || ' cliente(s) recebido(s) no rodízio sem primeiro contato do vendedor.' END,
           CASE WHEN sum(n.devolvido::int) > 0 THEN
             sum(n.devolvido::int) || ' cliente(s) voltaram para você redistribuir.' END),
         'action_required', 'carteira', '/minha-carteira'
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

CREATE OR REPLACE FUNCTION public.generate_daily_alerts()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_alerts jsonb := '[]'::jsonb;
  v_user RECORD;
  v_count int;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  -- Para cada usuário ativo
  FOR v_user IN SELECT id, COALESCE(full_name, email) as nome FROM profiles WHERE is_active = true
  LOOP
    -- Alerta: Follow-ups atrasados
    SELECT COUNT(*) INTO v_count
    FROM interactions i
    JOIN companies c ON c.id = i.company_id
    WHERE c.user_id = v_user.id
      AND i.follow_up_date < CURRENT_DATE
      AND COALESCE(i.followup_concluido, false) = false;

    IF v_count > 0 THEN
      INSERT INTO notifications (user_id, type, title, message, entity_type)
      SELECT v_user.id, 'warning', 'Follow-ups Atrasados',
        'Você tem ' || v_count || ' follow-ups atrasados. Regularize hoje!',
        'interaction'
      WHERE NOT EXISTS (
        SELECT 1 FROM notifications n
        WHERE n.user_id = v_user.id
          AND n.title = 'Follow-ups Atrasados'
          AND n.created_at >= date_trunc('day', now())
      )
      ON CONFLICT DO NOTHING;
    END IF;

    -- Alerta: Tarefas vencidas
    SELECT COUNT(*) INTO v_count
    FROM tasks
    WHERE user_id = v_user.id
      AND due_date < CURRENT_DATE
      AND status = 'pending';

    IF v_count > 0 THEN
      INSERT INTO notifications (user_id, type, title, message, entity_type)
      SELECT v_user.id, 'warning', 'Tarefas Vencidas',
        'Você tem ' || v_count || ' tarefas vencidas. Revise suas prioridades!',
        'task'
      WHERE NOT EXISTS (
        SELECT 1 FROM notifications n
        WHERE n.user_id = v_user.id
          AND n.title = 'Tarefas Vencidas'
          AND n.created_at >= date_trunc('day', now())
      )
      ON CONFLICT DO NOTHING;
    END IF;

    -- Alerta: Deals parados (sem atualização há 7+ dias)
    SELECT COUNT(*) INTO v_count
    FROM deals d
    WHERE d.user_id = v_user.id
      AND d.status NOT IN ('ganho', 'perdido', 'arquivado')
      AND d.updated_at < NOW() - INTERVAL '7 days';

    IF v_count > 0 THEN
      INSERT INTO notifications (user_id, type, title, message, entity_type)
      SELECT v_user.id, 'info', 'Deals Parados',
        v_count || ' deals sem movimentação há mais de 7 dias.',
        'deal'
      WHERE NOT EXISTS (
        SELECT 1 FROM notifications n
        WHERE n.user_id = v_user.id
          AND n.title = 'Deals Parados'
          AND n.created_at >= date_trunc('day', now())
      )
      ON CONFLICT DO NOTHING;
    END IF;

    v_alerts := v_alerts || jsonb_build_object('user_id', v_user.id, 'nome', v_user.nome);
  END LOOP;

  RETURN jsonb_build_object('users_processed', jsonb_array_length(v_alerts), 'generated_at', NOW());
END;
$function$;

CREATE OR REPLACE FUNCTION public.generate_auto_alerts()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  alerts_created int := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  -- Alerta: Clientes VIP sem interação há 60+ dias
  -- alerts.user_id é obrigatório: o alerta vai para o vendedor da carteira (customers.vendedor_id ->
  -- profiles.bitrix_user_id). Cliente sem vendedor com login não gera alerta (fica com o gestor pela carteira).
  INSERT INTO alerts (user_id, company_id, contact_id, type, priority, title, message)
  SELECT DISTINCT ON (cu.company_id) p.id, cu.company_id, NULL, 'churn_risk', 'high',
    'Cliente VIP sem interação',
    'Cliente VIP sem interação há mais de 60 dias. Valor total: R$ ' || COALESCE(cu.valor_total_compras, 0)::text
  FROM customers cu
  JOIN profiles p ON p.bitrix_user_id = cu.vendedor_id AND p.is_active IS TRUE
  WHERE cu.ja_comprou = true
  AND cu.cliente_ativado = true
  AND cu.valor_total_compras > 5000
  AND cu.deleted_at IS NULL
  AND cu.company_id IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM interactions i WHERE i.company_id = cu.company_id AND i.created_at >= now() - interval '60 days'
  )
  AND NOT EXISTS (
    SELECT 1 FROM alerts a WHERE a.company_id = cu.company_id AND a.type = 'churn_risk' AND a.created_at >= now() - interval '7 days'
  )
  ORDER BY cu.company_id, p.created_at;

  GET DIAGNOSTICS alerts_created = ROW_COUNT;
  
  SELECT jsonb_build_object(
    'timestamp', now(),
    'alerts_created', alerts_created,
    'message', 'Alertas automáticos gerados com sucesso'
  ) INTO result;
  
  RETURN result;
END;
$function$;


-- ── 2. Cadastro pendente vindo do Zapp: full_name é coluna gerada; phone_type, status e prioridade da
--       tarefa passam a usar os valores aceitos pelo banco (enum phone_type e CHECKs de tasks) ──
CREATE OR REPLACE FUNCTION public.sync_interaction_from_zapp(p_phone text, p_channel text DEFAULT 'whatsapp'::text, p_direction text DEFAULT 'inbound'::text, p_assunto text DEFAULT NULL::text, p_resumo text DEFAULT NULL::text, p_conteudo text DEFAULT NULL::text, p_sentiment text DEFAULT 'neutral'::text, p_message_count integer DEFAULT 0, p_duration_seconds integer DEFAULT NULL::integer, p_agent_name text DEFAULT NULL::text, p_zapp_conversation_id text DEFAULT NULL::text, p_contact_name text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_clean TEXT;
  v_contact_id UUID;
  v_company_id UUID;
  v_interaction_id UUID;
  v_new_score INT;
  v_rfm_result JSONB;
  v_phone_key TEXT;
  v_key_matches INT;
  v_candidates UUID[];
  v_ambiguous BOOLEAN := false;
  v_pending BOOLEAN := false;
  v_responsavel UUID;
  v_nome TEXT;
  v_task_id UUID;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;
  v_clean := regexp_replace(p_phone, '[^0-9]', '', 'g');
  IF length(v_clean) >= 12 AND v_clean LIKE '55%' THEN
    v_clean := substring(v_clean FROM 3);
  END IF;

  -- Repeticao da mesma conversa: ja guardada, nao duplica e nao e erro final.
  IF p_zapp_conversation_id IS NOT NULL THEN
    IF EXISTS (
      SELECT 1 FROM interactions WHERE external_id = p_zapp_conversation_id AND source_system = 'zapp-web'
    ) THEN
      RETURN jsonb_build_object('synced', false, 'reason', 'duplicate', 'external_id', p_zapp_conversation_id);
    END IF;
  END IF;

  SELECT cp.contact_id INTO v_contact_id
  FROM contact_phones cp
  JOIN contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
  WHERE cp.numero_normalizado = v_clean OR cp.numero_e164 = '+55' || v_clean OR cp.numero = v_clean
  LIMIT 1;

  IF v_contact_id IS NULL THEN
    SELECT cph.company_id INTO v_company_id
    FROM company_phones cph
    WHERE cph.numero_normalizado = v_clean OR cph.numero_e164 = '+55' || v_clean OR cph.numero = v_clean
    LIMIT 1;
    IF v_company_id IS NOT NULL THEN
      SELECT c.id INTO v_contact_id
      FROM contacts c WHERE c.company_id = v_company_id AND c.deleted_at IS NULL
      ORDER BY c.created_at ASC LIMIT 1;
    END IF;
  ELSE
    SELECT c.company_id INTO v_company_id
    FROM contacts c WHERE c.id = v_contact_id;
  END IF;

  -- Telefone sem o nono digito (ou com ele, quando o Singu guardou sem): casa
  -- pela chave DDD + 8 ultimos digitos, so quando ela aponta para UM contato.
  IF v_contact_id IS NULL THEN
    v_phone_key := public.whatsapp_phone_key(p_phone);
    IF v_phone_key IS NOT NULL THEN
      SELECT count(DISTINCT cp.contact_id), array_agg(DISTINCT cp.contact_id)
      INTO v_key_matches, v_candidates
      FROM contact_phones cp
      JOIN contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
      WHERE public.whatsapp_phone_key(cp.numero_normalizado) = v_phone_key;
      IF v_key_matches = 1 THEN
        v_contact_id := v_candidates[1];
        SELECT c.company_id INTO v_company_id
        FROM contacts c WHERE c.id = v_contact_id;
      ELSE
        v_contact_id := NULL;
        v_ambiguous := v_key_matches > 1;
      END IF;
    END IF;
  END IF;

  -- Nenhum contato: cadastro pendente. A interacao fica guardada e a juncao
  -- com um cliente existente vira tarefa para a pessoa responsavel.
  IF v_contact_id IS NULL THEN
    SELECT p.id INTO v_responsavel
    FROM profiles p
    WHERE p.is_active IS TRUE
      AND EXISTS (SELECT 1 FROM user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
    ORDER BY p.created_at ASC NULLS LAST
    LIMIT 1;

    IF v_responsavel IS NULL THEN
      SELECT p.id INTO v_responsavel
      FROM profiles p
      WHERE p.is_active IS TRUE
      ORDER BY p.created_at ASC NULLS LAST
      LIMIT 1;
    END IF;

    IF v_responsavel IS NULL THEN
      -- Motivo RECUPERAVEL: o Zapp retenta quando houver responsavel ativo.
      RETURN jsonb_build_object(
        'synced', false,
        'reason', 'contact_pending',
        'recoverable', true,
        'contact_pending', true,
        'phone', p_phone
      );
    END IF;

    v_nome := NULLIF(btrim(COALESCE(p_contact_name, '')), '');

    INSERT INTO contacts (
      user_id, first_name, last_name, source, tags, notes,
      relationship_score, last_interaction_at
    ) VALUES (
      v_responsavel,
      COALESCE(v_nome, 'Contato Zapp'),
      '',
      'WHATSAPP',
      ARRAY['cadastro_pendente'],
      LEFT('Cadastro pendente criado pela conversa encerrada no Zapp (WhatsApp). '
        || 'Telefone: +55' || v_clean
        || '. Triagem: juntar com o cliente existente (merge) ou completar o cadastro.', 1000),
      0,
      NOW()
    )
    RETURNING id INTO v_contact_id;

    INSERT INTO contact_phones (
      contact_id, numero, numero_normalizado, numero_e164,
      is_primary, is_whatsapp, is_verified, fonte, phone_type, observacao
    ) VALUES (
      v_contact_id,
      v_clean,
      v_clean,
      '+55' || v_clean,
      true,
      true,
      false,
      'zapp',
      'celular_corporativo',
      'Criado automaticamente pelo sync do Zapp em ' || NOW()::date
    )
    ON CONFLICT DO NOTHING;

    INSERT INTO tasks (
      user_id, contact_id, title, description, status, priority, task_type, due_date
    ) VALUES (
      v_responsavel,
      v_contact_id,
      'Cadastro pendente: ' || COALESCE(v_nome, '+55' || v_clean),
      LEFT('Conversa do WhatsApp encerrada no Zapp chegou para um telefone que nao existia no Singu. '
        || 'Telefone: +55' || v_clean
        || CASE WHEN v_ambiguous
             THEN '. ATENCAO: a chave canonica do numero casa com mais de um contato (' || array_to_string(v_candidates, ', ')
               || '); decidir com qual juntar.'
             ELSE '' END
        || CASE WHEN p_zapp_conversation_id IS NOT NULL
             THEN '. Conversa Zapp: ' || p_zapp_conversation_id ELSE '' END
        || '. Fazer: juntar com o cliente existente ou completar o cadastro.', 2000),
      'pending',
      CASE WHEN v_ambiguous THEN 'high' ELSE 'medium' END,
      'todo',
      CURRENT_DATE + 2
    )
    RETURNING id INTO v_task_id;

    v_pending := true;
  END IF;

  INSERT INTO interactions (
    contact_id, company_id, channel, direction, status,
    assunto, resumo, conteudo, sentiment,
    data_interacao, duracao_segundos,
    external_id, source_system,
    type, title, content,
    metadata
  ) VALUES (
    v_contact_id, v_company_id, p_channel, p_direction, 'concluido',
    COALESCE(p_assunto, 'Conversa via WhatsApp'),
    p_resumo, p_conteudo, p_sentiment,
    NOW(), p_duration_seconds,
    p_zapp_conversation_id, 'zapp-web',
    p_channel, COALESCE(p_assunto, 'Conversa WhatsApp'), p_conteudo,
    jsonb_build_object(
      'message_count', p_message_count,
      'agent_name', p_agent_name,
      'synced_at', NOW(),
      'contact_pending', v_pending,
      'ambiguous_phone', v_ambiguous,
      'phone', p_phone,
      'contact_name', p_contact_name,
      'triage_task_id', v_task_id
    )
  )
  RETURNING id INTO v_interaction_id;

  -- Recalculate relationship score
  BEGIN
    v_new_score := calculate_relationship_score(v_contact_id);
    UPDATE contacts SET relationship_score = v_new_score, updated_at = NOW()
    WHERE id = v_contact_id;
  EXCEPTION WHEN OTHERS THEN v_new_score := NULL;
  END;

  -- Recalculate RFM if company exists
  IF v_company_id IS NOT NULL THEN
    BEGIN
      v_rfm_result := recalculate_rfm_for_company(v_company_id);
    EXCEPTION WHEN OTHERS THEN v_rfm_result := NULL;
    END;
  END IF;

  RETURN jsonb_build_object(
    'synced', true,
    'interaction_id', v_interaction_id,
    'contact_id', v_contact_id,
    'company_id', v_company_id,
    'new_relationship_score', v_new_score,
    'rfm_update', v_rfm_result,
    'contact_pending', v_pending,
    'triage_task_id', v_task_id
  );
END;
$function$;


-- ── 3. Histórico de lead: a tabela estava no esquema arquivado e o gatilho de leads falhava ──
-- Na produção a tabela existe em _dormant (criada fora das migrations); em banco novo ela não existe.
DO $mv$
BEGIN
  IF to_regclass('public.lead_history') IS NULL AND to_regclass('_dormant.lead_history') IS NOT NULL THEN
    ALTER TABLE _dormant.lead_history SET SCHEMA public;
  END IF;
END $mv$;
CREATE TABLE IF NOT EXISTS public.lead_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lead_id uuid NOT NULL REFERENCES public.leads(id) ON DELETE CASCADE,
  campo character varying(100) NOT NULL,
  valor_anterior text,
  valor_novo text,
  stage_anterior_id uuid REFERENCES public.pipeline_stages(id),
  stage_novo_id uuid REFERENCES public.pipeline_stages(id),
  changed_by uuid,
  changed_at timestamp with time zone DEFAULT now(),
  observacao text
);
DROP POLICY IF EXISTS dormant_deny_all_lead_history ON public.lead_history;
ALTER TABLE public.lead_history ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.lead_history FROM anon, authenticated;
GRANT SELECT, INSERT ON public.lead_history TO authenticated;
GRANT ALL ON public.lead_history TO service_role;
DROP POLICY IF EXISTS lead_history_select ON public.lead_history;
CREATE POLICY lead_history_select ON public.lead_history FOR SELECT TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.leads l
            WHERE l.id = lead_history.lead_id
              AND (l.owner_id = (SELECT auth.uid()) OR l.created_by_id = (SELECT auth.uid())))
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  );
-- o gatilho roda como quem altera o lead (INVOKER, sem DEFINER novo): grava só histórico de lead
-- que o próprio usuário pode alterar (mesma regra de public.leads) ou admin
DROP POLICY IF EXISTS lead_history_insert ON public.lead_history;
CREATE POLICY lead_history_insert ON public.lead_history FOR INSERT TO authenticated
  WITH CHECK (
    EXISTS (SELECT 1 FROM public.leads l
            WHERE l.id = lead_history.lead_id
              AND (l.owner_id = (SELECT auth.uid()) OR l.created_by_id = (SELECT auth.uid())))
    OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role))
  );
CREATE INDEX IF NOT EXISTS idx_lead_history_lead_id ON public.lead_history (lead_id);
CREATE OR REPLACE FUNCTION public.registrar_lead_history()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    IF OLD.stage_id IS DISTINCT FROM NEW.stage_id THEN
        INSERT INTO public.lead_history (lead_id, campo, valor_anterior, valor_novo, stage_anterior_id, stage_novo_id, changed_by)
        VALUES (NEW.id, 'stage_id', OLD.stage_id::TEXT, NEW.stage_id::TEXT, OLD.stage_id, NEW.stage_id, auth.uid());
    END IF;
    
    IF OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO public.lead_history (lead_id, campo, valor_anterior, valor_novo, changed_by)
        VALUES (NEW.id, 'status', OLD.status::TEXT, NEW.status::TEXT, auth.uid());
    END IF;
    
    IF OLD.owner_id IS DISTINCT FROM NEW.owner_id THEN
        INSERT INTO public.lead_history (lead_id, campo, valor_anterior, valor_novo, changed_by)
        VALUES (NEW.id, 'owner_id', OLD.owner_id::TEXT, NEW.owner_id::TEXT, auth.uid());
    END IF;
    
    RETURN NEW;
END;
$function$;


-- ── 4. create_notification: duas sobrecargas casavam com os mesmos argumentos nomeados (a API não
--       escolhe). A de 9 argumentos grava colunas que não existem; fica preservada com outro nome. ──
DO $rn$
BEGIN
  IF to_regprocedure('public.create_notification(uuid,character varying,character varying,text,character varying,uuid,text,character varying,jsonb)') IS NOT NULL THEN
    ALTER FUNCTION public.create_notification(uuid, character varying, character varying, text, character varying, uuid, text, character varying, jsonb)
      RENAME TO create_notification_legado;
  END IF;
END $rn$;
REVOKE EXECUTE ON FUNCTION public.create_notification_legado(uuid, character varying, character varying, text, character varying, uuid, text, character varying, jsonb) FROM PUBLIC, anon, authenticated;
-- A versão em uso (7 argumentos) existia só na produção, criada fora das migrations: passa a constar do
-- repositório com o mesmo corpo (na produção é idempotente).
CREATE OR REPLACE FUNCTION public.create_notification(p_user_id uuid, p_type text, p_title text, p_message text DEFAULT NULL::text, p_entity_type text DEFAULT NULL::text, p_entity_id uuid DEFAULT NULL::uuid, p_action_url text DEFAULT NULL::text)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO notifications (user_id, type, title, message, entity_type, entity_id, action_url)
  VALUES (p_user_id, p_type, p_title, p_message, p_entity_type, p_entity_id, p_action_url)
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$;
REVOKE EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text, text, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_notification(uuid, text, text, text, text, uuid, text) TO authenticated, service_role;

-- ── 5. Leituras amplas demais ──
-- activity_feed: cada um vê o próprio; gestor e admin veem todos.
DROP POLICY IF EXISTS activity_feed_read_authenticated ON public.activity_feed;
DROP POLICY IF EXISTS activity_feed_gestor_select ON public.activity_feed;
CREATE POLICY activity_feed_gestor_select ON public.activity_feed FOR SELECT TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'manager'::public.app_role)));
-- telefone -> contato do histórico do Zapp: só quem enxerga o contato.
DROP POLICY IF EXISTS phone_to_contact_select ON zapp_history.phone_to_contact;
CREATE POLICY phone_to_contact_select ON zapp_history.phone_to_contact FOR SELECT TO authenticated
  USING (zapp_history.user_can_access_contact(contact_id));

-- ── 6. Cadastros de configuração: leitura para logados, escrita só admin ──
DROP POLICY IF EXISTS commission_rules_all ON public.commission_rules;
DROP POLICY IF EXISTS coop_sistemas_all ON public.coop_sistemas;
DROP POLICY IF EXISTS sales_cadences_all ON public.sales_cadences;
DROP POLICY IF EXISTS sla_rules_all ON public.sla_rules;

DROP POLICY IF EXISTS grupos_economicos_all ON public.grupos_economicos;
DROP POLICY IF EXISTS grupos_economicos_read_authenticated ON public.grupos_economicos;
DROP POLICY IF EXISTS grupos_economicos_admin_all ON public.grupos_economicos;
CREATE POLICY grupos_economicos_read_authenticated ON public.grupos_economicos FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) IS NOT NULL);
CREATE POLICY grupos_economicos_admin_all ON public.grupos_economicos FOR ALL TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)))
  WITH CHECK ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

DROP POLICY IF EXISTS products_all ON public.products;
DROP POLICY IF EXISTS products_read_authenticated ON public.products;
DROP POLICY IF EXISTS products_admin_all ON public.products;
CREATE POLICY products_read_authenticated ON public.products FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) IS NOT NULL);
CREATE POLICY products_admin_all ON public.products FOR ALL TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)))
  WITH CHECK ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

DROP POLICY IF EXISTS smart_segments_all ON public.smart_segments;
DROP POLICY IF EXISTS smart_segments_read_authenticated ON public.smart_segments;
DROP POLICY IF EXISTS smart_segments_owner_or_admin ON public.smart_segments;
CREATE POLICY smart_segments_read_authenticated ON public.smart_segments FOR SELECT TO authenticated
  USING ((SELECT auth.uid()) IS NOT NULL);
CREATE POLICY smart_segments_owner_or_admin ON public.smart_segments FOR ALL TO authenticated
  USING (created_by = (SELECT auth.uid()) OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)))
  WITH CHECK (created_by = (SELECT auth.uid()) OR (SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

DROP POLICY IF EXISTS embedding_configs_insert ON public.embedding_configs;
DROP POLICY IF EXISTS embedding_configs_update ON public.embedding_configs;
DROP POLICY IF EXISTS embedding_configs_delete ON public.embedding_configs;
DROP POLICY IF EXISTS embedding_configs_admin_all ON public.embedding_configs;
CREATE POLICY embedding_configs_admin_all ON public.embedding_configs FOR ALL TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)))
  WITH CHECK ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

DROP POLICY IF EXISTS trigger_types_insert ON public.trigger_types;
DROP POLICY IF EXISTS trigger_types_update ON public.trigger_types;
DROP POLICY IF EXISTS trigger_types_delete ON public.trigger_types;
DROP POLICY IF EXISTS trigger_types_admin_all ON public.trigger_types;
CREATE POLICY trigger_types_admin_all ON public.trigger_types FOR ALL TO authenticated
  USING ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)))
  WITH CHECK ((SELECT public.has_role((SELECT auth.uid()), 'admin'::public.app_role)));

-- ── 7. Views de avisos liam a tabela arquivada (vazia); passam a ler public.notifications ──
CREATE OR REPLACE VIEW public.vw_pending_notifications WITH (security_invoker = true) AS
 SELECT n.id,
    n.user_id,
    n.type::character varying(50) AS notification_type,
    'normal'::character varying(50) AS category,
    CASE n.type WHEN 'error' THEN 1 WHEN 'action_required' THEN 2 WHEN 'warning' THEN 3 ELSE 5 END AS priority,
    n.title::character varying(255) AS title,
    n.message,
    NULL::character varying(50) AS icon,
    CASE WHEN n.entity_type = 'contact' THEN n.entity_id END AS contact_id,
    COALESCE(c.full_name, (c.first_name || ' '::text) || c.last_name) AS contact_name,
    CASE WHEN n.entity_type = 'company' THEN n.entity_id END AS company_id,
    COALESCE(co.nome_crm, co.razao_social) AS company_name,
    n.action_url,
    NULL::character varying(100) AS action_label,
    n.created_at AS scheduled_for,
    n.created_at,
    EXTRACT(epoch FROM now() - n.created_at) / 3600::numeric AS hours_ago,
    CASE n.type WHEN 'error' THEN '🔴'::text WHEN 'action_required' THEN '🟠'::text ELSE '🔵'::text END AS priority_icon,
    CASE n.type
      WHEN 'warning' THEN '⚠️ Alerta'::text
      WHEN 'action_required' THEN '🎯 Ação necessária'::text
      WHEN 'error' THEN '🚨 Erro'::text
      WHEN 'success' THEN '✅ Concluído'::text
      ELSE '📌 Aviso'::text
    END AS type_label
   FROM public.notifications n
     LEFT JOIN public.contacts c ON n.entity_type = 'contact' AND c.id = n.entity_id
     LEFT JOIN public.companies co ON n.entity_type = 'company' AND co.id = n.entity_id
  WHERE COALESCE(n.is_read, false) = false
  ORDER BY 5, n.created_at DESC;

CREATE OR REPLACE VIEW public.vw_notification_dashboard WITH (security_invoker = true) AS
 SELECT p.id AS user_id,
    p.email,
    ( SELECT count(*) FROM public.notifications n
       WHERE n.user_id = p.id AND COALESCE(n.is_read, false) = false) AS unread_notifications,
    ( SELECT count(*) FROM public.notifications n
       WHERE n.user_id = p.id AND COALESCE(n.is_read, false) = false
         AND n.type = ANY (ARRAY['error'::text, 'action_required'::text])) AS urgent_notifications,
    ( SELECT count(*) FROM public.smart_reminders sr
       WHERE sr.user_id = p.id AND sr.status::text = 'pending'::text AND date(sr.remind_at) = CURRENT_DATE) AS todays_reminders,
    ( SELECT count(*) FROM public.smart_reminders sr
       WHERE sr.user_id = p.id AND sr.status::text = 'pending'::text AND sr.remind_at < now()) AS overdue_reminders,
    ( SELECT count(*) FROM public.inactivity_alerts ia
         JOIN public.contacts c ON ia.contact_id = c.id
       WHERE ia.status::text = 'active'::text) AS active_alerts,
    ( SELECT max(n.created_at) FROM public.notifications n WHERE n.user_id = p.id) AS last_notification,
    ( SELECT max(dh.sent_at) FROM public.digest_history dh WHERE dh.user_id = p.id) AS last_digest,
    ns.email_enabled,
    ns.push_enabled,
    ns.daily_digest_enabled,
    ns.weekly_digest_enabled
   FROM public.profiles p
     LEFT JOIN public.notification_settings ns ON p.id = ns.user_id;

-- views lidas pela edge external-data como somente leitura
REVOKE INSERT, UPDATE, DELETE, TRUNCATE ON public.vw_pending_notifications, public.vw_notification_dashboard FROM anon, authenticated;
REVOKE ALL ON public.vw_pending_notifications, public.vw_notification_dashboard FROM anon;
GRANT SELECT ON public.vw_pending_notifications, public.vw_notification_dashboard TO authenticated, service_role;

-- ── 8. Painéis de KPI: as matviews existiam sem nenhuma rotina de atualização ──
REVOKE EXECUTE ON FUNCTION public.refresh_daily_kpis() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.refresh_daily_stats() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON reporting.mv_daily_stats FROM anon;
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, MAINTAIN ON reporting.mv_daily_stats FROM authenticated;
SELECT cron.schedule('singu-reporting-kpis-diario', '50 3 * * *',
  'SELECT public.refresh_daily_kpis(); SELECT public.refresh_daily_stats();');
-- carga imediata (CONCURRENTLY exige matview populada e índice único; em banco novo ela nasce vazia e sem índice)
DO $kpi$
BEGIN
  IF (SELECT ispopulated FROM pg_matviews WHERE schemaname = 'reporting' AND matviewname = 'mv_daily_kpis')
     AND EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = 'reporting.mv_daily_kpis'::regclass AND i.indisunique AND i.indpred IS NULL) THEN
    PERFORM public.refresh_daily_kpis();
  ELSE
    REFRESH MATERIALIZED VIEW reporting.mv_daily_kpis;
  END IF;
  IF (SELECT ispopulated FROM pg_matviews WHERE schemaname = 'reporting' AND matviewname = 'mv_daily_stats')
     AND EXISTS (SELECT 1 FROM pg_index i WHERE i.indrelid = 'reporting.mv_daily_stats'::regclass AND i.indisunique AND i.indpred IS NULL) THEN
    PERFORM public.refresh_daily_stats();
  ELSE
    REFRESH MATERIALIZED VIEW reporting.mv_daily_stats;
  END IF;
END $kpi$;

COMMIT;

-- DOWN MIGRATION (Rollback) — restaura o comportamento anterior; não remove dados.
/*
BEGIN;
SELECT cron.unschedule('singu-reporting-kpis-diario');
ALTER FUNCTION public.create_notification_legado(uuid, character varying, character varying, text, character varying, uuid, text, character varying, jsonb) RENAME TO create_notification;
CREATE POLICY activity_feed_read_authenticated ON public.activity_feed FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS activity_feed_gestor_select ON public.activity_feed;
DROP POLICY IF EXISTS phone_to_contact_select ON zapp_history.phone_to_contact;
CREATE POLICY phone_to_contact_select ON zapp_history.phone_to_contact FOR SELECT TO authenticated USING (true);
-- funções, views e policies de configuração: reaplicar as definições de 20261216190000 e anteriores.
-- lead_history: ALTER TABLE public.lead_history SET SCHEMA _dormant; (perde o histórico gravado em public — evitar)
COMMIT;
*/
