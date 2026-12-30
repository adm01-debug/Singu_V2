-- Volta de 20261225003000_rpcs_contatos_sem_timeout.
-- Derruba os 4 indices novos e devolve as QUATRO funcoes ao corpo que esta em producao hoje
-- (pg_get_functiondef de 30/12/2026, antes desta entrega). Assim voltar devolve o original de
-- verdade, e nao so o aviso de que o corpo antigo ficou no laudo.
CREATE OR REPLACE FUNCTION public.get_duplicate_contacts(p_limit integer DEFAULT 100)
 RETURNS TABLE(contact_id uuid, contact_name text, company_id uuid, email text, duplicate_group integer)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  WITH contact_emails_agg AS (
    SELECT 
      ct.id          AS ct_id,
      ct.full_name   AS ct_full_name,
      ct.company_id  AS ct_company_id,
      (SELECT ce.email 
         FROM contact_emails ce 
        WHERE ce.contact_id = ct.id 
          AND ce.is_primary 
        LIMIT 1) AS ct_email
    FROM contacts ct 
    WHERE ct.deleted_at IS NULL
  ),
  duplicates AS (
    SELECT 
      cea.ct_email AS dup_email,
      DENSE_RANK() OVER (ORDER BY cea.ct_email) AS grp
    FROM contact_emails_agg cea
    WHERE cea.ct_email IS NOT NULL
    GROUP BY cea.ct_email 
    HAVING COUNT(*) > 1
  )
  SELECT 
    c.ct_id                 AS contact_id,
    c.ct_full_name::text    AS contact_name,
    c.ct_company_id         AS company_id,
    c.ct_email::text        AS email,
    d.grp::int              AS duplicate_group
  FROM contact_emails_agg c
  JOIN duplicates d ON c.ct_email = d.dup_email
  ORDER BY d.grp, c.ct_full_name
  LIMIT p_limit;
END;
$function$;


CREATE OR REPLACE FUNCTION public.get_birthday_contacts(p_days_ahead integer DEFAULT 30)
 RETURNS TABLE(id uuid, nome text, cargo text, email text, telefone text, empresa text, data_nascimento date)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT ct.id,
         COALESCE(ct.full_name, ct.first_name) as nome,
         COALESCE(ct.cargo, '')::text,
         (SELECT COALESCE(ce.email, '')::text FROM contact_emails ce WHERE ce.contact_id = ct.id AND ce.is_primary LIMIT 1),
         (SELECT COALESCE(cp.numero, '')::text FROM contact_phones cp WHERE cp.contact_id = ct.id AND cp.is_primary LIMIT 1),
         COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social, '') as empresa,
         ct.birthday::date as data_nascimento
  FROM contacts ct
  LEFT JOIN companies c ON c.id = ct.company_id
  WHERE ct.deleted_at IS NULL
    AND ct.birthday IS NOT NULL
  ORDER BY EXTRACT(MONTH FROM ct.birthday),
           EXTRACT(DAY FROM ct.birthday)
  LIMIT 50;
END;
$function$;


CREATE OR REPLACE FUNCTION public.get_overdue_tasks(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 50)
 RETURNS TABLE(task_type text, task_id uuid, company_id uuid, company_name text, due_date date, days_overdue integer, priority text)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  -- Follow-ups atrasados
  RETURN QUERY
  SELECT
    'follow_up'::text as task_type,
    i.id as task_id,
    i.company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text as company_name,
    COALESCE(i.follow_up_date::date, i.data_followup::date) as due_date,
    (CURRENT_DATE - COALESCE(i.follow_up_date::date, i.data_followup::date))::int as days_overdue,
    CASE WHEN CURRENT_DATE - COALESCE(i.follow_up_date::date, i.data_followup::date) > 7 THEN 'critical' ELSE 'high' END::text as priority
  FROM interactions i
  JOIN companies c ON c.id = i.company_id
  WHERE COALESCE(i.follow_up_date::date, i.data_followup::date) < CURRENT_DATE
    AND COALESCE(i.followup_concluido, false) = false
    AND (COALESCE(i.follow_up_required, false) OR COALESCE(i.requer_followup, false))
    AND (p_user_id IS NULL OR i.created_by = p_user_id)

  UNION ALL

  -- Lembretes atrasados
  SELECT
    'reminder'::text as task_type,
    r.id as task_id,
    r.company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text as company_name,
    r.reminder_date::date,
    (CURRENT_DATE - r.reminder_date::date)::int as days_overdue,
    CASE WHEN CURRENT_DATE - r.reminder_date::date > 7 THEN 'critical' ELSE 'high' END::text as priority
  FROM reminders r
  LEFT JOIN companies c ON c.id = r.company_id
  WHERE r.reminder_date::date < CURRENT_DATE AND COALESCE(r.is_completed, false) = false
    AND (p_user_id IS NULL OR r.user_id = p_user_id)

  ORDER BY days_overdue DESC
  LIMIT p_limit;
END;
$function$;


CREATE OR REPLACE FUNCTION public.fn_usuario_app_id()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_catalog', 'pg_temp'
AS $function$
  SELECT p.bitrix_user_id FROM public.profiles p WHERE p.id = auth.uid();
$function$;


DROP INDEX IF EXISTS public.idx_contact_emails_lower_email;
DROP INDEX IF EXISTS public.idx_contacts_birthday_month_day;
DROP INDEX IF EXISTS public.idx_interactions_followup_aberto;
DROP INDEX IF EXISTS public.idx_reminders_abertos_date;
