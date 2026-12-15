CREATE OR REPLACE FUNCTION public.run_custom_report(p_report_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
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
$function$
