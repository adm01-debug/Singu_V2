CREATE OR REPLACE FUNCTION public.zapp_criar_contatos_novos(p_messages jsonb)
 RETURNS integer
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_responsavel uuid;
  v_novo        record;
  v_empresas    uuid[];
  v_empresa     uuid;
  v_papel       text;
  v_contato     uuid;
  v_criados     int := 0;
BEGIN
  SELECT p.id INTO v_responsavel
    FROM public.profiles p
   WHERE p.is_active IS TRUE
     AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
   ORDER BY p.created_at ASC NULLS LAST
   LIMIT 1;
  IF v_responsavel IS NULL THEN
    RETURN 0;
  END IF;

  -- Duas execucoes ao mesmo tempo nao podem criar o mesmo numero duas vezes.
  PERFORM pg_advisory_xact_lock(hashtext('zapp_criar_contatos_novos'));

  FOR v_novo IN
    SELECT DISTINCT ON (s.chave)
           s.chave, substr(s.digitos, 3) AS numero, s.sent_at,
           nullif(btrim(left(s.sender_name, 200)), '') AS nome
      FROM (
        SELECT x.*, regexp_replace(coalesce(x.phone, ''), '\D', '', 'g') AS digitos,
               public.whatsapp_phone_key(x.phone) AS chave
          FROM jsonb_to_recordset(p_messages) AS x(
            zapp_message_id text, phone text, from_me boolean, message_type text,
            content text, sender_name text, sent_at timestamptz)
         WHERE x.zapp_message_id IS NOT NULL AND x.sent_at IS NOT NULL
      ) s
     WHERE NOT coalesce(s.from_me, false)
       -- So numero brasileiro completo: codigo interno do WhatsApp e estrangeiro ficam de fora.
       AND s.digitos ~ '^55[1-9][1-9][0-9]{8,9}$'
       AND coalesce(s.sender_name, '') NOT ILIKE '%[E2E]%'
       AND NOT EXISTS (SELECT 1 FROM public.contact_phones cp
                        WHERE public.whatsapp_phone_key(cp.numero_normalizado::text) = s.chave)
     ORDER BY s.chave, s.sent_at DESC
  LOOP
    SELECT array_agg(DISTINCT c.id) INTO v_empresas
      FROM public.company_phones ph
      JOIN public.companies c ON c.id = ph.company_id AND c.deleted_at IS NULL
     WHERE ph.numero_normalizado IN (v_novo.chave, left(v_novo.chave, 2) || '9' || right(v_novo.chave, 8));

    v_empresa := CASE WHEN cardinality(v_empresas) = 1 THEN v_empresas[1] END;
    v_papel := public.cadastro_papel_empresa(v_empresa);

    INSERT INTO public.contacts (
      user_id, company_id, first_name, last_name, source, tags, notes,
      relationship_score, last_interaction_at
    ) VALUES (
      v_responsavel, v_empresa, coalesce(v_novo.nome, 'Contato Zapp'), '', 'WHATSAPP',
      CASE WHEN v_papel IS NULL THEN ARRAY['cadastro_pendente'] ELSE '{}'::text[] END,
      'Criado automaticamente: escreveu no WhatsApp (Zapp) e o numero nao existia no Singu.',
      0, v_novo.sent_at
    ) RETURNING id INTO v_contato;

    INSERT INTO public.contact_phones (
      contact_id, numero, numero_normalizado, is_primary, is_whatsapp, is_verified, fonte, observacao
    ) VALUES (
      v_contato, v_novo.numero, v_novo.numero, true, true, false, 'zapp', 'Criado pelo funil de entrada'
    );

    IF v_papel IS NOT NULL THEN
      INSERT INTO public.cadastro_triagem (
        contact_id, origem, status, papel, confianca, company_id, metodo, prova, decidido_em
      ) VALUES (
        v_contato, 'zapp', 'aplicado', v_papel, 'alta', v_empresa, 'telefone da empresa',
        'O numero esta no cadastro da empresa', now()
      ) ON CONFLICT (contact_id) DO NOTHING;
    END IF;
    v_criados := v_criados + 1;
  END LOOP;

  RETURN v_criados;
END;
$function$
