-- O cartao "Pendencias e resumos salvos" (ResumoOperacionalCard, montado em
-- OverviewTab) chama get_notification_summary e generate_daily_digest. As duas
-- respondem 42501 em producao porque `authenticated` NAO tem EXECUTE nelas
-- (verificado: has_function_privilege('authenticated', oid, 'EXECUTE') = false
-- nas quatro funcoes de 20261209160000).
--
-- A migration original nunca foi aplicada (fora do ledger). Este arquivo carrega o
-- mesmo conteudo, para o cartao sair do "ainda nao liberado no banco".

-- Conserta as quatro funcoes que falham com 42703 em producao e por isso nunca tiveram chamador.
--
-- ESTADO: escrita na branch, NAO APLICADA em producao. Decisao do dono (DDL/grant em producao).
--
-- Como foram encontradas (pg_proc + information_schema, 2026-12-09): das 14 funcoes de public sem
-- nenhum chamador em src/, supabase/functions/, outra funcao ou cron.job, exatamente 4 nao tem
-- EXECUTE para `authenticated` -- e sao exatamente as 4 que citam colunas que nao existem. Nao e
-- coincidencia: a funcao quebrou, ninguem conseguiu usar, o grant nunca veio. Liberar o grant sem
-- consertar o corpo so troca 42501 por 42703.
--
-- 1) suggest_triggers_for_contact(uuid, varchar)
--    Comprovado: `select * from suggest_triggers_for_contact(...)` -> 42703
--    "column tul.trigger_type_id does not exist".
--    Cita 5 colunas inexistentes: trigger_usage_log.trigger_type_id/.used_at/.was_effective e
--    contact_trigger_preferences.trigger_type_id/.preference_score. Tambem le
--    trigger_types.example_application, que nao existe.
--    Colunas reais: trigger_usage_log(trigger_code, created_at, response_received,
--    led_to_conversion) e contact_trigger_preferences(effective_triggers, avoid_triggers,
--    preferred_intensity).
--    A correcao usa o catalogo como ele foi desenhado: trigger_types.effective_for_disc /
--    .avoid_for_disc (arrays por perfil DISC) no lugar da lista de nomes em portugues escrita no
--    corpo antigo ('Escassez', 'Urgencia', ...), que so acertaria se o cadastro usasse exatamente
--    esses nomes. As 18 linhas ativas de trigger_types estao semeadas com name_pt, description_pt,
--    examples_pt e effective_for_disc preenchidos.
--    Tambem passa a chamar assert_contact_access, como as outras funcoes por contato ja fazem.
--
-- 2) get_notification_summary(uuid)
--    Comprovado: `select * from get_notification_summary(...)` -> 42703
--    "column \"is_dismissed\" does not exist".
--    notifications tem (id, user_id, type, title, message, entity_type, entity_id, action_url,
--    is_read, read_at, created_at): nao tem is_dismissed nem category.
--    total_unread passa a contar is_read = false. urgent_count nao tem equivalente em
--    notifications; conta lembretes pendentes de prioridade alta (reminders.priority in
--    ('alta','urgente')). Os outros quatro numeros tambem saem de `reminders` e de `alerts`
--    do proprio usuario: a versao em producao contava `smart_reminders`, que o app nunca
--    escreve, e `inactivity_alerts` sem filtro de usuario.
--
-- 3) generate_daily_digest(uuid)
--    Comprovado: `select generate_daily_digest(...)` -> 42703 "column \"created_by\" does not
--    exist" (hint do Postgres: "Perhaps you meant to reference the column contacts.created_at").
--    contacts nao tem created_by; o dono do contato e contacts.user_id. interactions.created_by
--    existe e continua como estava. O erro acontece no segundo SELECT, antes do INSERT, por isso
--    a funcao nunca gravou nada em digest_history.
--
-- 4) run_custom_report(uuid)
--    Cita companies.segment, companies.state e contacts.mobile -- nenhuma existe. Os equivalentes
--    reais sao companies.ramo_atividade, company_addresses.estado (endereco principal) e
--    contact_phones.numero. Nao foi executada em producao porque custom_reports esta vazia e a
--    funcao sai antes com 'Report not found'; o defeito e por ausencia de coluna no catalogo.
--    A guarda que recusa chamador autenticado ("reserved for the service role") e MANTIDA: a porta
--    desta funcao e service_role/cron, nao GRANT.
--
-- Trabalho herdado: a migration 20261127001000_legado_funcoes_colunas_corrigidas.sql, linhas 18-21,
-- deixou esta pendencia por escrito -- "`suggest_triggers_for_contact` NAO entra aqui: foi escrita
-- para outro modelo de dados (chaves uuid em `trigger_usage_log`/`contact_trigger_preferences`)
-- enquanto o schema atual usa codigos -- exige reescrita de regra, nao ajuste de coluna." E a
-- reescrita de regra que falta: e o item 1 desta migration.
--
-- Seguranca (conferida em pg_proc, pg_policies e information_schema.role_table_grants em 2026-12-09):
-- as quatro sao SECURITY INVOKER, portanto o RLS continua valendo para quem chamar. As 15 tabelas
-- envolvidas tem privilegio de tabela para `authenticated` E policy para `authenticated`
-- (digest_history: ALL com USING/CHECK `user_id = auth.uid()`; trigger_types: SELECT para qualquer
-- autenticado). Ou seja, o grant entrega funcao que funciona, nao funcao que devolve vazio ou 42501.
-- O escopo por dono vem de assert_self_user_id/assert_contact_access por dentro + RLS por fora.
--
-- Grants: as tres primeiras ganham EXECUTE para `authenticated` (todas tem assert_self_user_id ou
-- assert_contact_access por dentro, e as tabelas que leem tem RLS dona-escopado). run_custom_report
-- NAO ganha grant, de proposito. `anon` nao ganha nada.
--
-- Idempotente: CREATE OR REPLACE mantem a assinatura e o tipo de retorno de cada funcao; repetir
-- GRANT nao tem efeito.
--
-- Rollback: as definicoes antigas estao no historico do banco; nenhuma das quatro tem corpo
-- versionado em supabase/migrations antes desta migration para 3 delas (generate_daily_digest e
-- get_notification_summary tem; suggest_triggers_for_contact e run_custom_report nao).

