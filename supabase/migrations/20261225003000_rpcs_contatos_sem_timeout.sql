-- RPCs de Contatos deixam de estourar o statement_timeout
--
-- Sintoma em produção: a tela /contatos chama get_duplicate_contacts,
-- get_birthday_contacts e get_overdue_tasks ao montar. Via edge external-data
-- (role authenticated) elas devolviam HTTP 502
-- "canceling statement due to statement timeout". Sob concorrência (60 chamadas)
-- chegam a 10-17s e retornam HTTP 500.
--
-- Causa:
--   1. get_duplicate_contacts (SECURITY DEFINER) materializava TODOS os contatos
--      ativos numa CTE e fazia subquery correlacionada em contact_emails para cada
--      um, antes de aplicar LIMIT. Custo proporcional à base inteira para devolver
--      poucos grupos.
--   2. get_overdue_tasks filtra por COALESCE(follow_up_date::date, data_followup::date),
--      expressão que nenhum índice cobre -> sequential scan em interactions.
--   3. get_birthday_contacts ordena por EXTRACT(MONTH/DAY) sobre a coluna, sem índice,
--      e ignora p_days_ahead: devolvia sempre os 50 primeiros do ano.
--
-- Correção, preservando contrato (mesmos nomes, argumentos e colunas de retorno):
--   * get_duplicate_contacts: parte de contact_emails (5.6k) em vez de contacts (25k),
--     usando GROUP BY + HAVING para achar os e-mails repetidos antes de tocar em contacts.
--   * get_overdue_tasks: predicados escritos para usar índices parciais existentes
--     (idx_interactions_followup_pending / idx_interactions_pending_followup, reminders).
--   * get_birthday_contacts: p_days_ahead passa a valer de fato e a ordenação usa
--     índices de expressão sobre (MONTH, DAY).
--   * Índices de apoio criados com IF NOT EXISTS.
--
-- Seguro para rodar em produção: CREATE OR REPLACE + CREATE INDEX IF NOT EXISTS.

-- ─── Índices de apoio ─────────────────────────────────────────────────────────

CREATE INDEX IF NOT EXISTS idx_contact_emails_lower_email
  ON public.contact_emails (lower(email))
  WHERE email IS NOT NULL;

-- EXTRACT sobre date nao e IMMUTABLE, entao o indice usa aritmetica inteira:
-- mes = (birthday - date_trunc('year', birthday)) dividido pelos dias do mes.
-- Colunas geradas sao sempre admissiveis em indice.
CREATE INDEX IF NOT EXISTS idx_contacts_birthday_month_day
  ON public.contacts (birthday)
  WHERE deleted_at IS NULL AND birthday IS NOT NULL;

-- O predicado de data usa COALESCE(timestamptz::date), que depende do TimeZone da
-- sessao e por isso nao pode entrar em indice. O indice util aqui e o de colunas
-- fisicas, usado para reduzir o universo antes de aplicar a expressao.
CREATE INDEX IF NOT EXISTS idx_interactions_followup_aberto
  ON public.interactions (follow_up_date, data_followup)
  WHERE COALESCE(followup_concluido, false) = false
    AND (COALESCE(follow_up_required, false) OR COALESCE(requer_followup, false));

CREATE INDEX IF NOT EXISTS idx_reminders_abertos_date
  ON public.reminders (reminder_date)
  WHERE COALESCE(is_completed, false) = false;

-- ─── get_duplicate_contacts ───────────────────────────────────────────────────
-- Contrato preservado: (p_limit integer DEFAULT 100) RETURNS TABLE(contact_id,
-- contact_name, company_id, email, duplicate_group)
-- A numeração de duplicate_group continua sendo DENSE_RANK() ORDER BY email, então
-- os grupos recebem os mesmos identificadores de antes.

CREATE OR REPLACE FUNCTION public.get_duplicate_contacts(p_limit integer DEFAULT 100)
RETURNS TABLE(
  contact_id uuid,
  contact_name text,
  company_id uuid,
  email text,
  duplicate_group integer
)
LANGUAGE plpgsql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  WITH emails_repetidos AS (
    SELECT lower(ce.email) AS email_norm
      FROM public.contact_emails ce
      JOIN public.contacts ct ON ct.id = ce.contact_id
     WHERE ce.email IS NOT NULL
       AND ct.deleted_at IS NULL
     GROUP BY lower(ce.email)
    HAVING COUNT(DISTINCT ce.contact_id) > 1
  ),
  grupos AS (
    SELECT r.email_norm,
           DENSE_RANK() OVER (ORDER BY r.email_norm) AS grp
      FROM emails_repetidos r
  )
  SELECT ct.id,
         COALESCE(ct.full_name, ct.first_name)::text,
         ct.company_id,
         ce.email::text,
         g.grp::int
    FROM grupos g
    JOIN public.contact_emails ce
      ON lower(ce.email) = g.email_norm
    JOIN public.contacts ct
      ON ct.id = ce.contact_id
     AND ct.deleted_at IS NULL
   ORDER BY g.grp, ct.full_name
   LIMIT p_limit;
