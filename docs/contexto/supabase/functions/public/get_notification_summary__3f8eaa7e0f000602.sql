CREATE OR REPLACE FUNCTION public.get_notification_summary(p_user_id uuid)
 RETURNS TABLE(total_unread integer, urgent_count integer, follow_ups_today integer, meetings_today integer, alerts_active integer, reminders_overdue integer)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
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
$function$
