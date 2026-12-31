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
$function$