-- ─────────────── 1) suggest_triggers_for_contact ───────────────

CREATE OR REPLACE FUNCTION public.suggest_triggers_for_contact(
  p_contact_id uuid,
  p_context character varying DEFAULT NULL
)
RETURNS TABLE(
  trigger_type_id uuid,
  trigger_name character varying,
  trigger_description text,
  effectiveness_score numeric,
  times_used integer,
  last_used timestamp with time zone,
  recommendation_reason text,
  example_application text,
  suggested_template_id uuid
)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_disc text;
BEGIN
  PERFORM public.assert_contact_access(p_contact_id);

  SELECT da.primary_profile INTO v_disc
  FROM disc_assessments da
  WHERE da.contact_id = p_contact_id
    AND (da.is_current = true OR da.is_current IS NULL)
  ORDER BY da.created_at DESC
  LIMIT 1;

  RETURN QUERY
  WITH uso AS (
    SELECT tul.trigger_code AS codigo,
           COUNT(*)::integer AS vezes,
           MAX(tul.created_at) AS ultima,
           AVG(CASE
                 WHEN tul.led_to_conversion THEN 100
                 WHEN tul.response_received THEN 60
                 ELSE 0
               END) AS efetividade
    FROM trigger_usage_log tul
    WHERE tul.contact_id = p_contact_id
    GROUP BY tul.trigger_code
  ),
  pref AS (
    SELECT ctp.effective_triggers, ctp.avoid_triggers
    FROM contact_trigger_preferences ctp
    WHERE ctp.contact_id = p_contact_id
    LIMIT 1
  )
  SELECT
    tt.id,
    COALESCE(tt.name_pt, tt.name)::character varying,
    COALESCE(tt.description_pt, tt.description),
    ROUND(
      COALESCE(
        uso.efetividade,
        CASE
          WHEN tt.code = ANY (COALESCE(pref.effective_triggers, '{}'::text[])) THEN 75
          WHEN tt.code = ANY (COALESCE(pref.avoid_triggers, '{}'::text[])) THEN 10
          ELSE 50
        END
      )::numeric, 2),
    COALESCE(uso.vezes, 0),
    uso.ultima,
    CASE
      WHEN uso.efetividade > 70 THEN 'Alta efetividade com este contato'
      WHEN tt.code = ANY (COALESCE(pref.effective_triggers, '{}'::text[]))
        THEN 'Preferência registrada para este contato'
      WHEN tt.code = ANY (COALESCE(pref.avoid_triggers, '{}'::text[]))
        THEN 'Marcado para evitar com este contato'
      WHEN v_disc IS NOT NULL AND v_disc = ANY (COALESCE(tt.effective_for_disc, '{}'::text[]))
        THEN 'Recomendado para o perfil ' || v_disc
      WHEN v_disc IS NOT NULL AND v_disc = ANY (COALESCE(tt.avoid_for_disc, '{}'::text[]))
        THEN 'Evitar com o perfil ' || v_disc
      ELSE 'Gatilho universal'
    END,
    (COALESCE(tt.examples_pt, tt.examples, '{}'::text[]))[1],
    (SELECT trt.id
       FROM trigger_templates trt
      WHERE trt.trigger_type_id = tt.id AND trt.is_active = true
      ORDER BY trt.success_rate DESC NULLS LAST
      LIMIT 1)
  FROM trigger_types tt
  LEFT JOIN uso ON uso.codigo = tt.code
  LEFT JOIN pref ON true
  WHERE tt.is_active = true
  ORDER BY 4 DESC, 2;
