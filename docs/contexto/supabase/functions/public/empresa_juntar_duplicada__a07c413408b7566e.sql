CREATE OR REPLACE FUNCTION public.empresa_juntar_duplicada(p_fica uuid, p_arquiva uuid, p_motivo text, p_caso_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_fica public.companies;
  v_arq public.companies;
  v_jf jsonb;
  v_ja jsonb;
  v_novos jsonb;
  v_colunas text;
  v_carteira jsonb := '{}'::jsonb;
  v_papeis_antes uuid[];
  v_papeis jsonb;
  v_principais uuid[];
  v_desmarcados jsonb;
  v_movidos jsonb := '[]'::jsonb;
  v_parados jsonb := '[]'::jsonb;
  v_ids text[];
  v_id text;
  v_set text;
  v_fusao uuid := gen_random_uuid();
  r record;
  -- Identidade, controle e cálculo: não se copiam de uma empresa para a outra.
  c_fora constant text[] := ARRAY['id', 'cnpj', 'cnpj_base', 'nome_crm', 'user_id', 'status', 'created_at', 'updated_at',
    'created_by_id', 'version', 'search_vector', 'merge_notes', 'deleted_at', 'deleted_by', 'lead_score', 'lead_status',
    'lead_score_updated_at', 'ic_reprovada_em', 'ic_reprovada_motivo', 'ic_reprovada_por', 'nome_crm_atualizado_em',
    'empresa_atualizada_em', 'cnpj_normalizado_em', 'verificado_em', 'is_customer', 'is_supplier', 'is_carrier',
    'bitrix_company_id'];
BEGIN
  IF p_fica IS NULL OR p_arquiva IS NULL OR p_fica = p_arquiva OR length(btrim(coalesce(p_motivo, ''))) < 3 THEN
    RAISE EXCEPTION 'Informe duas empresas diferentes e o motivo' USING ERRCODE = '22023';
  END IF;
  PERFORM 1 FROM public.companies WHERE id IN (p_fica, p_arquiva) ORDER BY id FOR UPDATE;
  SELECT * INTO v_fica FROM public.companies WHERE id = p_fica;
  SELECT * INTO v_arq FROM public.companies WHERE id = p_arquiva;
  IF v_fica.id IS NULL OR v_arq.id IS NULL OR v_fica.deleted_at IS NOT NULL OR v_arq.deleted_at IS NOT NULL THEN
    RAISE EXCEPTION 'As duas empresas precisam existir e estar ativas no cadastro' USING ERRCODE = '55000';
  END IF;
  -- CNPJs diferentes são empresas diferentes, sempre.
  IF public.fn_cnpj_chave(v_arq.cnpj) IS NOT NULL AND public.fn_cnpj_chave(v_arq.cnpj) IS DISTINCT FROM public.fn_cnpj_chave(v_fica.cnpj) THEN
    RAISE EXCEPTION 'As empresas têm CNPJs diferentes' USING ERRCODE = '23514';
  END IF;
  v_jf := to_jsonb(v_fica);
  v_ja := to_jsonb(v_arq);

  -- a) o que está ligado à repetida passa para a que fica. O que uma regra única ou de histórico não
  --    deixa mudar continua na arquivada e é anotado.
  SELECT coalesce(array_agg(e.id), '{}') INTO v_principais FROM public.entity_relationships e
   WHERE e.is_primary AND ((e.from_type = 'company' AND e.from_id IN (p_fica, p_arquiva)) OR (e.to_type = 'company' AND e.to_id IN (p_fica, p_arquiva)));
  FOR r IN SELECT * FROM public.fn_empresa_referencias() LOOP
    IF r.chave IS NULL THEN
      v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'motivo', 'SEM_CHAVE');
      CONTINUE;
    END IF;
    EXECUTE format('SELECT array_agg(%1$I::text ORDER BY %1$I::text) FROM public.%2$I WHERE %3$I = $1::text::%4$s AND %5$s AND %1$I::text NOT IN ($2::text, $1::text)',
      r.chave, r.tabela, r.coluna, r.tipo, r.filtro) INTO v_ids USING p_arquiva, p_fica;
    CONTINUE WHEN v_ids IS NULL;
    v_set := format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s', r.tabela, r.chave, r.coluna, r.tipo);
    BEGIN
      EXECUTE v_set USING p_fica, v_ids, p_arquiva;
      v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', to_jsonb(v_ids));
    EXCEPTION WHEN OTHERS THEN
      FOREACH v_id IN ARRAY v_ids LOOP
        BEGIN
          EXECUTE v_set USING p_fica, ARRAY[v_id], p_arquiva;
          v_movidos := v_movidos || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'tipo', r.tipo, 'chave', r.chave, 'ids', jsonb_build_array(v_id));
        EXCEPTION WHEN OTHERS THEN
          v_parados := v_parados || jsonb_build_object('tabela', r.tabela, 'coluna', r.coluna, 'ids', jsonb_build_array(v_id), 'motivo', SQLSTATE);
        END;
      END LOOP;
    END;
  END LOOP;

  -- Só cabe um vínculo principal por papel: chegando outro, o que já estava é desmarcado. Fica anotado.
  SELECT coalesce(jsonb_agg(e.id ORDER BY e.id), '[]'::jsonb) INTO v_desmarcados FROM public.entity_relationships e
   WHERE e.id = ANY (v_principais) AND NOT e.is_primary;

  -- b) carteira: a linha da repetida não pôde mudar porque a que fica já tem a sua. Se a da que fica está sem
  --    vendedor ou arquivada, assume o que está vivo na repetida; a que sobrou sai da carteira.
  SELECT jsonb_build_object('antes', jsonb_build_object('vendedor_id', f.vendedor_id, 'vendedor_nome', f.vendedor_nome,
           'data_entrada_carteira', f.data_entrada_carteira, 'deleted_at', f.deleted_at), 'herdou_de', a.vendedor_id) INTO v_carteira
    FROM public.customers f JOIN public.customers a ON a.company_id = p_arquiva
   WHERE f.company_id = p_fica AND a.deleted_at IS NULL
     AND (f.deleted_at IS NOT NULL OR (f.vendedor_id IS NULL AND a.vendedor_id IS NOT NULL));
  IF v_carteira IS NOT NULL THEN
    UPDATE public.customers f SET vendedor_id = a.vendedor_id, vendedor_nome = a.vendedor_nome,
           data_entrada_carteira = CASE WHEN f.deleted_at IS NULL THEN coalesce(f.data_entrada_carteira, a.data_entrada_carteira)
                                        ELSE a.data_entrada_carteira END,
           deleted_at = NULL
      FROM public.customers a WHERE f.company_id = p_fica AND a.company_id = p_arquiva;
  END IF;
  WITH saiu AS (
    UPDATE public.customers SET deleted_at = now() WHERE company_id = p_arquiva AND deleted_at IS NULL RETURNING id
  ) SELECT coalesce(v_carteira, '{}'::jsonb) || jsonb_build_object('arquivados', coalesce(jsonb_agg(id), '[]'::jsonb)) INTO v_carteira FROM saiu;

  -- c) arquiva a repetida, com a ligação para a que fica. O id do Bitrix é único no banco: sai daqui
  --    (continua no retrato) quando a que fica não tem.
  UPDATE public.companies c SET
      deleted_at = now(), deleted_by = auth.uid(),
      bitrix_company_id = CASE WHEN v_fica.bitrix_company_id IS NULL THEN NULL ELSE c.bitrix_company_id END,
      merge_notes = coalesce(c.merge_notes, '{}'::jsonb) || jsonb_build_object('merged_into', p_fica, 'merged_at', now(),
        'motivo', btrim(p_motivo), 'fusao_id', v_fusao)
   WHERE c.id = p_arquiva;

  -- d) papéis: a repetida guarda os dela abertos (voltam sozinhos se a junção for desfeita); a que fica ganha os que
  --    não tinha. Vem antes dos marcadores, para prestador não virar fornecedor.
  SELECT coalesce(array_agg(x.id), '{}') INTO v_papeis_antes FROM public.company_roles x WHERE x.company_id = p_fica AND x.encerrado_em IS NULL;
  INSERT INTO public.company_roles (company_id, papel, subtipo, origem, iniciado_em)
  SELECT p_fica, x.papel, x.subtipo, 'juncao', x.iniciado_em FROM public.company_roles x
   WHERE x.company_id = p_arquiva AND x.encerrado_em IS NULL
  ON CONFLICT (company_id, papel) WHERE encerrado_em IS NULL DO NOTHING;

  -- e) completa a que fica: só campo vazio. Exceção: razão social de quem tem a consulta da Receita vale
  --    sobre a digitada por quem não tem (dado fiscal vem da Receita).
  SELECT coalesce(jsonb_object_agg(a.key, a.value), '{}'::jsonb) INTO v_novos
    FROM jsonb_each(v_ja) a
   WHERE a.key <> ALL (c_fora)
     AND a.value <> ALL (ARRAY['null', '""', '[]', '{}']::jsonb[])
     AND a.value <> to_jsonb(p_fica)
     AND coalesce(v_jf->a.key, 'null'::jsonb) = ANY (ARRAY['null', '""', '[]', '{}']::jsonb[]);
  IF v_arq.situacao_rf IS NOT NULL AND v_fica.situacao_rf IS NULL AND nullif(btrim(v_arq.razao_social), '') IS NOT NULL
     AND v_arq.razao_social IS DISTINCT FROM v_fica.razao_social THEN
    v_novos := v_novos || jsonb_build_object('razao_social', v_arq.razao_social);
  END IF;
  IF v_fica.bitrix_company_id IS NULL AND v_arq.bitrix_company_id IS NOT NULL THEN
    v_novos := v_novos || jsonb_build_object('bitrix_company_id', v_arq.bitrix_company_id);
  END IF;
  IF v_arq.is_customer IS TRUE AND v_fica.is_customer IS NOT TRUE THEN v_novos := v_novos || '{"is_customer": true}'; END IF;
  IF v_arq.is_supplier IS TRUE AND v_fica.is_supplier IS NOT TRUE THEN v_novos := v_novos || '{"is_supplier": true}'; END IF;
  IF v_arq.is_carrier IS TRUE AND v_fica.is_carrier IS NOT TRUE THEN v_novos := v_novos || '{"is_carrier": true}'; END IF;
  SELECT string_agg(quote_ident(k), ', ' ORDER BY k) INTO v_colunas FROM jsonb_object_keys(v_novos) k;
  IF v_colunas IS NOT NULL THEN
    EXECUTE format('UPDATE public.companies c SET (%1$s) = (SELECT %1$s FROM jsonb_populate_record(NULL::public.companies, $1)) WHERE c.id = $2', v_colunas)
      USING v_novos, p_fica;
  END IF;
  SELECT coalesce(jsonb_agg(x.id), '[]'::jsonb) INTO v_papeis FROM public.company_roles x
   WHERE x.company_id = p_fica AND x.encerrado_em IS NULL AND x.id <> ALL (v_papeis_antes);

  INSERT INTO public.empresa_fusoes (id, empresa_arquivada_id, empresa_fica_id, cnpj, motivo, caso_revisao_id, feita_por,
      retrato_arquivada, retrato_fica, campos_preenchidos, carteira, papeis_abertos, principais_desmarcados, movidos, nao_movidos)
  VALUES (v_fusao, p_arquiva, p_fica, public.fn_cnpj_chave(v_fica.cnpj), btrim(p_motivo), p_caso_id, auth.uid(),
      v_ja, v_jf,
      (SELECT coalesce(jsonb_object_agg(n.key, jsonb_build_object('antes', v_jf->n.key, 'depois', n.value)), '{}'::jsonb) FROM jsonb_each(v_novos) n),
      v_carteira, v_papeis, v_desmarcados, v_movidos, v_parados);
  RETURN jsonb_build_object('status', 'success', 'fusao_id', v_fusao, 'fica', p_fica, 'arquivada', p_arquiva,
    'tabelas_movidas', jsonb_array_length(v_movidos), 'nao_movidos', jsonb_array_length(v_parados),
    'campos_preenchidos', (SELECT count(*) FROM jsonb_object_keys(v_novos)));
END;
$function$
