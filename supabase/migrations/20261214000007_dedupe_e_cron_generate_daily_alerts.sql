-- VEND-077 (parte 2): generate_daily_alerts() nunca era chamada e, se fosse
-- agendada como estava, repetiria a mesma notificacao todo dia para todo usuario.
--
-- A funcao percorre profiles ativos e avisa sobre follow-ups atrasados, tarefas
-- vencidas e deals parados — exatamente o conteudo que a central de notificacoes
-- (useUnifiedNotifications) deveria receber sem depender de alguem abrir a tela.
-- Ela so tinha "ON CONFLICT DO NOTHING", que nao protege nada quando nao ha
-- constraint unica em notifications.
--
-- Correcao: cada INSERT ganha guarda "nao existe notificacao igual hoje para este
-- usuario"; o restante do corpo (contagens, textos, prioridades) fica igual. Em
-- seguida a funcao e agendada. Idempotente.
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
      INSERT INTO notifications (user_id, type, title, message, entity_type, priority)
      SELECT v_user.id, 'warning', 'Follow-ups Atrasados',
        'Você tem ' || v_count || ' follow-ups atrasados. Regularize hoje!',
        'interaction', 'high'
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
      INSERT INTO notifications (user_id, type, title, message, entity_type, priority)
      SELECT v_user.id, 'warning', 'Tarefas Vencidas',
        'Você tem ' || v_count || ' tarefas vencidas. Revise suas prioridades!',
        'task', 'high'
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
      INSERT INTO notifications (user_id, type, title, message, entity_type, priority)
      SELECT v_user.id, 'info', 'Deals Parados',
        v_count || ' deals sem movimentação há mais de 7 dias.',
        'deal', 'medium'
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

SELECT cron.unschedule(jobid) FROM cron.job WHERE jobname = 'singu-generate-daily-alerts-crm';
SELECT cron.schedule('singu-generate-daily-alerts-crm', '30 7 * * *', $c$
  SELECT public.generate_daily_alerts();
$c$);

-- ─────────────── Grants ───────────────
-- Sem chamador de app nem cron: EXECUTE revogado de anon e authenticated.
-- Produção já está assim (has_function_privilege = false para os dois, 2026-12-15).
REVOKE EXECUTE ON FUNCTION public.generate_daily_alerts() FROM anon;
