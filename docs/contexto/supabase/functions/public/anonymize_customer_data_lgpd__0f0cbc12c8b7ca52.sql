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
    notes = 'Dados anonimizados em ' || NOW()::text || ' - Motivo: ' || p_reason
  WHERE id = p_company_id;
  -- Não altera `status`: o gatilho trg_create_deal_on_qualification compara com o valor 'qualificado',
  -- que não existe no enum company_status, e faz qualquer mudança de status falhar.


  DELETE FROM company_emails WHERE company_id = p_company_id;
  DELETE FROM company_phones WHERE company_id = p_company_id;

  DELETE FROM contact_emails WHERE contact_id IN (SELECT id FROM contacts WHERE company_id = p_company_id);
  DELETE FROM contact_phones WHERE contact_id IN (SELECT id FROM contacts WHERE company_id = p_company_id);
  -- full_name é coluna gerada a partir de first_name/last_name: basta anonimizar a origem.
  UPDATE contacts SET
    first_name = 'ANONIMIZADO', last_name = NULL, apelido = NULL, nome_tratamento = NULL,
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
$function$
