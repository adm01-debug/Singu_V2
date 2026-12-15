-- Recuperada da producao (pg_get_functiondef em 2026-12-13).
--
-- Estas cinco funcoes EXISTEM em producao e sao CHAMADAS pelo front, mas nao
-- tinham arquivo de migration no repositorio. Numa reconstrucao a partir do repo
-- elas simplesmente nao existiriam:
--
--   complete_reminder_simples      -> src/hooks/useMeuDia.ts:107
--   create_reminder_vinculos       -> src/hooks/useMeuDia.ts:121
--   export_companies_csv_filtros   -> src/hooks/exportacoesCatalogo.ts:57
--   export_contacts_csv_por_empresa-> src/hooks/exportacoesCatalogo.ts:72
--   get_daily_summary_vendedor     -> sem consumidor de app hoje (superseded por
--                                     get_daily_summary(date, timezone)); mantida
--                                     para nao remover funcao viva do banco.
--
-- O SQL abaixo e exatamente o que a producao armazena. CREATE OR REPLACE com a
-- mesma assinatura e idempotente: rodar sobre a producao atual nao altera nada.

CREATE OR REPLACE FUNCTION public.complete_reminder_simples(p_reminder_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
BEGIN
  PERFORM public.assert_reminder_access(p_reminder_id);
  UPDATE reminders SET is_completed = true, completed_at = NOW()
  WHERE id = p_reminder_id;
  RETURN FOUND;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.create_reminder_vinculos(p_user_id uuid, p_title text, p_reminder_date timestamp with time zone, p_company_id uuid DEFAULT NULL::uuid, p_contact_id uuid DEFAULT NULL::uuid, p_deal_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE v_id uuid;
BEGIN
  PERFORM public.assert_company_access(p_company_id);
  PERFORM public.assert_self_user_id(p_user_id);
  -- o canônico não tem contact_id/deal_id em reminders; os ids opcionais ficam em notes
  -- priority precisa vir de chk_reminders_priority (alta/media/baixa/urgente); o default 'medium' viola o check
  INSERT INTO reminders (user_id, title, reminder_date, company_id, priority, notes)
  VALUES (p_user_id, p_title, p_reminder_date, p_company_id, 'media',
          concat_ws(' ',
            CASE WHEN p_contact_id IS NOT NULL THEN 'contact_id=' || p_contact_id END,
            CASE WHEN p_deal_id IS NOT NULL THEN 'deal_id=' || p_deal_id END))
  RETURNING id INTO v_id;
  RETURN v_id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.export_companies_csv_filtros(p_filters jsonb DEFAULT '{}'::jsonb)
 RETURNS TABLE(cnpj text, razao_social text, nome_fantasia text, email text, telefone text, uf text, cidade text, status text, lead_score integer, ultima_interacao date)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT
    c.cnpj::text,
    c.razao_social::text,
    c.nome_fantasia::text,
    (SELECT ce.email FROM company_emails ce WHERE ce.company_id = c.id LIMIT 1)::text,
    (SELECT cp.numero FROM company_phones cp WHERE cp.company_id = c.id LIMIT 1)::text,
    (SELECT ca.estado FROM company_addresses ca WHERE ca.company_id = c.id AND ca.is_primary LIMIT 1)::text,
    (SELECT ca.cidade FROM company_addresses ca WHERE ca.company_id = c.id AND ca.is_primary LIMIT 1)::text,
    c.status::text,
    0,
    (SELECT MAX(i.data_interacao)::date FROM interactions i WHERE i.company_id = c.id)
  FROM companies c
  WHERE c.deleted_at IS NULL
    AND (p_filters->>'status' IS NULL OR c.status = (p_filters->>'status')::company_status)
    AND (p_filters->>'uf' IS NULL OR EXISTS (
      SELECT 1 FROM company_addresses ca
      WHERE ca.company_id = c.id AND ca.is_primary AND ca.estado = p_filters->>'uf'))
    AND (p_filters->>'is_customer' IS NULL OR c.is_customer = (p_filters->>'is_customer')::boolean)
  ORDER BY c.nome_fantasia;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.export_contacts_csv_por_empresa(p_company_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(nome text, cargo text, email text, telefone text, whatsapp text, empresa text, criado_em timestamp with time zone)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT COALESCE(ct.full_name, ct.first_name)::text as nome,
         ct.cargo::text,
         (SELECT ce.email FROM contact_emails ce WHERE ce.contact_id = ct.id AND ce.is_primary LIMIT 1)::text as email,
         (SELECT cp.numero FROM contact_phones cp WHERE cp.contact_id = ct.id AND cp.is_primary LIMIT 1)::text as telefone,
         (SELECT cp.numero FROM contact_phones cp WHERE cp.contact_id = ct.id AND cp.is_whatsapp LIMIT 1)::text as whatsapp,
         COALESCE(c.nome_fantasia, c.nome_crm, c.razao_social)::text as empresa,
         ct.created_at as criado_em
  FROM contacts ct
  JOIN companies c ON c.id = ct.company_id
  WHERE ct.deleted_at IS NULL
    AND (p_company_id IS NULL OR ct.company_id = p_company_id)
  ORDER BY COALESCE(ct.full_name, ct.first_name);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.get_daily_summary_vendedor(p_vendedor_id integer DEFAULT NULL::integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public'
AS $function$
DECLARE
  result jsonb;
  today_start timestamptz := date_trunc('day', now());
BEGIN
  SELECT jsonb_build_object(
    'data', today_start::date,
    'vendedor_id', p_vendedor_id,
    'hoje', jsonb_build_object(
      'interacoes', (
        SELECT COUNT(*) FROM interactions
        WHERE created_at >= today_start
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'empresas_contatadas', (
        SELECT COUNT(DISTINCT company_id) FROM interactions
        WHERE created_at >= today_start
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'novos_contatos', (
        SELECT COUNT(*) FROM contacts
        WHERE created_at >= today_start
        AND deleted_at IS NULL
      )
    ),
    'pendencias', jsonb_build_object(
      'followups_hoje', (
        SELECT COUNT(*) FROM interactions
        WHERE (COALESCE(requer_followup, false) AND NOT COALESCE(followup_concluido, false)
               OR COALESCE(follow_up_required, false))
        AND COALESCE(data_followup, follow_up_date::timestamptz)::date = CURRENT_DATE
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'followups_atrasados', (
        SELECT COUNT(*) FROM interactions
        WHERE (COALESCE(requer_followup, false) AND NOT COALESCE(followup_concluido, false)
               OR COALESCE(follow_up_required, false))
        AND COALESCE(data_followup, follow_up_date::timestamptz) < now()
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'alertas_pendentes', (
        SELECT COUNT(*) FROM alerts a
        LEFT JOIN customers cu ON cu.company_id = a.company_id
        WHERE a.status = 'pending'
        AND (p_vendedor_id IS NULL OR cu.vendedor_id = p_vendedor_id)
      )
    ),
    'meta_diaria', jsonb_build_object(
      'meta_interacoes', 5,
      'realizado', (
        SELECT COUNT(*) FROM interactions
        WHERE created_at >= today_start
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      ),
      'percentual', (
        SELECT LEAST(ROUND(COUNT(*)::numeric / 5 * 100, 0), 100) FROM interactions
        WHERE created_at >= today_start
        AND (p_vendedor_id IS NULL OR usuario_responsavel_id = p_vendedor_id)
      )
    )
  ) INTO result;

  RETURN result;
END;
$function$
;

-- ─────────────── Grants ───────────────
-- Produção já tem anon fechado nestas cinco (verificado com has_function_privilege em
-- 2026-12-15); reproduzido aqui porque o gate de allowlist (tests/rls) roda as
-- migrations pendentes numa transação limpa, onde o EXECUTE default de PUBLIC vale.
REVOKE EXECUTE ON FUNCTION public.complete_reminder_simples(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.create_reminder_vinculos(uuid, text, timestamp with time zone, uuid, uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.export_companies_csv_filtros(jsonb) FROM anon;
REVOKE EXECUTE ON FUNCTION public.export_contacts_csv_por_empresa(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_daily_summary_vendedor(integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_daily_summary_vendedor(integer) TO authenticated;
