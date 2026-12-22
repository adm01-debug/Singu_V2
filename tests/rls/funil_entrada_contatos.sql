-- Funil de entrada de contatos (migration 20261221214000). Prova, com dado de teste revertido no fim:
--   * numero desconhecido que escreve vira UM contato pendente, com telefone e triagem aberta;
--   * reenvio do mesmo lote nao duplica contato nem mensagem;
--   * so mensagem enviada por nos, codigo interno do WhatsApp e contato [E2E] nao criam nada;
--   * telefone de uma unica empresa nasce ligado a ela, com o papel dela, sem pendencia;
--   * telefone secundario de contato existente recebe a mensagem em vez de criar outro contato;
--   * CNPJ escrito pela pessoa liga a empresa e aplica o papel; IA sem empresa fica como sugestao;
--   * papel da IA que contradiz o da empresa nao e aplicado sozinho;
--   * falha da IA conta tentativa e espera; quem nao e dono do contato nao confirma a triagem.
BEGIN;

DO $teste$
DECLARE
  v_dono    uuid;
  v_outro   uuid;
  v_forn    uuid;
  v_cli     uuid;
  v_sec     uuid;
  v_c1      uuid;
  v_c2      uuid;
  v_r       jsonb;
  v_n       int;
  v_txt     text;
  v_t       public.cadastro_triagem;
  v_agora   timestamptz := now() - interval '1 hour';