END;
$$;

COMMENT ON FUNCTION public.suggest_triggers_for_contact(uuid, character varying) IS
  'Sugere gatilhos para o contato pelo histórico de uso, pelas preferências registradas e pelo perfil DISC. Corrigida em 20261209160000: o corpo anterior citava colunas inexistentes (42703).';

-- ─────────────── 2) get_notification_summary ───────────────

CREATE OR REPLACE FUNCTION public.get_notification_summary(p_user_id uuid)
RETURNS TABLE(
  total_unread integer,
  urgent_count integer,
  follow_ups_today integer,
  meetings_today integer,
  alerts_active integer,
  reminders_overdue integer
)
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);

  -- smart_reminders e a tabela de desenho antigo: o app nunca escreve nela (o lembrete do
  -- Meu Dia e da reuniao nascem em `reminders`, por create_reminder_vinculos e create_meeting).
  -- Contando a tabela morta o cartao devolvia 0 para sempre. inactivity_alerts idem: a
  -- contagem nao tinha filtro de usuario e somava alerta de todo mundo.
  RETURN QUERY
  SELECT
    (SELECT COUNT(*)::integer FROM notifications n
      WHERE n.user_id = p_user_id AND n.is_read = false),
    (SELECT COUNT(*)::integer FROM reminders r
      WHERE r.user_id = p_user_id AND r.is_completed = false
        AND r.priority IN ('alta', 'urgente')),
    (SELECT COUNT(*)::integer FROM reminders r
      WHERE r.user_id = p_user_id AND r.reminder_type = 'follow_up'
        AND DATE(r.reminder_date) = CURRENT_DATE AND r.is_completed = false),
    (SELECT COUNT(*)::integer FROM reminders r
      WHERE r.user_id = p_user_id AND r.reminder_type = 'meeting'
        AND DATE(r.reminder_date) = CURRENT_DATE AND r.is_completed = false),
    (SELECT COUNT(*)::integer FROM alerts a
      WHERE a.user_id = p_user_id AND a.dismissed = false
        AND COALESCE(a.status, 'pending') <> 'dismissed'),
    (SELECT COUNT(*)::integer FROM reminders r
      WHERE r.user_id = p_user_id AND r.is_completed = false
        AND r.reminder_date < NOW());
