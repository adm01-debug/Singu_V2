CREATE OR REPLACE FUNCTION public.fn_evento_inbox_aplicar_ligacao(p_evento evento_inbox)
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_catalog'
AS $function$
DECLARE
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_ligacao text := nullif(btrim(p_evento.ids->>'hello_call_session_id'), '');
  v_tel text := regexp_replace(coalesce(p_evento.dados->>'telefone', ''), '\D', '', 'g');
  v_status text := p_evento.dados->>'status';
  v_recebida boolean := p_evento.dados->>'direcao' = 'inbound';
  v_atendida boolean := p_evento.dados->>'status' = 'completed';
  v_quando timestamptz := coalesce(nullif(p_evento.dados->>'iniciada_em', '')::timestamptz, p_evento.ocorrido_em, now());
  v_duracao integer := greatest(coalesce(nullif(p_evento.dados->>'duracao_segundos', '')::integer, 0), 0);
  v_agente text := nullif(btrim(p_evento.dados->>'agente'), '');
  v_ref text;
  v_contato uuid;
  v_empresa uuid;
  v_contatos uuid[];
  v_empresas uuid[];
  v_ambiguo boolean := false;
  v_pendente boolean := false;
  v_responsavel uuid;
  v_titulo text;
  v_interacao uuid;
