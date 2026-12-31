CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_lead(p_evento evento_inbox)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  d jsonb := p_evento.dados;
  v_captado text := nullif(btrim(p_evento.ids->>'lead_captado_id'), '');
  v_sistema text := d->>'origem_sistema';
  v_canal text := d->>'canal';
  v_nome text := nullif(btrim(regexp_replace(d->>'nome', '\s+', ' ', 'g')), '');
  v_empresa_dita text := nullif(btrim(regexp_replace(d->>'empresa', '\s+', ' ', 'g')), '');
  v_email text := lower(btrim(d->>'email'));
  v_tel text := regexp_replace(coalesce(d->>'telefone', ''), '\D', '', 'g');
  v_cnpj text := public.fn_cnpj_chave(d->>'cnpj');
  v_fixo boolean;
  v_celular text;
  v_por_email uuid[];
  v_por_tel uuid[];
  v_dois uuid[];
  v_todos uuid[];
  v_empresas uuid[];
  v_contato uuid;
  v_empresa uuid;
  v_achado text;
  v_repetido boolean := false;
  v_novo boolean := false;
  v_confirmado boolean := false;
  v_diverge text[] := '{}';
  v_responsavel uuid;
  v_funil uuid;
  v_etapa uuid;
  v_dono record;
  v_lead uuid;
  v_quem text;
