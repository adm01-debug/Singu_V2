CREATE OR REPLACE FUNCTION public.fn_contato_retrato(p_contact_id uuid, p_lead_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  r record;
  n bigint;
  v_usos jsonb := '{}';
BEGIN
  FOR r IN SELECT x.tabela, x.coluna, x.tipo, x.filtro FROM public.fn_contato_referencias() x WHERE (x.tabela, x.coluna) <> ('leads', 'contact_id')
            UNION ALL SELECT 'user_contacts_link', 'contact_id', 'uuid', 'true' LOOP
    EXECUTE format('SELECT count(*) FROM public.%I WHERE %I = $1::text::%s AND %s', r.tabela, r.coluna, r.tipo, r.filtro) INTO n USING p_contact_id;
    IF n > 0 THEN v_usos := v_usos || jsonb_build_object(r.tabela || '.' || r.coluna, n); END IF;
  END LOOP;
  RETURN jsonb_build_object('usos', v_usos, 'cadastro', (SELECT md5((to_jsonb(p) - 'updated_at')::text) FROM public.contacts p WHERE p.id = p_contact_id),
    'lead', (SELECT jsonb_build_array(l.status, l.data_conversao, l.convertido_para_deal_id) FROM public.leads l WHERE l.id = p_lead_id));
END;
$function$