BEGIN
  IF v_ligacao IS NULL THEN
    RETURN 'SEM_LIGACAO';
  END IF;
  IF v_status IS NULL OR v_status NOT IN ('completed', 'missed', 'abandoned') THEN
    RETURN 'STATUS_INVALIDO';
  END IF;
  IF EXISTS (SELECT 1 FROM public.interactions WHERE source_system = 'hello' AND external_id = v_ligacao) THEN
    RETURN 'OK';  -- reentrega
  END IF;

  IF length(v_tel) >= 12 AND v_tel LIKE '55%' THEN
    v_tel := substr(v_tel, 3);
  ELSIF length(v_tel) IN (11, 12) AND v_tel LIKE '0%' AND v_tel NOT LIKE '0800%' THEN
    v_tel := substr(v_tel, 2);  -- 0 + DDD + número
  END IF;
  IF length(v_tel) < 10 THEN
    RETURN 'IGNORADO';
  END IF;

  -- 1a. contato que o próprio evento aponta (id do Singu ou deep link aberto no Singu)
  v_ref := coalesce(nullif(p_evento.ids->>'singu_contato_id', ''),
    CASE WHEN p_evento.dados->>'origem_sistema' = 'singu' THEN nullif(p_evento.ids->>'origem_registro_id', '') END);
  IF v_ref ~ c_uuid THEN
    SELECT id, company_id INTO v_contato, v_empresa
      FROM public.contacts WHERE id = v_ref::uuid AND deleted_at IS NULL;
  END IF;

  -- 1b. telefone exato do contato
  IF v_contato IS NULL THEN
    -- contato sem empresa conta como candidato à parte (coalesce), para não somar com a empresa de outro
    SELECT array_agg(DISTINCT c.id), array_agg(DISTINCT coalesce(c.company_id, c.id))
      INTO v_contatos, v_empresas
      FROM public.contact_phones cp
      JOIN public.contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
     WHERE cp.numero_normalizado IN (v_tel, '55' || v_tel);

    -- 1c. telefone da empresa
    IF v_contatos IS NULL THEN
      SELECT array_agg(DISTINCT cp.company_id) INTO v_empresas
        FROM public.company_phones cp
       WHERE cp.numero_normalizado IN (v_tel, '55' || v_tel);
    END IF;

    -- 1d. mesmo número com ou sem o nono dígito
    IF v_contatos IS NULL AND v_empresas IS NULL THEN
      SELECT array_agg(DISTINCT c.id), array_agg(DISTINCT coalesce(c.company_id, c.id))
        INTO v_contatos, v_empresas
        FROM public.contact_phones cp
        JOIN public.contacts c ON c.id = cp.contact_id AND c.deleted_at IS NULL
       WHERE public.whatsapp_phone_key(cp.numero_normalizado) = public.whatsapp_phone_key(v_tel);
    END IF;

    IF cardinality(v_contatos) = 1 THEN
      v_contato := v_contatos[1];
      SELECT company_id INTO v_empresa FROM public.contacts WHERE id = v_contato;
    ELSIF cardinality(v_empresas) = 1 THEN
      v_empresa := v_empresas[1];  -- vários contatos da mesma empresa, ou só o telefone da empresa
    ELSE
      v_ambiguo := coalesce(cardinality(v_contatos), 0) + coalesce(cardinality(v_empresas), 0) > 0;
    END IF;
  END IF;

  -- responsável: dono do contato, se ativo; senão o primeiro administrador ativo
  SELECT p.id INTO v_responsavel
    FROM public.contacts c JOIN public.profiles p ON p.id = c.user_id AND p.is_active IS TRUE
   WHERE c.id = v_contato;
  IF v_responsavel IS NULL THEN
    SELECT p.id INTO v_responsavel
      FROM public.profiles p
     WHERE p.is_active IS TRUE
     ORDER BY EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin') DESC,
              p.created_at ASC NULLS LAST
     LIMIT 1;
  END IF;

  -- 3. ninguém no cadastro com esse telefone
  IF v_contato IS NULL AND v_empresa IS NULL THEN
    IF v_responsavel IS NULL THEN
      RETURN 'SEM_RESPONSAVEL_ATIVO';  -- fica pendente e é reprocessável
    END IF;
    -- sem `source`: o enum data_source não tem valor de telefone; a origem fica em contact_phones.fonte
    INSERT INTO public.contacts (user_id, first_name, last_name, tags, notes, relationship_score)
    VALUES (v_responsavel, 'Contato Hello', '', ARRAY['cadastro_pendente'],
      'Cadastro pendente criado por ligação do Hello. Telefone: +55' || v_tel
        || CASE WHEN v_ambiguo THEN '. O número já aparece em mais de um cadastro: decidir com qual juntar' ELSE '' END
        || '. Triagem: juntar com o cliente existente ou completar o cadastro.', 0)
    RETURNING id INTO v_contato;
    INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, numero_e164,
      is_primary, is_whatsapp, is_verified, fonte, observacao)
    VALUES (v_contato, v_tel, v_tel, '+55' || v_tel, true, false, false, 'hello', 'Criado por ligação do Hello')
    ON CONFLICT DO NOTHING;
    v_pendente := true;
  END IF;

  -- 2. a ligação no histórico
  v_titulo := CASE
    WHEN v_recebida AND v_atendida THEN 'Ligação recebida'
    WHEN v_recebida THEN 'Ligação recebida não atendida'
    WHEN v_atendida THEN 'Ligação feita'
    ELSE 'Ligação feita sem resposta' END;
  INSERT INTO public.interactions (contact_id, company_id, channel, type, direction, status, title,
    data_interacao, duracao_segundos, external_id, source_system, metadata)
  VALUES (v_contato, v_empresa, 'telefone', 'call', CASE WHEN v_recebida THEN 'inbound' ELSE 'outbound' END,
    'concluido', v_titulo, v_quando, v_duracao, v_ligacao, 'hello',
    jsonb_strip_nulls(jsonb_build_object('desfecho', v_status, 'agente', v_agente, 'telefone', v_tel,
      'origem_sistema', p_evento.dados->>'origem_sistema', 'evento_id', p_evento.evento_id,
      'contact_pending', v_pendente, 'ambiguous_phone', v_ambiguo)))
  ON CONFLICT (external_id) WHERE source_system = 'hello' DO NOTHING
  RETURNING id INTO v_interacao;
  IF v_interacao IS NULL THEN
    RETURN 'OK';  -- duas entregas ao mesmo tempo: a outra gravou
  END IF;

  -- 4. cliente ligou e ninguém atendeu
  IF v_recebida AND NOT v_atendida AND v_responsavel IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.tasks t
        WHERE t.task_type = 'call' AND t.status IN ('pending', 'in_progress')
          AND t.title LIKE 'Retornar ligação%'
          AND (t.contact_id = v_contato OR (v_contato IS NULL AND t.contact_id IS NULL AND t.company_id = v_empresa))) THEN
    INSERT INTO public.tasks (user_id, contact_id, company_id, title, description, status, priority, task_type, due_date)
    VALUES (v_responsavel, v_contato, v_empresa, 'Retornar ligação: +55' || v_tel,
      'O cliente ligou em ' || to_char(v_quando AT TIME ZONE 'America/Sao_Paulo', 'DD/MM/YYYY HH24:MI')
        || ' e ninguém atendeu.'
        || CASE WHEN v_pendente THEN ' Número ainda sem cadastro: ao retornar, completar ou juntar com o cliente existente.' ELSE '' END,
      'pending', 'high', 'call', (now() AT TIME ZONE 'America/Sao_Paulo')::date);
  END IF;
  RETURN 'OK';
END;
$function$
