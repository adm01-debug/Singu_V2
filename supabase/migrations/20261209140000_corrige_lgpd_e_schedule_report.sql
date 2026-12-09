-- Corrige funções órfãs que não funcionam com o esquema atual:
--  * export_customer_data_lgpd: usava as tabelas inexistentes `addresses` e `activity_logs`.
--  * anonymize_customer_data_lgpd: usava colunas inexistentes (companies.email/phone/observacoes,
--    contacts.name/mobile) e a tabela `activity_logs`.
--  * schedule_report: só gravava no audit_log; passa a criar a linha real em scheduled_reports.
-- As funções LGPD continuam exclusivas do service role (chamadas pela edge sistema-admin).
-- ROLLBACK: reaplicar as definições anteriores (ver migrations que criaram as funções).

CREATE OR REPLACE FUNCTION public.export_customer_data_lgpd(p_company_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_result jsonb;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM companies WHERE id = p_company_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Empresa não encontrada');
  END IF;

  SELECT jsonb_build_object(
    'export_date', NOW(),
    'export_type', 'LGPD_DATA_PORTABILITY',
    'company', (SELECT to_jsonb(c.*) - 'user_id' - 'deleted_at' - 'search_vector' FROM companies c WHERE c.id = p_company_id),
    'emails', (SELECT COALESCE(jsonb_agg(jsonb_build_object('email', e.email, 'tipo', e.email_type)), '[]'::jsonb) FROM company_emails e WHERE e.company_id = p_company_id),
    'phones', (SELECT COALESCE(jsonb_agg(jsonb_build_object('numero', p.numero, 'tipo', p.phone_type)), '[]'::jsonb) FROM company_phones p WHERE p.company_id = p_company_id),
    'addresses', (SELECT COALESCE(jsonb_agg(to_jsonb(a) - 'id' - 'company_id'), '[]'::jsonb) FROM company_addresses a WHERE a.company_id = p_company_id),
    'contacts', (SELECT COALESCE(jsonb_agg(to_jsonb(ct) - 'user_id' - 'search_vector'), '[]'::jsonb) FROM contacts ct WHERE ct.company_id = p_company_id AND ct.deleted_at IS NULL),
    'interactions', (
      SELECT COALESCE(jsonb_agg(jsonb_build_object(
        'date', i.data_interacao, 'type', i.type, 'notes', COALESCE(i.resumo, i.content, i.conteudo)
      ) ORDER BY i.data_interacao DESC), '[]'::jsonb)
      FROM interactions i WHERE i.company_id = p_company_id
    )
  ) INTO v_result;

  INSERT INTO audit_log (table_name, record_id, action, new_data, user_id, entity_type, entity_id)
  VALUES ('companies', p_company_id::text, 'UPDATE', jsonb_build_object('lgpd', 'export', 'export_type', 'data_portability'),
          auth.uid(), 'lgpd_export', p_company_id);

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.anonymize_customer_data_lgpd(p_company_id uuid, p_reason text DEFAULT 'customer_request'::text)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_company_name text;
  v_contacts_count int;
  v_interactions_count int;
BEGIN
  SELECT COALESCE(nome_fantasia, nome_crm, razao_social) INTO v_company_name FROM companies WHERE id = p_company_id;
  IF v_company_name IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Empresa não encontrada');
  END IF;

  UPDATE companies SET
    nome_fantasia = 'ANONIMIZADO_' || LEFT(id::text, 8),
    nome_crm = 'ANONIMIZADO_' || LEFT(id::text, 8),
    razao_social = 'DADOS REMOVIDOS POR LGPD',
    cnpj = NULL, cnpj_base = NULL, website = NULL, logo_url = NULL,
    notes = 'Dados anonimizados em ' || NOW()::text || ' - Motivo: ' || p_reason,
    status = 'inativo'
  WHERE id = p_company_id;

  DELETE FROM company_emails WHERE company_id = p_company_id;
  DELETE FROM company_phones WHERE company_id = p_company_id;

  DELETE FROM contact_emails WHERE contact_id IN (SELECT id FROM contacts WHERE company_id = p_company_id);
  DELETE FROM contact_phones WHERE contact_id IN (SELECT id FROM contacts WHERE company_id = p_company_id);
  UPDATE contacts SET
    full_name = 'ANONIMIZADO', first_name = 'ANONIMIZADO', last_name = NULL, apelido = NULL, nome_tratamento = NULL,
    email = NULL, phone = NULL, whatsapp = NULL, cpf = NULL, data_nascimento = NULL, birthday = NULL,
    linkedin = NULL, instagram = NULL, twitter = NULL, avatar_url = NULL, notes = NULL, personal_notes = NULL, family_info = NULL
  WHERE company_id = p_company_id;
  GET DIAGNOSTICS v_contacts_count = ROW_COUNT;

  UPDATE interactions SET
    resumo = 'Conteúdo removido por LGPD', content = 'Conteúdo removido por LGPD', conteudo = 'Conteúdo removido por LGPD',
    transcription = NULL, assunto = NULL, title = NULL
  WHERE company_id = p_company_id;
  GET DIAGNOSTICS v_interactions_count = ROW_COUNT;

  INSERT INTO audit_log (table_name, record_id, action, new_data, user_id, entity_type, entity_id)
  VALUES ('companies', p_company_id::text, 'UPDATE', jsonb_build_object(
    'lgpd', 'anonymize', 'original_name', v_company_name, 'reason', p_reason,
    'contacts_anonymized', v_contacts_count, 'interactions_anonymized', v_interactions_count
  ), auth.uid(), 'lgpd_anonymize', p_company_id);

  RETURN jsonb_build_object('success', true, 'company_id', p_company_id, 'original_name', v_company_name,
    'contacts_anonymized', v_contacts_count, 'interactions_anonymized', v_interactions_count, 'executed_at', NOW());
END;
$function$;

CREATE OR REPLACE FUNCTION public.schedule_report(p_report_type text, p_params jsonb, p_schedule text, p_recipients uuid[], p_user_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SET search_path TO 'public'
AS $function$
DECLARE
  v_report_id uuid;
BEGIN
  PERFORM public.assert_self_user_id(p_user_id);
  INSERT INTO scheduled_reports (name, report_type, parameters, schedule_cron, recipients, created_by)
  VALUES (COALESCE(NULLIF(p_params->>'name', ''), p_report_type), p_report_type, COALESCE(p_params, '{}'::jsonb),
          p_schedule, COALESCE(p_recipients, ARRAY[]::uuid[])::text[], p_user_id)
  RETURNING id INTO v_report_id;
  RETURN v_report_id;
END;
$function$;

-- Mantém as permissões: LGPD só service role; schedule_report para usuários autenticados.
REVOKE EXECUTE ON FUNCTION public.export_customer_data_lgpd(uuid) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.anonymize_customer_data_lgpd(uuid, text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.export_customer_data_lgpd(uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.anonymize_customer_data_lgpd(uuid, text) TO service_role;