BEGIN
  IF to_regclass('public.cadastro_triagem') IS NULL THEN
    RAISE NOTICE 'SKIP: migration 20261221214000 ausente (funil de entrada nao instalado)';
    RETURN;
  END IF;
  SELECT p.id INTO v_dono FROM public.profiles p
   WHERE p.is_active IS TRUE
     AND EXISTS (SELECT 1 FROM public.user_roles ur WHERE ur.user_id = p.id AND ur.role = 'admin')
   ORDER BY p.created_at ASC NULLS LAST LIMIT 1;
  SELECT id INTO v_outro FROM public.profiles WHERE id <> v_dono ORDER BY id LIMIT 1;
  IF v_dono IS NULL OR v_outro IS NULL THEN
    RAISE NOTICE 'SKIP: este banco nao tem admin ativo e um segundo perfil';
    RETURN;
  END IF;

  INSERT INTO public.companies (nome_crm, razao_social, cnpj, user_id, is_supplier, is_customer, is_carrier)
  VALUES ('Prova Funil Fornecedor', 'Prova Funil Fornecedor Ltda', '98.765.432/0001-98', v_dono, true, false, false)
  RETURNING id INTO v_forn;
  INSERT INTO public.company_phones (company_id, numero, numero_normalizado) VALUES (v_forn, '1133330001', '1133330001');
  INSERT INTO public.companies (nome_crm, razao_social, cnpj, user_id, is_supplier, is_customer, is_carrier)
  VALUES ('Prova Funil Cliente', 'Prova Funil Cliente Ltda', '98.765.431/0001-43', v_dono, false, true, false)
  RETURNING id INTO v_cli;
  INSERT INTO public.contacts (user_id, first_name, source) VALUES (v_dono, 'Prova Secundario', 'MANUAL') RETURNING id INTO v_sec;
  INSERT INTO public.contact_phones (contact_id, numero, numero_normalizado, is_primary) VALUES
    (v_sec, '11900000011', '11900000011', true), (v_sec, '11900000012', '11900000012', false);

  v_r := jsonb_build_array(
    jsonb_build_object('zapp_message_id', 'funil-1', 'phone', '5511900000021', 'from_me', false, 'message_type', 'text',
      'content', 'Bom dia, preciso de orcamento de 500 canetas. CNPJ 98.765.431/0001-43', 'sender_name', 'Prova Um', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-2', 'phone', '5511900000022', 'from_me', false, 'message_type', 'text',
      'content', 'Segue nossa tabela de precos de squeeze para revenda', 'sender_name', 'Prova Dois', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-3', 'phone', '551133330001', 'from_me', false, 'message_type', 'text',
      'content', 'Mercadoria separada', 'sender_name', 'Prova Tres', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-4', 'phone', '5511900000012', 'from_me', false, 'message_type', 'text',
      'content', 'Mudei de numero', 'sender_name', 'Prova Quatro', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-5', 'phone', '5511900000025', 'from_me', true, 'message_type', 'text',
      'content', 'Oferta', 'sender_name', 'Vendedor', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-6', 'phone', '123456789012345', 'from_me', false, 'message_type', 'text',
      'content', 'codigo interno', 'sender_name', 'Prova Seis', 'sent_at', v_agora),
    jsonb_build_object('zapp_message_id', 'funil-7', 'phone', '5511900000027', 'from_me', false, 'message_type', 'text',
      'content', 'teste', 'sender_name', '[E2E] robo', 'sent_at', v_agora));

  ASSERT (public.ingest_zapp_whatsapp_messages(v_r)->>'contatos_criados')::int = 3, 'deveria criar so 3 contatos';
  ASSERT (public.ingest_zapp_whatsapp_messages(v_r)->>'contatos_criados')::int = 0, 'reenvio criou contato de novo';
  SELECT count(*) INTO v_n FROM public.whatsapp_messages WHERE message_id LIKE 'funil-%' AND instance_name = 'zapp-web';
  ASSERT v_n = 4, format('esperava 4 mensagens gravadas, vieram %s', v_n);

  SELECT contact_id INTO v_c1 FROM public.whatsapp_messages WHERE message_id = 'funil-1';
  SELECT contact_id INTO v_c2 FROM public.whatsapp_messages WHERE message_id = 'funil-2';
  SELECT * INTO v_t FROM public.cadastro_triagem WHERE contact_id = v_c1;
  ASSERT v_t.status = 'aguardando' AND v_t.origem = 'zapp', 'desconhecido nao entrou na triagem';
  ASSERT (SELECT 'cadastro_pendente' = ANY (tags) FROM public.contacts WHERE id = v_c1), 'faltou a tag de pendente';

  SELECT t.* INTO v_t FROM public.cadastro_triagem t
    JOIN public.whatsapp_messages m ON m.contact_id = t.contact_id AND m.message_id = 'funil-3';
  ASSERT v_t.status = 'aplicado' AND v_t.papel = 'fornecedor' AND v_t.company_id = v_forn, 'telefone da empresa nao ligou';
  ASSERT (SELECT contact_id FROM public.whatsapp_messages WHERE message_id = 'funil-4') = v_sec, 'telefone secundario nao casou';

  SELECT trecho INTO v_txt FROM public.triagem_pendentes(20) WHERE contact_id = v_c1;
  ASSERT v_txt LIKE 'C: Bom dia%', 'trecho da IA nao veio';

  -- Falha da IA: conta e espera, continua aguardando.
  ASSERT public.triagem_registrar(v_c2, NULL, NULL) = 'aguardando', 'falha da IA mudou o estado';
  ASSERT NOT EXISTS (SELECT 1 FROM public.triagem_pendentes(20) WHERE contact_id = v_c2), 'falha da IA nao esperou';

  -- CNPJ do cliente escrito na conversa + IA de acordo: aplica e liga.
  ASSERT public.triagem_registrar(v_c1, '{"papeis":["cliente"],"confianca":"alta","prova":"orcamento"}', v_agora) = 'aplicado',
         'CNPJ + papel igual deveria aplicar';
  ASSERT (SELECT company_id = v_cli AND NOT ('cadastro_pendente' = ANY (tags)) FROM public.contacts WHERE id = v_c1),
         'contato nao ficou ligado e fora da pendencia';

  -- Sem empresa: sugestao, continua pendente.
  ASSERT public.triagem_registrar(v_c2, '{"papeis":["fornecedor"],"tipo_atuacao":"prestador de serviço","confianca":"alta"}', v_agora)
         = 'sugerido', 'sem empresa deveria ser sugestao';
  SELECT * INTO v_t FROM public.cadastro_triagem WHERE contact_id = v_c2;
  ASSERT v_t.papel = 'prestador', 'prestador nao foi separado de fornecedor';
  ASSERT (SELECT 'cadastro_pendente' = ANY (tags) FROM public.contacts WHERE id = v_c2), 'sugestao tirou da pendencia';

  -- Quem nao e dono nao confirma; o dono confirma.
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_outro, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.triagem_confirmar(v_c2, 'cliente');
    RAISE EXCEPTION 'FALHA: outro usuario confirmou a triagem';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  RESET ROLE;
  PERFORM set_config('request.jwt.claims', json_build_object('sub', v_dono, 'role', 'authenticated')::text, true);
  SET LOCAL ROLE authenticated;
  ASSERT EXISTS (SELECT 1 FROM public.get_triagem_cadastros(200) WHERE contact_id = v_c2), 'dono nao ve a fila';
  PERFORM public.triagem_confirmar(v_c2, 'fornecedor', v_forn);
  RESET ROLE;
  ASSERT (SELECT status = 'confirmado' AND papel = 'fornecedor' AND decidido_por = v_dono
            FROM public.cadastro_triagem WHERE contact_id = v_c2), 'confirmacao nao gravou';
  ASSERT (SELECT company_id = v_forn AND NOT ('cadastro_pendente' = ANY (tags)) FROM public.contacts WHERE id = v_c2),
         'confirmacao nao ligou a empresa';

  -- Contato pendente criado pela tela tambem abre a triagem, com a permissao do proprio usuario.
  SET LOCAL ROLE authenticated;
  INSERT INTO public.contacts (user_id, first_name, source, tags)
  VALUES (v_dono, 'Prova Tela', 'MANUAL', ARRAY['cadastro_pendente']) RETURNING id INTO v_sec;
  RESET ROLE;
  ASSERT EXISTS (SELECT 1 FROM public.cadastro_triagem WHERE contact_id = v_sec AND origem = 'outro'),
         'contato pendente criado pela tela nao abriu a triagem';

  -- Papel da IA contra o da empresa: nunca aplica sozinho.
  UPDATE public.cadastro_triagem SET status = 'aguardando' WHERE contact_id = v_c2;
  ASSERT public.triagem_registrar(v_c2, '{"papeis":["cliente"],"confianca":"alta"}', v_agora) = 'sugerido',
         'conflito de papel foi aplicado sozinho';

  RAISE NOTICE 'OK: funil de entrada de contatos';
END;
$teste$;

DO $anon$
BEGIN
  IF to_regclass('public.cadastro_triagem') IS NULL THEN RETURN; END IF;
  ASSERT NOT has_table_privilege('anon', 'public.cadastro_triagem', 'SELECT'), 'anon le a triagem';
  ASSERT NOT has_function_privilege('anon', 'public.triagem_confirmar(uuid, text, uuid)', 'EXECUTE'), 'anon confirma triagem';
  ASSERT NOT has_function_privilege('authenticated', 'public.triagem_registrar(uuid, jsonb, timestamptz)', 'EXECUTE'),
         'usuario comum chama a decisao da IA';
END;
$anon$;

ROLLBACK;
