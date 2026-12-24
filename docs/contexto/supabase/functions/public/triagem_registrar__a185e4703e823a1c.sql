CREATE OR REPLACE FUNCTION public.triagem_registrar(p_contact_id uuid, p_ia jsonb, p_ate timestamp with time zone)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_t             public.cadastro_triagem;
  v_company       uuid;
  v_metodo        text;
  v_papeis        text[];
  v_papel_ia      text;
  v_confianca     text;
  v_papel_empresa text;
  v_status        text := 'aguardando';
  v_papel         text;
BEGIN
  SELECT * INTO v_t FROM public.cadastro_triagem WHERE contact_id = p_contact_id FOR UPDATE;
  IF NOT FOUND OR v_t.status <> 'aguardando' THEN RETURN NULL; END IF;

  IF p_ia IS NULL OR jsonb_typeof(p_ia) <> 'object' THEN
    UPDATE public.cadastro_triagem
       SET tentativas = tentativas + 1, proxima_em = now() + (tentativas + 1) * interval '1 hour', updated_at = now()
     WHERE contact_id = p_contact_id;
    RETURN 'aguardando';
  END IF;

  SELECT c.company_id INTO v_company FROM public.contacts c WHERE c.id = p_contact_id;
  IF v_company IS NOT NULL THEN
    v_metodo := 'empresa do contato';
  ELSE
    SELECT a.company_id, a.metodo INTO v_company, v_metodo FROM public.triagem_achar_empresa(p_contact_id) a;
  END IF;
  v_papel_empresa := public.cadastro_papel_empresa(v_company);

  SELECT array_agg(DISTINCT p) INTO v_papeis
    FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(p_ia->'papeis') = 'array' THEN p_ia->'papeis' ELSE '[]' END) p
   WHERE p IN ('cliente', 'fornecedor', 'transportadora', 'concorrente', 'parceiro');
  v_confianca := CASE WHEN p_ia->>'confianca' IN ('alta', 'media', 'baixa') THEN p_ia->>'confianca' ELSE 'baixa' END;
  IF 'concorrente' = ANY (v_papeis) THEN
    v_papel_ia := 'concorrente';
  ELSE
    v_papel_ia := v_papeis[1];
    IF cardinality(v_papeis) > 1 THEN v_confianca := 'baixa'; END IF;
  END IF;
  IF v_papel_ia = 'fornecedor' AND p_ia->>'tipo_atuacao' = 'prestador de serviço' THEN v_papel_ia := 'prestador'; END IF;

  IF v_company IS NOT NULL AND v_papel_empresa IS NOT NULL
     AND (v_papel_ia IS NULL OR v_papel_ia = v_papel_empresa
          OR (v_papel_ia IN ('fornecedor', 'prestador') AND v_papel_empresa IN ('fornecedor', 'prestador'))) THEN
    v_status := 'aplicado'; v_papel := v_papel_empresa; v_confianca := 'alta';
  ELSIF v_company IS NOT NULL AND v_papel_empresa IS NULL
        AND v_papel_ia IS NOT NULL AND v_papel_ia <> 'concorrente' AND v_confianca IN ('alta', 'media') THEN
    v_status := 'aplicado'; v_papel := v_papel_ia;
  ELSIF v_papel_ia IS NOT NULL OR v_company IS NOT NULL THEN
    v_status := 'sugerido'; v_papel := coalesce(v_papel_ia, v_papel_empresa);
  END IF;

  IF v_status = 'aplicado' AND NOT public.triagem_fechar_contato(p_contact_id, v_company) THEN
    v_status := 'sugerido';
  END IF;

  UPDATE public.cadastro_triagem SET
    status = v_status, papel = v_papel, confianca = CASE WHEN v_papel IS NOT NULL THEN v_confianca END,
    categoria_fornecedor = CASE WHEN v_papel IN ('fornecedor', 'prestador')
                                THEN nullif(left(p_ia->>'categoria_fornecedor', 60), '') END,
    prova = nullif(left(p_ia->>'prova', 160), ''),
    empresa_citada = nullif(left(p_ia->>'empresa', 160), ''),
    company_id = v_company, metodo = concat_ws(' + ', v_metodo, CASE WHEN v_papel_ia IS NOT NULL THEN 'IA' END),
    tentativas = tentativas + 1, textos_ate = p_ate,
    decidido_em = CASE WHEN v_status = 'aplicado' THEN now() END, updated_at = now()
  WHERE contact_id = p_contact_id;
  RETURN v_status;
END;
$function$