END;
$$;

COMMENT ON FUNCTION public.get_notification_summary(uuid) IS
  'Resumo de notificações e lembretes do usuário. Corrigida em 20261209160000 (colunas inexistentes de notifications) e em 20261213204500 (contava smart_reminders, tabela sem produtor, e inactivity_alerts sem filtro de usuário).';

-- ─────────────── 3) generate_daily_digest ───────────────

CREATE OR REPLACE FUNCTION public.generate_daily_digest(p_user_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_catalog'
AS $$
DECLARE
  v_digest_id          uuid;
  v_summary            jsonb;
  v_start              timestamptz := NOW() - INTERVAL '24 hours';
  v_end                timestamptz := NOW();
  v_interactions       integer;
  v_new_contacts       integer;
  v_follow_ups_done    integer;
  v_follow_ups_pending integer;
  v_highlights         text[] := ARRAY[]::text[];
  v_alerts             text[] := ARRAY[]::text[];
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);

  SELECT COUNT(*) INTO v_interactions
  FROM interactions
  WHERE created_by = p_user_id AND created_at BETWEEN v_start AND v_end;

  -- contacts não tem created_by; o dono do contato é contacts.user_id.
  SELECT COUNT(*) INTO v_new_contacts
  FROM contacts
  WHERE user_id = p_user_id AND created_at BETWEEN v_start AND v_end;

  SELECT COUNT(*) INTO v_follow_ups_done
  FROM interactions
  WHERE created_by = p_user_id
    AND follow_up_required = true AND followup_concluido = true
    AND updated_at BETWEEN v_start AND v_end;

  SELECT COUNT(*) INTO v_follow_ups_pending
  FROM interactions
  WHERE created_by = p_user_id
    AND follow_up_required = true AND followup_concluido = false;

  IF v_new_contacts > 0 THEN
    v_highlights := array_append(v_highlights, v_new_contacts || ' novo(s) contato(s) adicionado(s)');
  END IF;
  IF v_interactions >= 10 THEN
    v_highlights := array_append(v_highlights, 'Excelente! ' || v_interactions || ' interações realizadas');
  END IF;
  IF v_follow_ups_pending > 5 THEN
    v_alerts := array_append(v_alerts, 'Você tem ' || v_follow_ups_pending || ' follow-ups pendentes');
  END IF;

  v_summary := jsonb_build_object(
    'period_start',         v_start,
    'period_end',           v_end,
    'interactions',         v_interactions,
    'new_contacts',         v_new_contacts,
    'follow_ups_completed', v_follow_ups_done,
    'follow_ups_pending',   v_follow_ups_pending
  );

  -- O usuario e sempre quem chama (assert_self_user_id acima); sem isso a policy
  -- digest_history_owner_access rejeita a linha com 42501, porque auth.uid() vem do JWT
  -- e nao da chamada aninhada.
  INSERT INTO digest_history (
    user_id, digest_type, period_start, period_end,
    summary_data, total_interactions, new_contacts,
    follow_ups_completed, follow_ups_pending, highlights, alerts
  ) VALUES (
    auth.uid(), 'daily', v_start, v_end,
    v_summary, v_interactions, v_new_contacts,
    v_follow_ups_done, v_follow_ups_pending, v_highlights, v_alerts
  )
  RETURNING id INTO v_digest_id;

  RETURN v_digest_id;
END;
$$;

COMMENT ON FUNCTION public.generate_daily_digest(uuid) IS
  'Gera o resumo das últimas 24 h do usuário em digest_history. Corrigida em 20261209160000: contacts.created_by não existe (é contacts.user_id), e o erro 42703 acontecia antes do INSERT.';

-- ─────────────── 4) run_custom_report (segue service_role) ───────────────