BEGIN
  IF v_captado IS NULL THEN
    RETURN 'SEM_LEAD_CAPTADO';
  END IF;
  IF v_sistema IS NULL OR v_sistema NOT IN ('zapp', 'hello', 'site', 'site_premium', 'fuxico', 'lux') THEN
    RETURN 'ORIGEM_INVALIDA';
  END IF;
  IF v_canal IS NULL OR v_canal NOT IN ('whatsapp', 'telefone', 'email', 'formulario', 'rede_social', 'indicacao') THEN
    RETURN 'CANAL_INVALIDO';
  END IF;
  -- mesma limpeza das ligações: 55 do país e 0 antes do DDD
  IF length(v_tel) >= 12 AND v_tel LIKE '55%' THEN
    v_tel := substr(v_tel, 3);
  ELSIF length(v_tel) IN (11, 12) AND v_tel LIKE '0%' AND v_tel NOT LIKE '0800%' THEN
    v_tel := substr(v_tel, 2);
  END IF;
  IF length(v_tel) NOT BETWEEN 10 AND 13 THEN v_tel := NULL; END IF;
  v_fixo := coalesce(v_tel ~ '^([0-9]{2}[2-5][0-9]{7}|0?[38]00[0-9]{6,7})$', false);  -- fixo de verdade, 0800 ou 0300
  v_celular := CASE WHEN NOT v_fixo THEN v_tel END;
  IF v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' OR length(v_email) > 255 THEN v_email := NULL; END IF;
  IF length(coalesce(v_cnpj, '')) <> 14 THEN v_cnpj := NULL; END IF;
  IF v_tel IS NULL AND v_email IS NULL AND v_cnpj IS NULL THEN
    RETURN 'SEM_TELEFONE_EMAIL_OU_CNPJ';  -- fica pendente na caixa de entrada, com este motivo
  END IF;

  -- A mesma trava de quem cria contato pelo WhatsApp: a pessoa que chega pelos dois ao mesmo tempo vira um cadastro só.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));
  IF EXISTS (SELECT 1 FROM public.lead_entradas WHERE origem_sistema = v_sistema AND lead_captado_id = v_captado) THEN
    RETURN 'OK';  -- reentrega ou republicação
  END IF;

  -- 1. Quem é: o id que a porta de entrada já sabe, o e-mail e o celular, só entre os cadastros já conferidos.
  IF coalesce(p_evento.ids->>'singu_contato_id', '') ~ c_uuid THEN
    SELECT id INTO v_contato FROM public.contacts WHERE id = (p_evento.ids->>'singu_contato_id')::uuid AND deleted_at IS NULL;
    v_achado := CASE WHEN v_contato IS NOT NULL THEN 'id' END;
  END IF;
  IF v_contato IS NULL THEN
    SELECT coalesce(array_agg(c.contato) FILTER (WHERE c.por_email), '{}'), coalesce(array_agg(c.contato) FILTER (WHERE c.por_tel), '{}'),
           coalesce(array_agg(c.contato) FILTER (WHERE c.por_email AND c.por_tel), '{}'), coalesce(array_agg(c.contato), '{}')
      INTO v_por_email, v_por_tel, v_dois, v_todos FROM public.fn_lead_candidatos(v_email, v_celular, false) c;
    IF cardinality(v_dois) = 1 THEN
      v_contato := v_dois[1]; v_achado := 'email_e_telefone';
    ELSIF cardinality(v_por_email) = 1 AND cardinality(v_por_tel) = 0 THEN
      v_contato := v_por_email[1]; v_achado := 'email';
    ELSIF cardinality(v_por_email) = 0 AND cardinality(v_por_tel) = 1 THEN
      v_contato := v_por_tel[1]; v_achado := 'telefone';
    ELSE
      -- e-mail de um e celular de outro, ou o mesmo dado em vários cadastros: quem decide é uma pessoa
      v_repetido := cardinality(v_todos) > 0;
    END IF;
  END IF;
  v_confirmado := v_contato IS NOT NULL;

  -- 2. Pedido novo de quem já tem cadastro pendente: usa o mesmo, em vez de abrir outro a cada envio.
  IF NOT v_confirmado THEN
    SELECT p.contato, CASE WHEN p.por_email AND p.por_tel THEN 'email_e_telefone' WHEN p.por_email THEN 'email' ELSE 'telefone' END
      INTO v_contato, v_achado
      FROM public.fn_lead_candidatos(v_email, v_celular, true) p JOIN public.contacts c ON c.id = p.contato
     WHERE CASE WHEN v_repetido THEN p.por_email IS NOT DISTINCT FROM (v_email IS NOT NULL) AND p.por_tel IS NOT DISTINCT FROM (v_celular IS NOT NULL)
                ELSE p.por_email OR v_email IS NULL OR NOT EXISTS (SELECT 1 FROM public.contact_emails m WHERE m.contact_id = p.contato) END
     ORDER BY p.por_email DESC, p.por_tel DESC, c.created_at LIMIT 1;
    IF v_contato IS NULL AND v_fixo AND v_email IS NULL AND NOT v_repetido THEN
      SELECT c.id, 'telefone' INTO v_contato, v_achado FROM public.contact_phones t JOIN public.contacts c ON c.id = t.contact_id AND c.deleted_at IS NULL
       WHERE t.numero_normalizado IN (v_tel, '55' || v_tel) AND 'cadastro_pendente' = ANY (c.tags)
         AND public.fn_nome_chave(concat_ws(' ', c.first_name, c.last_name)) = public.fn_nome_chave(v_nome) ORDER BY c.created_at LIMIT 1;
    END IF;
  END IF;

  -- 3. Empresa: a do contato conferido vence sempre. Para os demais, só uma que já existe: nome digitado não cria nem liga.
  IF v_confirmado THEN
    SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = v_contato;
  ELSE
    IF v_cnpj IS NOT NULL THEN
      SELECT array_agg(c.id) INTO v_empresas FROM public.companies c WHERE c.deleted_at IS NULL AND public.fn_cnpj_chave(c.cnpj) = v_cnpj;
    END IF;
    IF v_empresas IS NULL AND v_repetido THEN
      SELECT array_agg(DISTINCT c.company_id) INTO v_empresas FROM public.contacts c WHERE c.id = ANY (v_todos)
      HAVING bool_and(c.company_id IS NOT NULL);
    ELSIF v_empresas IS NULL THEN
      -- o fixo e o e-mail da empresa, e o fixo que os contatos dela usam
      SELECT array_agg(DISTINCT c.id) INTO v_empresas FROM public.companies c
       WHERE c.deleted_at IS NULL
         AND (c.id IN (SELECT t.company_id FROM public.company_phones t WHERE t.numero_normalizado IN (v_tel, '55' || v_tel))
              OR c.id IN (SELECT m.company_id FROM public.company_emails m WHERE lower(m.email::text) = v_email)
              OR (v_fixo AND c.id IN (SELECT ct.company_id FROM public.contact_phones t JOIN public.contacts ct ON ct.id = t.contact_id AND ct.deleted_at IS NULL
                    WHERE t.numero_normalizado IN (v_tel, '55' || v_tel) AND NOT 'cadastro_pendente' = ANY (coalesce(ct.tags, '{}')))));
    END IF;
    IF cardinality(v_empresas) = 1 THEN v_empresa := v_empresas[1]; END IF;
    IF v_empresa IS NULL AND v_contato IS NOT NULL THEN SELECT c.company_id INTO v_empresa FROM public.contacts c WHERE c.id = v_contato; END IF;
  END IF;

  -- Ninguém com esses dados: cadastro pendente, na mesma triagem de quem chega pelo WhatsApp e por ligação.
  IF v_contato IS NULL THEN
    SELECT p.id INTO v_responsavel FROM public.profiles p
     WHERE p.is_active IS TRUE
       AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
     ORDER BY p.created_at ASC NULLS LAST LIMIT 1;
    IF v_responsavel IS NULL THEN
      RETURN 'SEM_RESPONSAVEL_ATIVO';
    END IF;
    INSERT INTO public.contacts (user_id, company_id, first_name, last_name, tags, notes, relationship_score)
    VALUES (v_responsavel, v_empresa,
      -- o cadastro aceita até 100 letras no nome inteiro (nome_tratamento); o lead guarda o que veio
      coalesce(split_part(left(v_nome, 100), ' ', 1), 'Contato sem nome'),
      coalesce(btrim(substr(left(v_nome, 100), length(split_part(left(v_nome, 100), ' ', 1)) + 2)), ''),
      ARRAY['cadastro_pendente'],
      'Cadastro pendente criado pela entrada de leads (' || v_sistema || ').'
        || coalesce(' Empresa informada: ' || left(v_empresa_dita, 200) || '.', '')
        || coalesce(' Cidade informada: ' || left(btrim(d->>'cidade'), 120) || '.', '')
        || CASE WHEN v_repetido THEN ' O e-mail ou o telefone já aparece em mais de um cadastro: decidir com qual juntar.' ELSE '' END,
      0)
    RETURNING id INTO v_contato;
    v_novo := true;
    IF v_tel IS NOT NULL THEN
      INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, is_primary, is_verified, fonte, observacao)
      VALUES (v_contato, v_tel, v_tel, true, false, v_sistema, 'Informado na entrada do lead') ON CONFLICT DO NOTHING;
    END IF;
    IF v_email IS NOT NULL THEN
      INSERT INTO public.contact_emails (contact_id, email, is_primary, is_verified, fonte)
      VALUES (v_contato, v_email, true, false, v_sistema) ON CONFLICT DO NOTHING;
    END IF;
    UPDATE public.cadastro_triagem
       SET origem = CASE WHEN v_sistema IN ('site', 'site_premium') THEN 'site' WHEN v_sistema IN ('zapp', 'hello') THEN v_sistema ELSE 'outro' END,
           empresa_citada = left(v_empresa_dita, 160), updated_at = now()
     WHERE contact_id = v_contato;
  ELSE
    -- O formulário é público: quem atende precisa saber o que não bate com o cadastro antes de tratar como o cliente.
    IF v_nome IS NOT NULL AND (SELECT lower(extensions.unaccent(split_part(v_nome, ' ', 1)))
          IS DISTINCT FROM lower(extensions.unaccent(split_part(btrim(coalesce(c.first_name, c.full_name, '')), ' ', 1)))
         FROM public.contacts c WHERE c.id = v_contato) THEN
      v_diverge := array_append(v_diverge, 'nome');
    END IF;
    IF v_tel IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.contact_phones t WHERE t.contact_id = v_contato
          AND (t.numero_normalizado IN (v_tel, '55' || v_tel) OR public.whatsapp_phone_key(t.numero_normalizado::text) = public.whatsapp_phone_key(v_tel)))
       AND NOT (v_fixo AND EXISTS (SELECT 1 FROM public.company_phones t WHERE t.company_id = v_empresa AND t.numero_normalizado IN (v_tel, '55' || v_tel))) THEN
      v_diverge := array_append(v_diverge, 'telefone');
    END IF;
    IF v_email IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.contact_emails m WHERE m.contact_id = v_contato AND lower(m.email::text) = v_email) THEN
      v_diverge := array_append(v_diverge, 'email');
    END IF;
    -- CNPJ digitado não troca a empresa nem o vendedor de um contato conferido: o gestor é avisado e decide.
    IF v_confirmado AND v_cnpj IS NOT NULL AND public.fn_cnpj_chave((SELECT c.cnpj FROM public.companies c WHERE c.id = v_empresa)) IS DISTINCT FROM v_cnpj THEN
      v_diverge := array_append(v_diverge, 'cnpj');
    END IF;
  END IF;

  SELECT * INTO v_dono FROM public.fn_lead_vendedor(CASE WHEN NOT v_novo THEN v_contato END, v_empresa);
  IF v_repetido AND v_dono.motivo = 'sem_vendedor' THEN
    -- Mesmo sem saber qual cadastro é, se todos são do mesmo vendedor, o cliente é dele. Um sem vendedor já leva ao gestor:
    -- senão bastaria digitar o celular de um cliente do vendedor junto com o e-mail de outra pessoa.
    SELECT CASE WHEN bool_and(v.vendedor IS NOT NULL) THEN array_agg(DISTINCT v.vendedor) END INTO v_dois
      FROM public.contacts c, public.fn_lead_vendedor(c.id, c.company_id) v WHERE c.id = ANY (v_todos);
    IF cardinality(v_dois) = 1 THEN
      SELECT v.* INTO v_dono FROM public.contacts c, public.fn_lead_vendedor(c.id, c.company_id) v
       WHERE c.id = ANY (v_todos) ORDER BY v.criterio LIMIT 1;
    ELSE
      v_dono.motivo := 'cadastro_repetido';
    END IF;
  END IF;
  -- O cadastro que nasceu agora já nasce do vendedor, para ele poder completar.
  IF v_novo AND v_dono.vendedor IS NOT NULL THEN
    UPDATE public.contacts SET user_id = v_dono.vendedor WHERE id = v_contato;
  END IF;

  SELECT p.id, s.id INTO v_funil, v_etapa
    FROM public.pipelines p JOIN public.pipeline_stages s ON s.pipeline_id = p.id AND s.is_initial
   WHERE p.is_default AND p.is_active ORDER BY p.ordem, s.ordem LIMIT 1;
  IF v_etapa IS NULL THEN
    RAISE EXCEPTION 'SEM_FUNIL_PADRAO';  -- desfaz o contato criado; o evento fica pendente com este motivo
  END IF;

  INSERT INTO public.leads (pipeline_id, stage_id, status, owner_id, contact_id, company_id, contato_nome, contato_email,
    contato_telefone, empresa_nome, empresa_cnpj, campanha, source_id)
  VALUES (v_funil, v_etapa, 'novo', v_dono.vendedor, v_contato, v_empresa, left(v_nome, 255), left(btrim(d->>'email'), 255),
    left(btrim(d->>'telefone'), 50), left(v_empresa_dita, 255), v_cnpj, left(nullif(btrim(d->>'campanha'), ''), 255),
    (SELECT s.id FROM public.lead_sources s WHERE s.nome = CASE
        WHEN v_canal = 'indicacao' THEN 'Indicação' WHEN v_canal = 'whatsapp' THEN 'WhatsApp'
        WHEN v_sistema IN ('site', 'site_premium') THEN 'Site' END LIMIT 1))
  RETURNING id INTO v_lead;
  INSERT INTO public.lead_entradas (lead_id, origem_sistema, lead_captado_id, canal, captado_em, evento_id, cidade, uf, aceita_contato,
    achado_por, divergencias, criterio, vendedor_nome, na_fila_desde, motivo_fila, distribuido_em, prazo_em)
  VALUES (v_lead, v_sistema, v_captado, v_canal,
    coalesce(nullif(d->>'captado_em', '')::timestamptz, p_evento.ocorrido_em, now()), p_evento.evento_id,
    left(nullif(btrim(d->>'cidade'), ''), 120), CASE WHEN d->>'uf' ~ '^[A-Za-z]{2}$' THEN upper(d->>'uf') END, (d->>'aceita_contato')::boolean,
    v_achado, v_diverge, v_dono.criterio, v_dono.nome,
    CASE WHEN v_dono.vendedor IS NULL THEN now() END, v_dono.motivo,
    CASE WHEN v_dono.vendedor IS NOT NULL THEN now() END, public.fn_prazo_horas_uteis(now(), 1));

  IF (d->>'aceita_contato')::boolean IS FALSE THEN
    INSERT INTO public.contato_nao_contatar (contact_id, origem, referencia, pedido_em, situacao)
    VALUES (v_contato, v_sistema, v_captado, coalesce(nullif(d->>'captado_em', '')::timestamptz, p_evento.ocorrido_em, now()),
      CASE WHEN v_confirmado THEN 'a_confirmar' ELSE 'valendo' END)
    ON CONFLICT (origem, referencia) DO NOTHING;
  END IF;

  v_quem := coalesce(v_nome, v_empresa_dita, 'contato sem nome');
  IF v_dono.vendedor IS NOT NULL THEN
    PERFORM public.fn_lead_avisar(v_lead, ARRAY[v_dono.vendedor], 'Lead novo de um cliente seu',
      v_quem || ' entrou em contato. O primeiro retorno é em até 1 hora útil.');
  ELSE
    PERFORM public.fn_lead_avisar(v_lead, ARRAY(SELECT public.fn_leads_gestores()), 'Lead novo para distribuir',
      v_quem || ' está na fila sem vendedor. Distribua em até 1 hora útil.');
  END IF;
  IF 'cnpj' = ANY (v_diverge) THEN
    PERFORM public.fn_lead_avisar(v_lead, ARRAY(SELECT public.fn_leads_gestores()), 'CNPJ diferente do cadastro',
      v_quem || ' digitou um CNPJ que não é o da empresa do cadastro. O lead ' || coalesce('ficou com ' || v_dono.nome, 'está na fila') || '.');
  END IF;
  PERFORM public.fn_lead_publicar(v_lead);
  RETURN 'OK';
END;
$function$
