CREATE OR REPLACE FUNCTION public.leads_verificar_prazos()
 RETURNS jsonb
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  r record;
  v_gestores uuid[] := ARRAY(SELECT public.fn_leads_gestores());
  v_atrasados integer := 0;
  v_alertas integer := 0;
  v_devolvidos integer := 0;
  v_publicados integer := 0;
BEGIN
  IF auth.uid() IS NOT NULL THEN
    RAISE EXCEPTION 'Operação reservada ao servidor' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Quem já falou com o cliente cumpriu o primeiro contato, mesmo sem mexer no status do lead.
  FOR r IN
    SELECT e.lead_id, a.em FROM public.lead_entradas e CROSS JOIN LATERAL (SELECT public.fn_lead_ultima_acao(e.lead_id) AS em) a
     WHERE e.prazo_em IS NOT NULL AND e.na_fila_desde IS NULL AND a.em > e.distribuido_em FOR UPDATE OF e SKIP LOCKED
  LOOP
    UPDATE public.lead_entradas SET prazo_em = NULL, ultima_acao_em = r.em WHERE lead_id = r.lead_id;
    UPDATE public.leads SET data_primeiro_contato = coalesce(data_primeiro_contato, r.em) WHERE id = r.lead_id;
  END LOOP;

  FOR r IN
    SELECT e.lead_id, e.na_fila_desde, e.vendedor_nome, coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') AS quem
      FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id AND l.deleted_at IS NULL
     WHERE e.prazo_em < now() AND e.prazo_estourado_em IS NULL FOR UPDATE OF e SKIP LOCKED
  LOOP
    UPDATE public.lead_entradas SET prazo_estourado_em = now() WHERE lead_id = r.lead_id;
    PERFORM public.fn_lead_avisar(r.lead_id, v_gestores,
      CASE WHEN r.na_fila_desde IS NULL THEN 'Lead sem primeiro contato' ELSE 'Lead esperando distribuição' END,
      r.quem || CASE WHEN r.na_fila_desde IS NULL THEN ': passou de 1 hora útil sem retorno de ' || coalesce(r.vendedor_nome, 'vendedor') || '.'
                     ELSE ': passou de 1 hora útil na fila.' END);
    v_atrasados := v_atrasados + 1;
  END LOOP;

  -- Parado = o lado de cá não agiu desde então. Agiu e parou de novo: o alerta do 10º dia sai outra vez.
  FOR r IN
    SELECT e.lead_id, e.criterio, e.vendedor_nome, e.alerta_parado_em, l.owner_id, p.parado_desde,
           coalesce(l.contato_nome, l.empresa_nome, 'Contato sem nome') AS quem
      FROM public.lead_entradas e JOIN public.leads l ON l.id = e.lead_id AND l.deleted_at IS NULL
      CROSS JOIN LATERAL (SELECT public.fn_lead_ultima_acao(e.lead_id) AS parado_desde) p
     WHERE e.distribuido_em < now() - interval '10 days' AND l.status NOT IN ('desqualificado', 'convertido')
       AND p.parado_desde < now() - interval '10 days' FOR UPDATE OF e SKIP LOCKED
  LOOP
    IF r.criterio = 'gestor' AND r.parado_desde < now() - interval '15 days' THEN
      PERFORM public.fn_lead_voltar_para_fila(r.lead_id, 'parado_15_dias');
      PERFORM public.fn_lead_avisar(r.lead_id, v_gestores || r.owner_id, 'Lead voltou para a fila',
        r.quem || ': 15 dias sem ação de ' || coalesce(r.vendedor_nome, 'vendedor') || '.');
      v_devolvidos := v_devolvidos + 1;
    ELSIF r.alerta_parado_em IS NULL OR r.alerta_parado_em < r.parado_desde THEN
      -- Cliente da carteira não troca de vendedor por prazo: fica o alerta para ele e para o gestor.
      UPDATE public.lead_entradas SET alerta_parado_em = now() WHERE lead_id = r.lead_id;
      PERFORM public.fn_lead_avisar(r.lead_id, v_gestores || r.owner_id, 'Lead parado há 10 dias',
        r.quem || CASE WHEN r.criterio = 'gestor' THEN ': sem ação até o 15º dia, volta para a fila do gestor.' ELSE ': cliente da carteira de ' || coalesce(r.vendedor_nome, 'vendedor') || '.' END);
      v_alertas := v_alertas + 1;
    END IF;
  END LOOP;

  FOR r IN SELECT e.lead_id FROM public.lead_entradas e WHERE e.publicado_em IS NULL LOOP
    v_publicados := v_publicados + public.fn_lead_publicar(r.lead_id)::int;
  END LOOP;
  RETURN jsonb_build_object('atrasados', v_atrasados, 'alertas', v_alertas, 'devolvidos', v_devolvidos, 'publicados', v_publicados);
END;
$function$