CREATE OR REPLACE FUNCTION public.run_custom_report(p_report_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path = public
AS $$
DECLARE
  v_report record;
  v_config jsonb;
  v_data   jsonb;
BEGIN
  -- Fronteira mantida de propósito: a porta desta função é service_role/cron.
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'This function is reserved for the service role'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT * INTO v_report FROM custom_reports WHERE id = p_report_id;
  IF v_report IS NULL THEN
    RETURN jsonb_build_object('error', 'Report not found');
  END IF;

  v_config := v_report.query_config;

  SELECT jsonb_build_object(
    'companies', jsonb_build_object(
      'total', (
        SELECT COUNT(*) FROM companies c
         WHERE (v_config->>'status' IS NULL OR c.status::text = v_config->>'status')
           AND (v_config->>'segment' IS NULL
                OR c.ramo_atividade ILIKE '%' || (v_config->>'segment') || '%')
      ),
      'by_status', (
        SELECT COALESCE(jsonb_object_agg(t.status, t.cnt), '{}'::jsonb)
          FROM (SELECT c.status::text AS status, COUNT(*) AS cnt
                  FROM companies c GROUP BY c.status) t
      ),
      'by_segment', (
        SELECT COALESCE(jsonb_object_agg(t.ramo, t.cnt), '{}'::jsonb)
          FROM (SELECT COALESCE(c.ramo_atividade, 'N/A') AS ramo, COUNT(*) AS cnt
                  FROM companies c GROUP BY 1 ORDER BY 2 DESC LIMIT 10) t
      ),
      -- companies não tem coluna de estado; o estado vive no endereço principal.
      'by_state', (
        SELECT COALESCE(jsonb_object_agg(t.estado, t.cnt), '{}'::jsonb)
          FROM (SELECT COALESCE(ca.estado, 'N/A') AS estado, COUNT(*) AS cnt
                  FROM companies c
                  LEFT JOIN company_addresses ca
                         ON ca.company_id = c.id AND ca.is_primary = true
                 WHERE c.status = 'ativo'
                 GROUP BY 1 ORDER BY 2 DESC LIMIT 10) t
      )
    ),
    'interactions', jsonb_build_object(
      'total_30d', (SELECT COUNT(*) FROM interactions
                     WHERE created_at >= NOW() - INTERVAL '30 days'),
      'by_type', (
        SELECT COALESCE(jsonb_object_agg(t.type, t.cnt), '{}'::jsonb)
          FROM (SELECT i.type, COUNT(*) AS cnt FROM interactions i
                 WHERE i.created_at >= NOW() - INTERVAL '30 days'
                 GROUP BY i.type) t
      )
    ),
    'contacts', jsonb_build_object(
      'total', (SELECT COUNT(*) FROM contacts),
      'with_email', (SELECT COUNT(*) FROM contacts WHERE email IS NOT NULL),
      -- contacts não tem mobile; os telefones extras ficam em contact_phones.
      -- Semi-join em vez de EXISTS correlacionado: 24 mil contatos.
      'with_phone', (
        SELECT COUNT(*) FROM contacts c
         WHERE c.phone IS NOT NULL
            OR c.id IN (SELECT cp.contact_id FROM contact_phones cp)
      )
    )
  ) INTO v_data;

  UPDATE custom_reports
     SET run_count = run_count + 1, last_run_at = NOW()
   WHERE id = p_report_id;

  RETURN jsonb_build_object(
    'report_id',   p_report_id,
    'report_name', v_report.name,
    'report_type', v_report.report_type,
    'data',        v_data,
    'generated_at', NOW()
  );
END;
$$;

COMMENT ON FUNCTION public.run_custom_report(uuid) IS
  'Executa um relatório personalizado. Reservada ao service_role de propósito. Corrigida em 20261209160000: companies.segment/.state e contacts.mobile não existem; passou a usar ramo_atividade, company_addresses.estado e contact_phones.';

-- ─────────────── Grants ───────────────

GRANT EXECUTE ON FUNCTION public.suggest_triggers_for_contact(uuid, character varying) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_notification_summary(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.generate_daily_digest(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.suggest_triggers_for_contact(uuid, character varying) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_notification_summary(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.generate_daily_digest(uuid) FROM anon;

REVOKE EXECUTE ON FUNCTION public.run_custom_report(uuid) FROM anon;
