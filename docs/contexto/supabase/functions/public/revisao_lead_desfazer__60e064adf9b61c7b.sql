CREATE OR REPLACE FUNCTION public.revisao_lead_desfazer(p_caso_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v public.lead_vinculo_revisao;
  v_linhas integer;
  v_intocado boolean := false;
  v_arquivado boolean := false;
BEGIN
  PERFORM public.fn_revisao_lead_abrir(p_caso_id);
  -- A mesma trava de quem liga: ninguém passa a usar o contato entre a conferência e o arquivamento.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO v FROM public.lead_vinculo_revisao x WHERE x.caso_id = p_caso_id AND x.acao = 'ligou' AND x.desfeito_em IS NULL FOR UPDATE;
  IF v.id IS NULL THEN
    RAISE EXCEPTION 'Não há ligação para desfazer neste caso' USING ERRCODE = '55000';
  END IF;
  IF v.contato_criado THEN
    PERFORM 1 FROM public.contacts p WHERE p.id = v.valor_novo AND p.deleted_at IS NULL FOR UPDATE;
    v_intocado := FOUND AND public.fn_contato_retrato(v.valor_novo, v.lead_id) = v.como_nasceu;
  END IF;
  -- Só devolve se o lead ainda está como o caso deixou: mudança posterior de alguém não é atropelada.
  IF v.campo = 'contact_id' THEN
    UPDATE public.leads SET contact_id = v.valor_anterior WHERE id = v.lead_id AND contact_id = v.valor_novo;
  ELSE
    UPDATE public.leads SET company_id = v.valor_anterior WHERE id = v.lead_id AND company_id = v.valor_novo;
  END IF;
  GET DIAGNOSTICS v_linhas = ROW_COUNT;
  -- O contato que o caso criou sai junto, se está como nasceu e nenhum outro lead aponta para ele. Usado ou mexido, fica.
  IF v_intocado THEN
    UPDATE public.contacts p SET deleted_at = now() WHERE p.id = v.valor_novo AND p.deleted_at IS NULL
       AND NOT EXISTS (SELECT 1 FROM public.leads l WHERE l.contact_id = p.id);
    v_arquivado := FOUND;
  END IF;
  UPDATE public.lead_vinculo_revisao SET desfeito_em = now(), desfeito_por = auth.uid() WHERE id = v.id;
  UPDATE public.fila_revisao SET status = 'pendente', decidido_por = NULL, decidido_em = NULL, motivo = NULL WHERE id = p_caso_id;
  RETURN jsonb_build_object('status', 'success', 'lead_devolvido', v_linhas = 1, 'contato_arquivado', v_arquivado);
END;
$function$
