CREATE OR REPLACE FUNCTION public.contato_fusao_desfazer(p_fusao_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  f public.contato_fusoes;
  m jsonb;
  v_n integer;
  v_faltam jsonb := '[]'::jsonb;
  v_empresa uuid;
  v_fila integer := 0;
BEGIN
  PERFORM public.fn_lead_exigir_gestor();
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  SELECT * INTO f FROM public.contato_fusoes WHERE id = p_fusao_id AND desfeita_em IS NULL FOR UPDATE;
  IF f.id IS NULL THEN
    RAISE EXCEPTION 'Junção não encontrada ou já desfeita' USING ERRCODE = '55000';
  END IF;
  PERFORM 1 FROM public.contacts WHERE id IN (f.contato_arquivado_id, f.contato_fica_id) ORDER BY id FOR UPDATE;
  IF EXISTS (SELECT 1 FROM public.contacts c WHERE c.id = f.contato_fica_id AND c.deleted_at IS NOT NULL) THEN
    RAISE EXCEPTION 'O contato que ficou foi arquivado ou juntado a outro depois. Restaure-o antes de desfazer' USING ERRCODE = '55000';
  END IF;
  PERFORM set_config('singu.juntando_contatos', f.contato_arquivado_id || ',' || f.contato_fica_id, true);
  UPDATE public.contacts SET deleted_at = NULL, is_duplicate = false, duplicate_of = NULL WHERE id = f.contato_arquivado_id;
  FOR m IN SELECT * FROM jsonb_array_elements(f.movidos) LOOP
    EXECUTE format('UPDATE public.%1$I SET %3$I = $1::text::%4$s WHERE %2$I::text = ANY ($2) AND %3$I = $3::text::%4$s',
        m->>'tabela', m->>'chave', m->>'coluna', (m->>'tipo')::regtype)
      USING f.contato_arquivado_id, ARRAY(SELECT jsonb_array_elements_text(m->'ids')), f.contato_fica_id;
    GET DIAGNOSTICS v_n = ROW_COUNT;
    IF v_n < jsonb_array_length(m->'ids') THEN
      v_faltam := v_faltam || jsonb_build_object('tabela', m->>'tabela', 'quantos', jsonb_array_length(m->'ids') - v_n);
    END IF;
  END LOOP;
  -- O lead volta como estava: a empresa de antes e, se foi a junção que o entregou e o vendedor ainda não agiu, a fila.
  SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = f.contato_fica_id;
  FOR m IN SELECT * FROM jsonb_array_elements(f.leads_antes) LOOP
    UPDATE public.leads l SET company_id = (m->>'company_id')::uuid
     WHERE l.id = (m->>'id')::uuid AND l.contact_id = f.contato_arquivado_id AND l.company_id IS NOT DISTINCT FROM v_empresa
       AND l.company_id IS DISTINCT FROM (m->>'company_id')::uuid;
    UPDATE public.lead_entradas e
       SET criterio = a.criterio, vendedor_nome = a.vendedor_nome, na_fila_desde = a.na_fila_desde, motivo_fila = a.motivo_fila, distribuido_em = a.distribuido_em,
           distribuido_por = a.distribuido_por, prazo_em = a.prazo_em, prazo_estourado_em = a.prazo_estourado_em, triagem = a.triagem, triado_em = a.triado_em, triado_por = a.triado_por
      FROM jsonb_populate_record(NULL::public.lead_entradas, m->'entrada') a, public.leads l
     WHERE e.lead_id = (m->>'id')::uuid AND l.id = e.lead_id AND l.contact_id = f.contato_arquivado_id AND a.na_fila_desde IS NOT NULL
       AND e.distribuido_em = f.feita_em AND e.ultima_acao_em IS NULL AND l.status = 'novo';
    IF FOUND THEN
      UPDATE public.leads SET owner_id = (m->>'owner_id')::uuid WHERE id = (m->>'id')::uuid;
      v_fila := v_fila + 1;
    END IF;
  END LOOP;
  -- Pedido de saída: volta ao que era, se ninguém decidiu outra coisa depois.
  FOR m IN SELECT * FROM jsonb_array_elements(f.saida_antes) LOOP
    UPDATE public.contato_nao_contatar SET situacao = m->>'situacao'
     WHERE id = (m->>'id')::uuid AND situacao = CASE WHEN f.saida_vale THEN 'valendo' ELSE 'nao_procede' END AND situacao <> m->>'situacao';
  END LOOP;
  -- Pedido que chegou enquanto os dois eram um só vale para os dois: não dá para saber de qual telefone veio.
  INSERT INTO public.crm_consent_audit_logs (user_id, contact_id, consent_type, status, source, ip_address, platform, metadata, created_at)
  SELECT x.user_id, f.contato_arquivado_id, x.consent_type, x.status, x.source, x.ip_address, x.platform, coalesce(x.metadata, '{}') || jsonb_build_object('copiado_de', x.id), x.created_at
    FROM public.crm_consent_audit_logs x WHERE x.contact_id = f.contato_fica_id AND x.status = 'revoked' AND x.created_at >= f.feita_em;
  INSERT INTO public.contato_nao_contatar (contact_id, origem, referencia, pedido_em, situacao)
  SELECT f.contato_arquivado_id, n.origem, n.referencia || ':volta:' || f.id, n.pedido_em, n.situacao
    FROM public.contato_nao_contatar n WHERE n.contact_id = f.contato_fica_id AND n.situacao IN ('valendo', 'a_confirmar') AND n.created_at >= f.feita_em
  ON CONFLICT (origem, referencia) DO NOTHING;
  UPDATE public.contact_phones SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_phones')::uuid);
  UPDATE public.contact_emails SET is_primary = true
   WHERE contact_id = f.contato_arquivado_id AND id IN (SELECT jsonb_array_elements_text(f.principais_desmarcados->'contact_emails')::uuid);
  UPDATE public.tasks SET status = 'pending', completed_at = NULL
   WHERE status = 'completed' AND id IN (SELECT jsonb_array_elements_text(f.tarefas_fechadas)::uuid);
  PERFORM set_config('singu.juntando_contatos', '', true);
  UPDATE public.contato_fusoes SET desfeita_em = now(), desfeita_por = auth.uid() WHERE id = f.id;
  -- Lead em que o vendedor já agiu continua com ele; com a empresa devolvida, o gestor consegue trocar.
  RETURN jsonb_build_object('status', 'success', 'fusao_id', f.id, 'nao_devolvidos', v_faltam, 'leads_na_fila', v_fila);
END;
$function$
