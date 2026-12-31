CREATE OR REPLACE FUNCTION public.fn_lead_publicar(p_lead_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  l public.leads;
  e public.lead_entradas;
  v_dp text;
  v_comprou boolean;
BEGIN
  SELECT * INTO e FROM public.lead_entradas WHERE lead_id = p_lead_id AND publicado_em IS NULL FOR UPDATE;
  IF NOT FOUND THEN
    RETURN false;
  END IF;
  SELECT * INTO l FROM public.leads WHERE id = p_lead_id;
  IF e.criterio IN ('carteira', 'contato') THEN
    SELECT u.dp_colaborador_id INTO v_dp FROM public.profiles p JOIN public.users u ON u.id = p.bitrix_user_id WHERE p.id = l.owner_id;
    IF v_dp IS NULL THEN
      RETURN false;
    END IF;
  END IF;
  SELECT c.ja_comprou IS TRUE OR c.total_pedidos > 0 INTO v_comprou
    FROM public.customers c WHERE c.company_id = l.company_id AND c.deleted_at IS NULL;
  PERFORM public.eventos_publicar('lead.criado', 'singu',
    jsonb_strip_nulls(jsonb_build_object(
      'criado_em', to_char(l.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.MS"Z"'),
      'origem_sistema', e.origem_sistema, 'canal', e.canal, 'cliente_novo', NOT coalesce(v_comprou, false),
      'empresa_nome', nullif(btrim(coalesce((SELECT c.nome_crm FROM public.companies c WHERE c.id = l.company_id), l.empresa_nome)), ''),
      'campanha', nullif(l.campanha, ''))),
    jsonb_strip_nulls(jsonb_build_object(
      'singu_lead_id', l.id::text, 'singu_contato_id', l.contact_id::text, 'singu_empresa_id', l.company_id::text,
      'lead_captado_id', e.lead_captado_id, 'dp_colaborador_id', v_dp)),
    'lead:' || l.id::text || ':criado', 1);
  UPDATE public.lead_entradas SET publicado_em = now() WHERE lead_id = p_lead_id;
  RETURN true;
END;
$function$
