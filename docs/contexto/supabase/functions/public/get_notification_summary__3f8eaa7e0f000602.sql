CREATE OR REPLACE FUNCTION public.get_notification_summary(p_user_id uuid)
 RETURNS TABLE(total_unread integer, urgent_count integer, follow_ups_today integer, meetings_today integer, alerts_active integer, reminders_overdue integer)
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);

  RETURN QUERY
  SELECT
    (SELECT COUNT(*)::integer FROM notifications n
      WHERE n.user_id = p_user_id AND n.is_read = false),
    (SELECT COUNT(*)::integer FROM smart_reminders sr
      WHERE sr.user_id = p_user_id AND sr.status = 'pending'
        AND sr.priority IN ('high', 'urgent')),
    (SELECT COUNT(*)::integer FROM smart_reminders sr
      WHERE sr.user_id = p_user_id AND sr.reminder_type = 'follow_up'
        AND DATE(sr.remind_at) = CURRENT_DATE AND sr.status = 'pending'),
    (SELECT COUNT(*)::integer FROM smart_reminders sr
      WHERE sr.user_id = p_user_id AND sr.reminder_type = 'meeting'
        AND DATE(sr.remind_at) = CURRENT_DATE AND sr.status = 'pending'),
    (SELECT COUNT(*)::integer FROM inactivity_alerts ia WHERE ia.status = 'active'),
    (SELECT COUNT(*)::integer FROM smart_reminders sr
      WHERE sr.user_id = p_user_id AND sr.status = 'pending' AND sr.remind_at < NOW());
END;
$function$