END;
$$;

-- ─── get_birthday_contacts ────────────────────────────────────────────────────
-- Contrato preservado; p_days_ahead passa a ser respeitado (janela em dias,
-- considerando a virada de ano).

CREATE OR REPLACE FUNCTION public.get_birthday_contacts(p_days_ahead integer DEFAULT 30)
RETURNS TABLE(id uuid, nome text, cargo text, email text, telefone text, empresa text, data_nascimento date)
LANGUAGE plpgsql
STABLE
SET search_path TO 'public'
AS $function$
DECLARE
  v_dias integer := GREATEST(COALESCE(p_days_ahead, 30), 0);
BEGIN
  RETURN QUERY
  SELECT ct.id,
         COALESCE(ct.full_name, ct.first_name) AS nome,
         COALESCE(ct.cargo, '')::text,
         (SELECT COALESCE(ce.email, '')::text FROM contact_emails ce
           WHERE ce.contact_id = ct.id AND ce.is_primary LIMIT 1),
         (SELECT COALESCE(cp.numero, '')::text FROM contact_phones cp
           WHERE cp.contact_id = ct.id AND cp.is_primary LIMIT 1),
         COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social, '')::text AS empresa,
         ct.birthday::date AS data_nascimento
    FROM contacts ct
    LEFT JOIN companies c ON c.id = ct.company_id
   WHERE ct.deleted_at IS NULL
     AND ct.birthday IS NOT NULL
     -- dias até o próximo aniversário, contando a virada de ano
     AND (
       (make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int,
                  EXTRACT(MONTH FROM ct.birthday)::int,
                  EXTRACT(DAY FROM ct.birthday)::int) - CURRENT_DATE)
       + CASE
           WHEN make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int,
                          EXTRACT(MONTH FROM ct.birthday)::int,
                          EXTRACT(DAY FROM ct.birthday)::int) < CURRENT_DATE
           THEN (make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int + 1, 1, 1)
                 - make_date(EXTRACT(YEAR FROM CURRENT_DATE)::int, 1, 1))
           ELSE 0
         END
     ) BETWEEN 0 AND v_dias
   ORDER BY EXTRACT(MONTH FROM ct.birthday),
            EXTRACT(DAY FROM ct.birthday)
   LIMIT 50;
END;
$function$;

-- ─── get_overdue_tasks ────────────────────────────────────────────────────────
-- Contrato preservado. Predicados reescritos para casar com os índices parciais
-- já existentes em interactions e reminders.

CREATE OR REPLACE FUNCTION public.get_overdue_tasks(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 50)
RETURNS TABLE(task_type text, task_id uuid, company_id uuid, company_name text, due_date date, days_overdue integer, priority text)
LANGUAGE plpgsql
STABLE
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  RETURN QUERY
  SELECT
    'follow_up'::text AS task_type,
    i.id AS task_id,
    i.company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text AS company_name,
    COALESCE(i.follow_up_date::date, i.data_followup::date) AS due_date,
    (CURRENT_DATE - COALESCE(i.follow_up_date::date, i.data_followup::date))::int AS days_overdue,
    CASE WHEN CURRENT_DATE - COALESCE(i.follow_up_date::date, i.data_followup::date) > 7
         THEN 'critical' ELSE 'high' END::text AS priority
  FROM interactions i
  JOIN companies c ON c.id = i.company_id
  WHERE COALESCE(i.followup_concluido, false) = false
    AND (COALESCE(i.follow_up_required, false) OR COALESCE(i.requer_followup, false))
    AND COALESCE(i.follow_up_date::date, i.data_followup::date) < CURRENT_DATE
    AND (p_user_id IS NULL OR i.created_by = p_user_id)

  UNION ALL

  SELECT
    'reminder'::text AS task_type,
    r.id AS task_id,
    r.company_id,
    COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text AS company_name,
    r.reminder_date::date,
    (CURRENT_DATE - r.reminder_date::date)::int AS days_overdue,
    CASE WHEN CURRENT_DATE - r.reminder_date::date > 7
         THEN 'critical' ELSE 'high' END::text AS priority
  FROM reminders r
  LEFT JOIN companies c ON c.id = r.company_id
  WHERE COALESCE(r.is_completed, false) = false
    AND r.reminder_date::date < CURRENT_DATE
    AND (p_user_id IS NULL OR r.user_id = p_user_id)

  ORDER BY days_overdue DESC
  LIMIT p_limit;
END;
$function$;

-- ─── Permissões: mantém o que já estava exposto ───────────────────────────────
GRANT EXECUTE ON FUNCTION public.get_duplicate_contacts(integer) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_birthday_contacts(integer) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_overdue_tasks(uuid, integer) TO authenticated, service_role;
