CREATE OR REPLACE FUNCTION public.empresa_fusao_desfazer(p_fusao_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  f public.empresa_fusoes;
  v_depois record;
  m jsonb;
  v_atual jsonb;
  v_volta jsonb;
  v_abertos text[];
  v_colunas text;
  v_n integer;
  v_faltam jsonb := '[]'::jsonb;
BEGIN
  SELECT * INTO f FROM public.empresa_fusoes WHERE id = p_fusao_id AND desfeita_em IS NULL FOR UPDATE;
  IF f.id IS NULL THEN
    RAISE EXCEPTION 'Junção não encontrada ou já desfeita' USING ERRCODE = '55000';
  END IF;
  PERFORM 1 FROM public.companies WHERE id IN (f.empresa_fica_id, f.empresa_arquivada_id) ORDER BY id FOR UPDATE;
  SELECT to_jsonb(c) INTO v_atual FROM public.companies c WHERE c.id = f.empresa_fica_id;
  IF v_atual->>'deleted_at' IS NOT NULL THEN
    SELECT x.id, x.feita_em INTO v_depois FROM public.empresa_fusoes x
     WHERE x.empresa_arquivada_id = f.empresa_fica_id AND x.desfeita_em IS NULL;
    IF v_depois.id IS NOT NULL THEN
      RAISE EXCEPTION 'A empresa que ficou foi juntada a outra depois. Desfaça antes a junção %', v_depois.id
        USING ERRCODE = '55000', DETAIL = format('Feita em %s.', v_depois.feita_em);
    END IF;
    RAISE EXCEPTION 'A empresa que ficou está arquivada. Restaure-a antes de desfazer a junção' USING ERRCODE = '55000';
  END IF;

  -- a) papéis que a junção abriu na que fica
  UPDATE public.company_roles x SET encerrado_em = greatest(now(), x.iniciado_em)
   WHERE x.id IN (SELECT (jsonb_array_elements_text(f.papeis_abertos))::uuid) AND x.company_id = f.empresa_fica_id AND x.encerrado_em IS NULL;
  SELECT coalesce(array_agg(x.papel), '{}') INTO v_abertos FROM public.company_roles x WHERE x.company_id = f.empresa_fica_id AND x.encerrado_em IS NULL;

  -- b) campos preenchidos e não alterados depois; marcador só desliga se não sobrou papel aberto que o sustente
  SELECT coalesce(jsonb_object_agg(k.key, k.value->'antes'), '{}'::jsonb) INTO v_volta
    FROM jsonb_each(f.campos_preenchidos) k
   WHERE v_atual->k.key IS NOT DISTINCT FROM k.value->'depois'
     AND NOT (k.key = 'is_customer' AND 'cliente' = ANY (v_abertos))
     AND NOT (k.key = 'is_carrier' AND 'transportadora' = ANY (v_abertos))
     AND NOT (k.key = 'is_supplier' AND v_abertos && ARRAY['fornecedor', 'prestador']);
  SELECT string_agg(quote_ident(k), ', ' ORDER BY k) INTO v_colunas FROM jsonb_object_keys(v_volta) k;
  IF v_colunas IS NOT NULL THEN
    EXECUTE format('UPDATE public.companies c SET (%1$s) = (SELECT %1$s FROM jsonb_populate_record(NULL::public.companies, $1)) WHERE c.id = $2', v_colunas)
      USING v_volta, f.empresa_fica_id;
  END IF;

  -- c) a repetida volta ao cadastro
  PERFORM set_config('singu.desfazendo_fusao', f.empresa_arquivada_id::text, true);
  UPDATE public.companies SET deleted_at = NULL, deleted_by = NULL,
      merge_notes = nullif(f.retrato_arquivada->'merge_notes', 'null'::jsonb),
      bitrix_company_id = CASE WHEN f.campos_preenchidos ? 'bitrix_company_id' AND NOT v_volta ? 'bitrix_company_id'
                               THEN NULL ELSE (f.retrato_arquivada->>'bitrix_company_id')::integer END
   WHERE id = f.empresa_arquivada_id;
  PERFORM set_config('singu.desfazendo_fusao', '', true);

  -- d) o que saiu dela
  FOR m IN SELECT * FROM jsonb_array_elements(f.movidos) LOOP
    EXECUTE format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s',
        m->>'tabela', m->>'chave', m->>'coluna', (m->>'tipo')::regtype)
      USING f.empresa_arquivada_id, ARRAY(SELECT jsonb_array_elements_text(m->'ids')), f.empresa_fica_id;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    IF v_n < jsonb_array_length(m->'ids') THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', m->>'tabela', 'coluna', m->>'coluna', 'quantos', jsonb_array_length(m->'ids') - v_n);
    END IF;
  END LOOP;

  -- Vínculo principal desmarcado pela junção não é remarcado sozinho (alguém pode ter escolhido outro): avisa quais.
  SELECT jsonb_build_object('tabela', 'entity_relationships', 'coluna', 'is_primary', 'quantos', count(*), 'ids', jsonb_agg(e.id ORDER BY e.id))
    INTO m FROM public.entity_relationships e
   WHERE e.id IN (SELECT (jsonb_array_elements_text(f.principais_desmarcados))::uuid) AND NOT e.is_primary;
  IF (m->>'quantos')::integer > 0 THEN
    v_faltam := v_faltam || m;
  END IF;

  -- e) carteira
  UPDATE public.customers SET deleted_at = NULL
   WHERE id IN (SELECT (jsonb_array_elements_text(f.carteira->'arquivados'))::uuid);
  IF f.carteira ? 'antes' THEN
    UPDATE public.customers cu SET vendedor_id = v.vendedor_id, vendedor_nome = v.vendedor_nome,
           data_entrada_carteira = v.data_entrada_carteira, deleted_at = v.deleted_at
      FROM jsonb_populate_record(NULL::public.customers, f.carteira->'antes') v
     WHERE cu.company_id = f.empresa_fica_id AND cu.deleted_at IS NULL AND cu.vendedor_id::text IS NOT DISTINCT FROM f.carteira->>'herdou_de';
    IF NOT FOUND THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', 'customers', 'coluna', 'vendedor_id', 'quantos', 1);
    END IF;
  END IF;
  -- A pontuação é calculada na gravação e conta conversas e negócios: recalcula com cada coisa já no lugar.
  UPDATE public.companies SET updated_at = now() WHERE id IN (f.empresa_fica_id, f.empresa_arquivada_id);
  UPDATE public.empresa_fusoes SET desfeita_em = now(), desfeita_por = auth.uid() WHERE id = f.id;
  RETURN jsonb_build_object('status', 'success', 'fusao_id', f.id, 'campos_devolvidos', (SELECT count(*) FROM jsonb_object_keys(v_volta)),
    'nao_devolvidos', v_faltam);
END;
$function$
