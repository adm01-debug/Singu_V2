CREATE OR REPLACE FUNCTION public.contato_juntar_pendente(p_pendente uuid, p_certo uuid, p_motivo text DEFAULT 'mesma pessoa'::text, p_saida_vale boolean DEFAULT true, p_saida_motivo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_pend public.contacts;
  v_certo public.contacts;
  v_movidos jsonb := '[]'::jsonb;
  v_parados jsonb := '[]'::jsonb;
  v_desmarcados jsonb;
  v_tarefas jsonb;
  v_ids text[];
  v_id text;
  v_set text;
  v_tem boolean;
  v_fusao uuid := gen_random_uuid();
  v_entregues integer := 0;
  v_dono record;
  v_leads jsonb;
  v_saida jsonb;
  r record;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  IF p_pendente IS NULL OR p_certo IS NULL OR p_pendente = p_certo OR length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Escolha o cadastro certo e diga o motivo' USING ERRCODE = '22023';
  END IF;
  -- A mesma trava de quem recebe lead e conversa: o que chega durante a junção espera e já encontra o certo.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  PERFORM 1 FROM public.contacts WHERE id IN (p_pendente, p_certo) ORDER BY id FOR UPDATE;
  SELECT * INTO v_pend FROM public.contacts WHERE id = p_pendente AND deleted_at IS NULL;
  SELECT * INTO v_certo FROM public.contacts WHERE id = p_certo AND deleted_at IS NULL;
  IF v_pend.id IS NULL OR v_certo.id IS NULL THEN
    RAISE EXCEPTION 'Os dois cadastros precisam existir e estar ativos' USING ERRCODE = '55000';
  END IF;
  IF NOT 'cadastro_pendente' = ANY (coalesce(v_pend.tags, '{}')) THEN
    RAISE EXCEPTION 'Este cadastro já foi conferido: só cadastro pendente se junta por aqui' USING ERRCODE = '22023';
  END IF;
  IF 'cadastro_pendente' = ANY (coalesce(v_certo.tags, '{}')) THEN
    RAISE EXCEPTION 'O cadastro escolhido também está pendente: confira um deles antes' USING ERRCODE = '22023';
  END IF;
  -- Pedido de saída do formulário. Quem junta é a pessoa que confirma.
  SELECT jsonb_agg(jsonb_build_object('id', n.id, 'situacao', n.situacao)) INTO v_saida
    FROM public.contato_nao_contatar n WHERE n.contact_id = p_pendente AND n.situacao IN ('valendo', 'a_confirmar');
  IF v_saida IS NOT NULL AND p_saida_vale IS FALSE AND length(btrim(coalesce(p_saida_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Diga por que o pedido de não receber contato não é desta pessoa' USING ERRCODE = '22023';
  END IF;
  UPDATE public.contato_nao_contatar n SET situacao = CASE WHEN p_saida_vale IS FALSE THEN 'nao_procede' ELSE 'valendo' END
   WHERE n.contact_id = p_pendente AND n.situacao IN ('valendo', 'a_confirmar')
     AND n.situacao <> CASE WHEN p_saida_vale IS FALSE THEN 'nao_procede' ELSE 'valendo' END;
  -- Como cada lead estava, para a volta.
  SELECT coalesce(jsonb_agg(jsonb_build_object('id', l.id, 'company_id', l.company_id, 'owner_id', l.owner_id, 'entrada', to_jsonb(e))), '[]') INTO v_leads
    FROM public.leads l LEFT JOIN public.lead_entradas e ON e.lead_id = l.id WHERE l.contact_id = p_pendente;
  PERFORM set_config('singu.juntando_contatos', p_pendente || ',' || p_certo, true);

  -- a) o principal do certo continua principal: o do pendente é desmarcado antes de mudar de lugar
  WITH t AS (UPDATE public.contact_phones x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_phones y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id),
       m AS (UPDATE public.contact_emails x SET is_primary = false WHERE x.contact_id = p_pendente AND x.is_primary
               AND EXISTS (SELECT 1 FROM public.contact_emails y WHERE y.contact_id = p_certo AND y.is_primary) RETURNING x.id)
  SELECT jsonb_build_object('contact_phones', (SELECT coalesce(jsonb_agg(t.id), '[]') FROM t), 'contact_emails', (SELECT coalesce(jsonb_agg(m.id), '[]') FROM m)) INTO v_desmarcados;

  -- b) o que está ligado ao pendente passa para o certo. O que já existe igual no certo fica no pendente e é anotado.
  --    Qualquer outra recusa desfaz a junção inteira.
  FOR r IN SELECT * FROM public.fn_contato_referencias() LOOP
    IF r.chave IS NULL THEN
      EXECUTE format('SELECT EXISTS (SELECT 1 FROM public.%1$I WHERE %2$I = $1::text::%3$s AND %4$s)', r.tabela, r.coluna, r.tipo, r.filtro) INTO v_tem USING p_pendente;
      IF v_tem THEN v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'motivo', 'SEM_CHAVE'); END IF;
      CONTINUE;
    END IF;
    EXECUTE format('SELECT array_agg(%1$I::text ORDER BY %1$I::text) FROM public.%2$I WHERE %3$I = $1::text::%4$s AND %5$s AND %1$I::text NOT IN ($2::text, $1::text)',
      r.chave, r.tabela, r.coluna, r.tipo, r.filtro) INTO v_ids USING p_pendente, p_certo;
    CONTINUE WHEN v_ids IS NULL;
    v_set := format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s', r.tabela, r.chave, r.coluna, r.tipo);
    BEGIN
      EXECUTE v_set USING p_certo, v_ids, p_pendente;
      v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', to_jsonb(v_ids));
    EXCEPTION WHEN unique_violation THEN
      FOREACH v_id IN ARRAY v_ids LOOP
        BEGIN
          EXECUTE v_set USING p_certo, ARRAY[v_id], p_pendente;
          v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', jsonb_build_array(v_id));
        EXCEPTION WHEN unique_violation THEN
          v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'ids', jsonb_build_array(v_id), 'motivo', SQLSTATE);
        END;
      END LOOP;
    END;
  END LOOP;

  -- c) a tarefa de completar o cadastro não faz mais sentido
  WITH t AS (UPDATE public.tasks x SET status = 'completed', completed_at = now()
              WHERE x.contact_id = p_certo AND x.title LIKE 'Cadastro pendente:%' AND x.status IN ('pending', 'in_progress')
                AND x.id::text IN (SELECT jsonb_array_elements_text(m->'ids') FROM jsonb_array_elements(v_movidos) m WHERE m->>'tabela' = 'tasks') RETURNING x.id)
  SELECT coalesce(jsonb_agg(t.id), '[]') INTO v_tarefas FROM t;

  -- d) arquiva o pendente, com a ligação
  UPDATE public.contacts SET deleted_at = now(), is_duplicate = true, duplicate_of = p_certo WHERE id = p_pendente;
  PERFORM set_config('singu.juntando_contatos', '', true);
  INSERT INTO public.contato_fusoes (id, contato_arquivado_id, contato_fica_id, nome_arquivado, nome_fica, motivo, feita_por, movidos, nao_movidos, principais_desmarcados, tarefas_fechadas,
    leads_antes, saida_vale, saida_motivo, saida_antes)
  VALUES (v_fusao, p_pendente, p_certo, btrim(concat_ws(' ', v_pend.first_name, v_pend.last_name)), btrim(concat_ws(' ', v_certo.first_name, v_certo.last_name)),
    btrim(p_motivo), auth.uid(), v_movidos, v_parados, v_desmarcados, v_tarefas,
    v_leads, CASE WHEN v_saida IS NOT NULL THEN p_saida_vale IS NOT FALSE END, CASE WHEN v_saida IS NOT NULL THEN nullif(btrim(p_saida_motivo), '') END, coalesce(v_saida, '[]'));

  -- e) agora se sabe quem é: cliente que já tem vendedor fica com ele. Sem vendedor, ou com uma ficha que não recebe lead,
  --    o lead continua na fila.
  SELECT * INTO v_dono FROM public.fn_lead_vendedor(p_certo, v_certo.company_id);
  IF EXISTS (SELECT 1 FROM public.lead_vendedores() v WHERE v.id = v_dono.vendedor) THEN
    FOR r IN SELECT l.id FROM public.leads l JOIN public.lead_entradas e ON e.lead_id = l.id
              WHERE l.contact_id = p_certo AND l.deleted_at IS NULL AND e.na_fila_desde IS NOT NULL AND l.status NOT IN ('desqualificado', 'convertido') LOOP
      PERFORM public.lead_distribuir(r.id, v_dono.vendedor);
      v_entregues := v_entregues + 1;
    END LOOP;
  END IF;
  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao, 'nao_movidos', jsonb_array_length(v_parados),
    'leads_entregues', v_entregues, 'vendedor', CASE WHEN v_entregues > 0 THEN v_dono.nome END);
END;
$function$
